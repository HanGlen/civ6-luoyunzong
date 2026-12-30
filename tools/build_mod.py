"""打包能装进游戏的 mod：复制 LuoYunZong/，用 素材/ 里的图重做美术，按实际文件改写清单，压成 zip。

用法：python tools/build_mod.py
成品在 输出/，不进仓库：LuoYunZong/ 是 mod 本体，落云宗试玩包.zip 带安装程序，发给玩的人。
"""
import re
import shutil
import subprocess
import sys
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import make_art

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "输出"
MOD = OUT / "LuoYunZong"
FRIEND_SQL = "Data/LYZ_Icons_Friends.sql"


def friend_icons():
    """慕沛灵、辛如音的肖像：有图才写这份，盖掉沿用的原版肖像。"""
    sql = []
    for uid in make_art.FRIENDS.values():
        if not (MOD / f"Art/ICON_UNIT_LUOYUN_{uid}_PORTRAIT_256.dds").exists():
            continue
        atlas = f"ATLAS_ICON_UNIT_LUOYUN_{uid}_PORTRAIT"
        for s in make_art.PORTRAIT:
            sql.append("INSERT INTO IconTextureAtlases (Name, IconSize, IconsPerRow, IconsPerColumn, Filename) "
                       f"VALUES ('{atlas}', {s}, 1, 1, 'ICON_UNIT_LUOYUN_{uid}_PORTRAIT_{s}.dds');")
        names = ", ".join(f"'ICON_UNIT_LUOYUN_{uid}{x}_PORTRAIT'" for x in ("", "_LIUSHOU"))
        sql.append(f"DELETE FROM IconDefinitions WHERE Name IN ({names});")
        for x in ("", "_LIUSHOU"):
            sql.append('INSERT INTO IconDefinitions (Name, Atlas, "Index") '
                       f"VALUES ('ICON_UNIT_LUOYUN_{uid}{x}_PORTRAIT', '{atlas}', 0);")
    if sql:
        (MOD / FRIEND_SQL).write_text("\n".join(sql) + "\n", "utf-8")
    return bool(sql)


def rewrite_modinfo(friends):
    path = MOD / "LuoYunZong.modinfo"
    text = path.read_text("utf-8")
    dds = sorted(p.name for p in (MOD / "Art").glob("*.dds"))

    def block(m):
        body = m.group(2)
        if "Art/" in body:
            body = re.sub(r"[ \t]*<File>Art/[^<]*</File>\r?\n", "", body)
            body = "\n" + "".join(f"\t\t\t<File>Art/{n}</File>\n" for n in dds) + body.lstrip("\r\n")
        if friends and m.group(1).startswith("<UpdateIcons"):
            body = f'\n\t\t\t<File priority="0">{FRIEND_SQL}</File>' + body
        if friends and m.group(1) == "<Files>":
            body = f"\n\t\t<File>{FRIEND_SQL}</File>" + body
        return m.group(1) + body + m.group(3)

    text = re.sub(r"(<(?:ImportFiles|UpdateIcons)\b[^>]*>|<Files>)(.*?)(</(?:ImportFiles|UpdateIcons|Files)>)",
                  block, text, flags=re.S)
    path.write_text(text, "utf-8")
    listed = re.findall(r"<File(?: [^>]*)?>([^<]+)</File>", text)
    return sorted({f for f in listed if not (MOD / f).exists()})


def bat(script):
    """批处理只写英文，中文 Windows 不会乱码。"""
    return ("@echo off\r\nchcp 65001 >nul\r\n"
            f'powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0files\\{script}"\r\n'
            "if errorlevel 1 pause\r\n").encode("ascii")


def workshop_texts():
    """工坊标题和介绍拆成四份，打开全选就能复制。"""
    out = {}
    for lang, name in (("中文", "WORKSHOP.txt"), ("英文", "WORKSHOP_en.txt")):
        lines = (ROOT / "docs" / name).read_text("utf-8").strip().split("\n")
        body = next(i for i, l in enumerate(lines) if l.startswith(("【介绍】", "[Description]")))
        out[f"{lang}标题.txt"] = lines[1].strip()
        out[f"{lang}介绍.txt"] = "\n".join(lines[body + 1:]).strip()
    return out


def pack():
    """带安装程序的试玩包。ps1 和 txt 要带 BOM、CRLF，Windows 自带的 PowerShell 5.1 才认中文。"""
    src, path = ROOT / "tools/installer", OUT / "落云宗试玩包.zip"
    crlf = lambda t: ("\ufeff" + t.replace("\r\n", "\n").replace("\n", "\r\n")).encode("utf-8")
    win = lambda n: crlf((src / n).read_text("utf-8"))
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("落云宗/双击安装.bat", bat("install.ps1"))
        z.writestr("落云宗/收集日志.bat", bat("collect.ps1"))
        z.writestr("落云宗/使用说明.txt", win("使用说明.txt"))
        for n in ("install.ps1", "collect.ps1", "findgame.ps1"):
            z.writestr(f"落云宗/files/{n}", win(n))
        cover = ROOT / "素材/工坊封面.jpg"
        if cover.exists():
            z.write(cover, "落云宗/发布用/工坊封面.jpg")
        for name, text in workshop_texts().items():
            z.writestr(f"落云宗/发布用/{name}", crlf(text))
        for f in sorted(MOD.rglob("*")):
            if f.is_file():
                z.write(f, f"落云宗/files/LuoYunZong/{f.relative_to(MOD).as_posix()}")
    return path


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    # 检查有错就不打包，免得把坏包发出去
    check = subprocess.run([sys.executable, str(ROOT / "tools" / "check_mod.py")], capture_output=True, text=True, encoding="utf-8")
    if check.returncode:
        sys.exit("检查没过，不打包：\n" + check.stdout + check.stderr)
    if MOD.exists():
        shutil.rmtree(MOD)
    shutil.copytree(ROOT / "LuoYunZong", MOD, ignore=shutil.ignore_patterns("*.png", "Art"))
    maker = make_art.Maker(ROOT / "素材", MOD / "Art")
    maker.run()
    for p in (MOD / "Art").glob("*.png"):  # 游戏只读 DDS
        p.unlink()
    lost = rewrite_modinfo(friend_icons())
    done = pack()
    size = done.stat().st_size / 1e6
    print(f"成品：{done}，zip {size:.1f} MB，图 {maker.count} 张")
    if maker.missing:
        print("缺图：" + "、".join(maker.missing))
    if lost:
        print("清单里有、实际没有：" + "、".join(lost))
    return 1 if lost else 0


if __name__ == "__main__":
    sys.exit(main())
