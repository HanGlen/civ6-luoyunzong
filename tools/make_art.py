"""把 素材/ 里的图裁成游戏要的全部尺寸，输出 PNG 和 DDS 到 LuoYunZong/Art/。

用法：pip install pillow，然后 python tools/make_art.py
没放的图标用 tools/default_icons/ 的默认图标；人物立绘和背景没有默认图，会列为缺图。
每张图叫什么、多大，见 LuoYunZong/Art/README.md。
"""
import argparse
import struct
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[1]
DEFAULTS = ROOT / "tools/default_icons"
LANCZOS = Image.Resampling.LANCZOS

UNIT = [22, 32, 38, 50, 64, 80, 95, 200, 256]
PORTRAIT = [38, 50, 70, 95, 200, 256]
PLACE = [32, 38, 50, 64, 80, 128, 256]
UNITS = {
    "韩立单位": "HANLI", "第二元婴": "DIERYUANYING", "曲魂": "QUHUN", "御剑弟子": "YUJIAN", "啼魂兽": "TIHUN",
    "千浪修士": "QIANLANG", "噬金虫": "SHIJIN", "大衍傀儡": "KUILEI", "神风舟": "LINGZHOU",
}
FRIENDS = {"慕沛灵": "MUPEILING", "辛如音": "XINRUYIN"}
PLACES = {
    "洞府": "ICON_DISTRICT_LUOYUN_DONGFU", "药园": "ICON_IMPROVEMENT_LUOYUN_YAOYUAN",
    "灵眼之树": "ICON_BUILDING_LUOYUN_LINGYAN",
}


def find(folder, name):
    for ext in ("png", "webp", "jpg", "jpeg", "bmp"):
        for p in (folder / f"{name}.{ext}", folder / f"{name}.{ext.upper()}"):
            if p.exists():
                return ImageOps.exif_transpose(Image.open(p)).convert("RGBA")
    return None


def is_cutout(im):
    """四角里至少两个透明，才算抠好的图。"""
    w, h = im.size
    corners = [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]
    return sum(im.getpixel(c)[3] < 16 for c in corners) >= 2


def trim(im):
    box = im.getchannel("A").point(lambda v: 255 if v > 16 else 0).getbbox()
    return im.crop(box) if box else im


def scale(im, size):
    return im.convert("RGBa").resize(size, LANCZOS).convert("RGBA")


def cover(im, w, h, top=0.5):
    """铺满并裁掉多余部分。top：竖向裁切位置，0 靠上，0.5 居中。"""
    k = max(w / im.width, h / im.height)
    cw, ch = w / k, h / k
    x, y = (im.width - cw) / 2, (im.height - ch) * top
    return im.convert("RGBa").resize((w, h), LANCZOS, box=(x, y, x + cw, y + ch)).convert("RGBA")


