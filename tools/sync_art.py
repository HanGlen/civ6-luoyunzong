"""按磁盘上实际有的图，重写 modinfo 里的 dds 清单。换图、加图之后跑一次：python tools/sync_art.py

只动 .dds 的行：前端和游戏内两个 ImportFiles、<Files>。其余内容和注释原样保留。
"""
import re
import sys
from pathlib import Path

MOD = Path(__file__).resolve().parent.parent / "LuoYunZong"
INFO = MOD / "LuoYunZong.modinfo"
if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")
LINE = re.compile(r"[ \t]*<File>[^<]+\.dds</File>\r?\n")


def refill(text, opening, closing, indent, files):
    start = text.index(opening) + len(opening)
    end = text.index(closing, start)
    body = LINE.sub("", text[start:end])
    # 接在原有条目后面、结束标签的缩进之前
    cut = body.rfind("\n") + 1
    rows = "".join(f"{indent}<File>{f}</File>\n" for f in files)
    return text[:start] + body[:cut] + rows + body[cut:] + text[end:]


files = sorted(p.relative_to(MOD).as_posix() for p in (MOD / "Art").rglob("*.dds"))
old = INFO.read_text(encoding="utf-8")
new = refill(old, '<ImportFiles id="LYZ_FE_Art">', "</ImportFiles>", "\t\t\t", files)
new = refill(new, '<ImportFiles id="LYZ_IG_Art" criteria="LYZ_Expansion2">', "</ImportFiles>", "\t\t\t", files)
new = refill(new, "\t<Files>", "\t</Files>", "\t\t", files)
if new != old:
    INFO.write_text(new, encoding="utf-8")
print(f"图 {len(files)} 张，modinfo {'已更新' if new != old else '没有变化'}")
