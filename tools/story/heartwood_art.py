"""Draws the small Heartwood props the storyboard needs that had no art yet:
the Three Statues (Water, Land, Forest), fruit trees for the Lakeside grove,
fruit/flower/seedling icons and the farm's seedling mounds.

Everything is drawn at 4x and downsampled, with the same dark ink outline as
the painted maps, so the pieces sit in the scenes until painted versions exist.

    python3 tools/story/heartwood_art.py      # writes assets/props/heartwood/*.png
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "props", "heartwood")
S = 4
INK = (42, 23, 34, 255)


def canvas(w, h):
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def save(im, name):
    w, h = im.size
    small = im.resize((w // S, h // S), Image.LANCZOS)
    os.makedirs(OUT, exist_ok=True)
    small.save(os.path.join(OUT, name + ".png"))


def P(pts):
    return [(x * S, y * S) for x, y in pts]


def ell(d, box, fill, ink=3):
    x0, y0, x1, y1 = box
    d.ellipse((x0 * S - ink * S, y0 * S - ink * S, x1 * S + ink * S, y1 * S + ink * S), fill=INK)
    d.ellipse((x0 * S, y0 * S, x1 * S, y1 * S), fill=fill)


def poly(d, pts, fill, ink=3):
    d.polygon(P(pts), fill=fill)
    d.line(P(pts + [pts[0]]), fill=INK, width=ink * S, joint="curve")


def outline_shape(im, ink=3):
    """Add an ink outline around every opaque pixel of a layer."""
    a = im.split()[3]
    grown = a.filter(ImageFilter.MaxFilter(ink * S * 2 + 1))
    base = Image.new("RGBA", im.size, INK)
    base.putalpha(grown)
    base.alpha_composite(im)
    return base


def shadow(im, cx, cy, rx, ry):
    sh = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).ellipse(((cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S), fill=(10, 0, 20, 80))
    sh = sh.filter(ImageFilter.GaussianBlur(3 * S))
    sh.alpha_composite(im)
    return sh


# ------------------------------------------------------------------ statues
STONE = (150, 158, 150, 255)
STONE_D = (112, 120, 116, 255)
STONE_L = (190, 196, 186, 255)
MOSS = (96, 150, 70, 255)


def statue(name, emblem, glow):
    w, h = 170, 300
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    # plinth
    poly(d, [(18, 262), (152, 262), (144, 292), (26, 292)], STONE_D)
    poly(d, [(28, 236), (142, 236), (152, 262), (18, 262)], STONE)
    # standing stone, rounded top
    body = Image.new("RGBA", im.size, (0, 0, 0, 0))
    bd = ImageDraw.Draw(body)
    bd.rounded_rectangle((40 * S, 40 * S, 130 * S, 240 * S), radius=44 * S, fill=STONE)
    bd.rectangle((40 * S, 150 * S, 130 * S, 240 * S), fill=STONE)
    bd.rounded_rectangle((44 * S, 48 * S, 70 * S, 232 * S), radius=12 * S, fill=STONE_L)
    bd.rounded_rectangle((108 * S, 60 * S, 128 * S, 238 * S), radius=10 * S, fill=STONE_D)
    im.alpha_composite(outline_shape(body))
    d = ImageDraw.Draw(im)
    # moss
    for cx, cy, r in [(52, 230, 14), (66, 236, 10), (120, 228, 12), (110, 70, 9), (60, 56, 8)]:
        d.ellipse(((cx - r) * S, (cy - r * 0.6) * S, (cx + r) * S, (cy + r * 0.6) * S), fill=MOSS)
    # carved emblem, softly glowing
    g = Image.new("RGBA", im.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(g)
    gd.ellipse((55 * S, 95 * S, 115 * S, 165 * S), fill=glow[:3] + (140,))
    g = g.filter(ImageFilter.GaussianBlur(10 * S))
    im.alpha_composite(g)
    d = ImageDraw.Draw(im)
    cx, cy = 85, 130
    carve = (70, 76, 74, 255)
    if emblem == "water":
        pts = [(cx, cy - 30)]
        for i in range(0, 181, 15):
            a = math.radians(i)
            pts.append((cx + 20 * math.cos(a), cy + 8 + 20 * math.sin(a)))
        pts = [(cx, cy - 30), (cx + 20, cy + 8)] + [(cx + 20 * math.cos(math.radians(i)), cy + 8 + 20 * math.sin(math.radians(i))) for i in range(0, 181, 15)] + [(cx - 20, cy + 8)]
        d.polygon(P(pts), fill=glow)
        d.line(P(pts + [pts[0]]), fill=carve, width=3 * S)
    elif emblem == "land":
        pts = [(cx - 30, cy + 22), (cx - 8, cy - 18), (cx + 2, cy - 4), (cx + 12, cy - 24), (cx + 32, cy + 22)]
        d.polygon(P(pts), fill=glow)
        d.line(P(pts + [pts[0]]), fill=carve, width=3 * S)
    else:  # forest: leaf
        pts = []
        for i in range(0, 361, 12):
            a = math.radians(i)
            pts.append((cx + 16 * math.sin(a) * (1 - 0.0), cy - 2 + 28 * -math.cos(a)))
        pts = [(cx + 18 * math.sin(math.radians(i)) * abs(math.sin(math.radians(i / 2 + 0.01))) ** 0.2, cy + 26 * -math.cos(math.radians(i))) for i in range(0, 361, 10)]
        d.polygon(P(pts), fill=glow)
        d.line(P(pts + [pts[0]]), fill=carve, width=3 * S)
        d.line(P([(cx, cy - 24), (cx, cy + 30)]), fill=carve, width=3 * S)
    # small offering shelf
    poly(d, [(56, 214), (114, 214), (110, 226), (60, 226)], STONE_D, 2)
    im = shadow(im, 85, 290, 72, 12)
    save(im, "statue_" + name)


# -------------------------------------------------------------------- trees
LEAF = (88, 168, 74, 255)
LEAF_D = (58, 128, 64, 255)
LEAF_L = (140, 204, 96, 255)
BARK = (132, 88, 58, 255)
BARK_D = (98, 62, 42, 255)


def blob_layer(size, circles, fill):
    layer = Image.new("RGBA", size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    for cx, cy, r in circles:
        ld.ellipse(((cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S), fill=fill)
    return layer


def mango_tree():
    w, h = 300, 360
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    poly(d, [(136, 340), (130, 210), (112, 170), (126, 166), (146, 200), (160, 160), (174, 166), (166, 214), (166, 340)], BARK)
    d.line(P([(150, 330), (150, 230)]), fill=BARK_D, width=3 * S)
    crown = [(150, 120, 92), (80, 150, 60), (220, 150, 62), (110, 80, 58), (196, 84, 58), (150, 60, 56), (150, 170, 66)]
    layer = blob_layer(im.size, crown, LEAF)
    im.alpha_composite(outline_shape(layer))
    d = ImageDraw.Draw(im)
    for cx, cy, r in [(120, 70, 30), (190, 80, 26), (86, 140, 24), (160, 110, 34)]:
        d.ellipse(((cx - r) * S, (cy - r) * S, (cx + r) * S, (cy + r) * S), fill=LEAF_L)
    for cx, cy, r in [(110, 190, 30), (200, 190, 28)]:
        d.ellipse(((cx - r) * S, (cy - r * 0.5) * S, (cx + r) * S, (cy + r * 0.5) * S), fill=LEAF_D)
    for cx, cy in [(96, 168), (128, 196), (176, 186), (214, 166), (150, 150), (70, 128), (232, 120)]:
        ell(d, (cx - 9, cy - 12, cx + 9, cy + 12), (246, 178, 52, 255), 2)
        d.ellipse(((cx - 4) * S, (cy - 8) * S, (cx + 1) * S, (cy - 2) * S), fill=(255, 226, 140, 255))
    im = shadow(im, 150, 342, 110, 16)
    save(im, "tree_mango")


def banana_plant():
    w, h = 260, 330
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    poly(d, [(118, 320), (122, 150), (138, 150), (142, 320)], (120, 150, 80, 255))
    leaves = []
    for ang, ln in [(-150, 120), (-120, 130), (-90, 110), (-60, 130), (-30, 120), (-170, 100), (-10, 100)]:
        a = math.radians(ang)
        tip = (130 + ln * math.cos(a), 150 + ln * math.sin(a) * 0.9)
        mid = (130 + ln * 0.5 * math.cos(a), 150 + ln * 0.5 * math.sin(a) * 0.9)
        n = (-math.sin(a) * 22, math.cos(a) * 22)
        leaves.append([(130, 150), (mid[0] + n[0], mid[1] + n[1]), tip, (mid[0] - n[0], mid[1] - n[1])])
    for i, lf in enumerate(leaves):
        poly(d, lf, LEAF if i % 2 else LEAF_L, 3)
        d.line(P([lf[0], lf[2]]), fill=LEAF_D, width=2 * S)
    # banana bunch
    for k in range(5):
        x = 118 + k * 6
        poly(d, [(x, 170 + k * 4), (x + 12, 168 + k * 4), (x + 18, 214), (x + 8, 222)], (244, 214, 74, 255), 2)
    im = shadow(im, 130, 322, 70, 12)
    save(im, "tree_banana")


def coconut_palm():
    w, h = 280, 400
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    pts = []
    for i in range(9):
        y = 385 - i * 32
        x = 140 + math.sin(i * 0.35) * 18
        pts.append((x, y))
    for i in range(len(pts) - 1):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        poly(d, [(x0 - 14, y0), (x0 + 14, y0), (x1 + 12, y1 + 4), (x1 - 12, y1 + 4)], BARK if i % 2 else (150, 104, 66, 255), 2)
    top = pts[-1]
    for ang in [-170, -140, -110, -70, -40, -10, 200]:
        a = math.radians(ang)
        tip = (top[0] + 120 * math.cos(a), top[1] + 70 * math.sin(a) + 40)
        mid = (top[0] + 60 * math.cos(a), top[1] + 50 * math.sin(a) - 10)
        n = (-math.sin(a) * 14, math.cos(a) * 14)
        poly(d, [top, (mid[0] + n[0], mid[1] + n[1]), tip, (mid[0] - n[0], mid[1] - n[1])], LEAF_L if ang % 20 else LEAF, 3)
    for dx in [-12, 4, 18]:
        ell(d, (top[0] + dx - 10, top[1] + 4, top[0] + dx + 10, top[1] + 24), (122, 82, 48, 255), 2)
    im = shadow(im, 140, 388, 60, 10)
    save(im, "tree_coconut")


# -------------------------------------------------------------------- icons
def icon(name, fn, w=64, h=64):
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    fn(d)
    save(im, name)


def _mango(d):
    ell(d, (14, 16, 50, 54), (246, 168, 48, 255))
    d.ellipse((20 * S, 22 * S, 30 * S, 34 * S), fill=(255, 220, 130, 255))
    poly(d, [(32, 16), (40, 6), (48, 12), (36, 18)], (96, 170, 70, 255), 2)


def _banana(d):
    for k in range(3):
        o = k * 7
        poly(d, [(12 + o, 20), (20 + o, 16), (40 + o, 50), (32 + o, 56)], (246, 214, 70, 255), 2)
    poly(d, [(10, 16), (30, 12), (30, 20), (12, 22)], (110, 140, 60, 255), 2)


def _coconut(d):
    ell(d, (12, 14, 52, 54), (124, 82, 48, 255))
    for x, y in [(26, 28), (36, 28), (31, 38)]:
        d.ellipse(((x - 3) * S, (y - 3) * S, (x + 3) * S, (y + 3) * S), fill=(70, 44, 28, 255))


def _flower(color):
    def f(d):
        d.line(P([(32, 58), (32, 30)]), fill=(70, 130, 60, 255), width=4 * S)
        for i in range(6):
            a = math.radians(i * 60)
            cx, cy = 32 + 10 * math.cos(a), 24 + 10 * math.sin(a)
            ell(d, (cx - 7, cy - 7, cx + 7, cy + 7), color, 2)
        ell(d, (26, 18, 38, 30), (250, 214, 90, 255), 2)
    return f


def _seedling(d):
    ell(d, (14, 40, 50, 58), (124, 84, 56, 255))
    d.line(P([(32, 48), (32, 26)]), fill=(70, 130, 60, 255), width=4 * S)
    poly(d, [(32, 30), (18, 20), (28, 34)], (130, 200, 90, 255), 2)
    poly(d, [(32, 26), (46, 14), (38, 32)], (130, 200, 90, 255), 2)


def _ball(d):
    ell(d, (14, 14, 50, 50), (226, 84, 70, 255))
    d.arc((14 * S, 14 * S, 50 * S, 50 * S), 200, 340, fill=(250, 230, 200, 255), width=6 * S)
    d.ellipse((22 * S, 20 * S, 30 * S, 28 * S), fill=(255, 190, 180, 255))


def _veg(d):
    ell(d, (8, 30, 56, 58), (190, 140, 80, 255))
    for x, c in [(20, (232, 84, 52, 255)), (32, (120, 190, 70, 255)), (44, (246, 150, 48, 255))]:
        ell(d, (x - 8, 20, x + 8, 36), c, 2)


def _egg(d):
    ell(d, (20, 14, 44, 52), (250, 244, 228, 255))
    d.ellipse((26 * S, 20 * S, 32 * S, 30 * S), fill=(255, 255, 255, 255))


def _coin(d):
    ell(d, (14, 14, 50, 50), (246, 200, 70, 255))
    d.ellipse((22 * S, 22 * S, 42 * S, 42 * S), outline=(200, 150, 40, 255), width=3 * S)


def mound(name, sprout):
    w, h = 110, 90
    im = canvas(w, h)
    d = ImageDraw.Draw(im)
    ell(d, (10, 48, 100, 82), (122, 84, 56, 255))
    d.ellipse((24 * S, 54 * S, 70 * S, 66 * S), fill=(150, 108, 72, 255))
    if sprout:
        for x in [40, 55, 70]:
            d.line(P([(x, 64), (x, 40)]), fill=(70, 130, 60, 255), width=4 * S)
            poly(d, [(x, 44), (x - 12, 34), (x - 2, 48)], (130, 200, 90, 255), 2)
            poly(d, [(x, 40), (x + 12, 30), (x + 4, 46)], (130, 200, 90, 255), 2)
    save(im, name)


if __name__ == "__main__":
    statue("water", "water", (110, 196, 240, 255))
    statue("land", "land", (220, 170, 100, 255))
    statue("forest", "forest", (130, 214, 110, 255))
    mango_tree()
    banana_plant()
    coconut_palm()
    icon("mango", _mango)
    icon("banana", _banana)
    icon("coconut", _coconut)
    icon("flower_blue", _flower((120, 170, 240, 255)))
    icon("flower_pink", _flower((240, 140, 190, 255)))
    icon("flower_gold", _flower((250, 190, 70, 255)))
    icon("seedling", _seedling)
    icon("ball", _ball)
    icon("veg", _veg)
    icon("egg", _egg)
    icon("coin", _coin)
    mound("mound", False)
    mound("mound_planted", True)
    print("wrote", sorted(os.listdir(OUT)))