def contain(im, w, h, bottom=False, margin=0.0):
    """整图放进画布，不裁。"""
    k = min(w / im.width, h / im.height) * (1 - margin * 2)
    im = scale(im, (max(1, round(im.width * k)), max(1, round(im.height * k))))
    out = Image.new("RGBA", (w, h))
    out.alpha_composite(im, ((w - im.width) // 2, h - im.height if bottom else (h - im.height) // 2))
    return out


def ground(shape):
    """深青底加淡金边。shape：circle 或 square。"""
    n = 1024
    dist = Image.radial_gradient("L").resize((n, n), LANCZOS)
    rgb = Image.merge("RGB", [dist.point(lambda v, a=a, b=b: round(a + (b - a) * v / 255))
                              for a, b in ((38, 6), (104, 28), (112, 36))])
    out = Image.new("RGBA", (n, n))
    mask = Image.new("L", (n, n))
    draw = ImageDraw.Draw(mask)
    box = (8, 8, n - 9, n - 9)
    draw.ellipse(box, fill=255) if shape == "circle" else draw.rounded_rectangle(box, 90, fill=255)
    out.paste(rgb, (0, 0), mask)
    return out, mask


def ring(im, shape):
    draw = ImageDraw.Draw(im)
    box = (8, 8, im.width - 9, im.height - 9)
    kw = {"outline": (214, 184, 112, 255), "width": 26}
    draw.ellipse(box, **kw) if shape == "circle" else draw.rounded_rectangle(box, 90, **kw)
    return im


def tile(im, shape, top=0.5, glyph=False):
    """做成带底和金边的图标母版。"""
    base, mask = ground(shape)
    n = base.width
    if glyph:
        shade = Image.linear_gradient("L").resize((n, n))
        jade = Image.merge("RGB", [shade.point(lambda v, a=a, b=b: round(a + (b - a) * v / 255))
                                   for a, b in ((250, 158), (255, 214), (246, 196))])
        art = contain(trim(im), n, n, margin=0.2 if shape == "circle" else 0.14)
        base.paste(jade, (0, 0), art.getchannel("A"))
    else:
        art = contain(trim(im), n, n, margin=0.08) if is_cutout(im) else cover(im, n, n, top)
        base.alpha_composite(art)
        base.putalpha(ImageChops.multiply(base.getchannel("A"), mask))
    return ring(base, shape)


def portrait(im, top=0.12, glyph=False):
    """单位头像：圆形，四周留空，露出单位面板的血条圆环和右边的属性图标。"""
    if is_cutout(im) and not glyph:
        im = trim(im)
        side = min(max(im.size), round(im.width * 1.25))  # 太高的人像只取上半身，小图里看得清脸
        im = im.crop(((im.width - side) // 2, 0, (im.width - side) // 2 + side, side))
        back, _ = ground("square")
        back = back.convert("RGBA")
        art = contain(im, back.width, back.height, margin=0.11)
        back.alpha_composite(art)
        im = back.convert("RGB")
    face = tile(im, "circle", top, glyph)
    n = face.width
    out = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    small = face.resize((round(n * 0.82),) * 2, LANCZOS)
    out.paste(small, ((n - small.width) // 2,) * 2)
    return out


def silhouette(im):
    """纯白剪影：抠好的图用透明度；否则按亮度分，四角那一侧算背景。"""
    if is_cutout(im):
        alpha = im.getchannel("A")
    else:
        gray = ImageOps.autocontrast(im.convert("RGB").convert("L"))
        hist, total = gray.histogram(), gray.width * gray.height
        mean = sum(i * v for i, v in enumerate(hist))
        best, cut, count, acc = -1, 127, 0, 0
        for i, v in enumerate(hist):  # 大津法找阈值
            count += v
            acc += i * v
            if 0 < count < total:
                d = acc / count - (mean - acc) / (total - count)
                if (var := count * (total - count) * d * d) > best:
                    best, cut = var, i
        w, h = gray.size
        light = sum(gray.getpixel(c) > cut for c in ((0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1))) >= 2
        alpha = gray.point(lambda v: 255 if (v <= cut) == light else 0)
    out = Image.new("RGBA", im.size, (255, 255, 255, 0))
    out.putalpha(alpha)
    return contain(trim(out), 1024, 1024, margin=0.03)


def save_dds(im, path):
    """未压缩 32 位 BGRA，无 mipmap。"""
    w, h = im.size
    head = struct.pack("<4s7I44x", b"DDS ", 124, 0x100F, h, w, w * 4, 0, 0)
    head += struct.pack("<2I4s5I", 32, 0x41, b"\0" * 4, 32, 0xFF0000, 0xFF00, 0xFF, 0xFF000000)
    head += struct.pack("<5I", 0x1000, 0, 0, 0, 0)
    path.write_bytes(head + im.tobytes("raw", "BGRA"))


MOMENTS = ["HANLI", "QUHUN", "DIERYUANYING", "YUJIAN", "TIHUN", "QIANLANG", "SHIJIN", "KUILEI", "LINGZHOU",
           "MUPEILING", "XINRUYIN", "NANGONGWAN", "DONGFU", "YAOYUAN", "LINGYAN"]


class Maker:
    def __init__(self, src, out):
        self.src, self.out = src, out
        self.count, self.default, self.missing, self.warn = 0, [], [], []
        out.mkdir(parents=True, exist_ok=True)

    def write(self, im, stem):
        im.save(self.out / f"{stem}.png")
        save_dds(im, self.out / f"{stem}.dds")
        self.count += 1

    def sizes(self, master, prefix, sizes, white=False):
        for s in sizes:
            im = scale(master, (s, s))
            if white:
                flat = Image.new("RGBA", im.size, (255, 255, 255, 0))
                flat.putalpha(im.getchannel("A"))
                im = flat
            self.write(im, f"{prefix}_{s}")

    def icon(self, name):
        """返回（图，是不是默认图标）。"""
        im = find(self.src, name)
        if im:
            return im, False
        self.default.append(name)
        return find(DEFAULTS, name), True

    def white(self, name, im, is_default):
        """小图剪影：自己放的「名字剪影」优先；没抠过的照片剪影会糊，改用默认图标。"""
        own = find(self.src, f"{name}剪影")
        return silhouette(own or (im if is_default or is_cutout(im) else find(DEFAULTS, name)))

    def run(self):
        im = find(self.src, "落云宗标志剪影") or self.icon("落云宗标志")[0]
        self.sizes(silhouette(im), "ICON_CIVILIZATION_LUOYUN",
                   [22, 30, 32, 36, 44, 45, 48, 50, 64, 80, 200, 256], white=True)
        for name, prefix in PLACES.items():
            im, d = self.icon(name)
            self.sizes(tile(im, "circle", glyph=d), prefix, PLACE)
        for name, uid in UNITS.items():
            im, d = self.icon(name)
            prefix = f"ICON_UNIT_LUOYUN_{uid}"
            self.sizes(self.white(name, im, d), prefix, UNIT, white=True)
            tall = find(self.src, f"{name}竖版")
            self.sizes(portrait(tall or im, glyph=d and not tall), f"{prefix}_PORTRAIT", PORTRAIT)

        prefix = "ICON_GOVERNOR_LUOYUN_NANGONGWAN"
        lady, d = self.icon("南宫婉")
        self.sizes(self.white("南宫婉", lady, d), prefix, [22, 24, 32], white=True)
        self.sizes(tile(lady, "circle", 0.08, d), prefix, [64, 100, 200, 256])
        if d:
            self.missing.append("南宫婉（总督肖像）")
        else:
            body = contain(trim(lady), 512, 512, bottom=True) if is_cutout(lady) else cover(lady, 512, 512, 0.08)
            shot = find(self.src, "南宫婉总督") or body  # 尺寸照原版三张总督图
            for end, w, h in (("", 178, 242), ("_NORMAL", 206, 208), ("_SELECTED", 326, 339)):
                self.write(cover(shot, w, h, 0), f"GOVERNOR_LUOYUN_NANGONGWAN{end}")

        full = find(self.src, "韩立立绘")
        back, load = find(self.src, "韩立背景"), find(self.src, "韩立加载背景")
        back, load = back or load, load or back
        if full:
            if not is_cutout(full):
                self.warn.append("韩立立绘 不是透明底，游戏里会带着一块方形背景")
            # 选人窗口只露出画布 x 34–531（2026-12-29 按截图量的）：1024 见方的图当作已摆好，不再居中
            self.write(full if full.size == (1024, 1024) else contain(trim(full), 1024, 1024, bottom=True), "LEADER_HANLI_NEUTRAL_1024")
            full = trim(full)
            front = find(self.src, "韩立加载人物")
            self.write(cover(front, 1920, 1080) if front else contain(full, 1920, 1080, bottom=True),
                       "LEADER_HANLI_LOADING_FOREGROUND")
        elif back:  # 人物已经画在背景里，前景用全透明图占位
            self.write(Image.new("RGBA", (1024, 1024)), "LEADER_HANLI_NEUTRAL_1024")
            self.write(Image.new("RGBA", (1920, 1080)), "LEADER_HANLI_LOADING_FOREGROUND")
            self.warn.append("没放韩立立绘，前景是透明图，只显示背景图里的人物")
        else:
            self.missing.append("韩立立绘")
        talk = find(self.src, "韩立外交人物")
        if talk:  # 游戏按这个名字找没有动画的领袖
            self.write(contain(talk, 751, 1024, bottom=True), "FALLBACK_NEUTRAL_HANLI")
        for name, uid in FRIENDS.items():  # 可选：没放就沿用游戏自带的建造者、军事工程师肖像
            if im := find(self.src, name):
                self.sizes(portrait(im), f"ICON_UNIT_LUOYUN_{uid}_PORTRAIT", PORTRAIT)
        for name in MOMENTS:  # 可选：历史时刻插图，边缘要自带羽化
            if im := find(self.src, f"时刻_{name}"):
                self.write(scale(im, (380, 266)), f"MOMENT_LUOYUN_{name}")
        for name in ("JIYUAN", "LINGYAN", "HANLI"):  # 弹窗上的横图
            if im := find(self.src, f"提示_{name}"):
                self.write(cover(im, 920, 320), f"NEWS_LUOYUN_{name}")
        head = find(self.src, "韩立头像")
        if head:
            self.sizes(tile(head, "circle", 0.08), "ICON_LEADER_HANLI", [32, 45, 48, 50, 55, 64, 80, 256])
        else:
            self.missing.append("韩立头像")
        if back:
            self.write(cover(back, 1920, 1080), "LEADER_HANLI_BACKGROUND")
            self.write(cover(load, 1920, 1080), "LEADER_HANLI_LOADING_BACKGROUND")
            self.write(cover(find(self.src, "韩立外交背景") or back, 2560, 1440), "LEADER_HANLI_DIPLO_BACKGROUND")
        else:
            self.missing.append("韩立背景")


def preview(art, path):
    """总览：第一行大图，下面按原尺寸贴小图。"""
    names = ["ICON_CIVILIZATION_LUOYUN", "ICON_LEADER_HANLI", *PLACES.values(), "ICON_GOVERNOR_LUOYUN_NANGONGWAN"]
    names += [f"ICON_UNIT_LUOYUN_{u}{p}" for p in ("", "_PORTRAIT") for u in UNITS.values()]
    rows = [names[:6], names[6:14], names[14:]]
    sheet = Image.new("RGB", (8 * 210 + 10, 3 * 285 + 420), (44, 74, 82))

    def paste(stem, x, y, box=None):
        if not (p := art / f"{stem}.png").exists():
            return 0
        im = Image.open(p).convert("RGBA")
        if box:
            im.thumbnail(box, LANCZOS)
        sheet.paste(im, (x, y), im)
        return im.width

    for r, row in enumerate(rows):
        for c, n in enumerate(row):
            x, y = 10 + c * 210, 10 + r * 285
            paste(f"{n}_200", x, y) or paste(f"{n}_256", x, y, (200, 200))
            for s in (22, 32, 38, 50):
                w = paste(f"{n}_{s}", x, y + 210)
                x += w + 6 if w else 0
    x = 10
    for n in ("LEADER_HANLI_NEUTRAL_1024", "LEADER_HANLI_BACKGROUND", "LEADER_HANLI_LOADING_BACKGROUND",
              "GOVERNOR_LUOYUN_NANGONGWAN_SELECTED"):
        w = paste(n, x, 875, (500, 400))
        x += w + 10 if w else 0
    path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(path)


def main():
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    ap = argparse.ArgumentParser(description="裁图并转 DDS")
    ap.add_argument("--src", type=Path, default=ROOT / "素材", help="自选图所在目录")
    ap.add_argument("--out", type=Path, default=ROOT / "LuoYunZong/Art", help="输出目录")
    ap.add_argument("--preview", type=Path, help="另存一张总览拼图")
    a = ap.parse_args()
    m = Maker(a.src, a.out)
    m.run()
    if a.preview:
        preview(a.out, a.preview)
    print(f"生成 {m.count} 张图，每张都有 PNG 和 DDS：{a.out}")
    for title, items in (("用了默认图标", m.default), ("缺图，没有生成", m.missing), ("注意", m.warn)):
        if items:
            print(f"{title}：" + "、".join(items))


if __name__ == "__main__":
    main()
