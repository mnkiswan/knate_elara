"""Draws the 64x64 item icons for the Satchel and the shops, in the same ink
style as tools/story/heartwood_art.py (which drew the first few: mango,
banana, coconut, egg, veg, coin, flowers, ball, seedling).

    python3 tools/story/item_icons.py      # writes assets/props/heartwood/<item>.png
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from PIL import ImageDraw  # noqa: E402
from heartwood_art import INK, S, P, canvas, ell, poly, save  # noqa: E402

RED = (226, 70, 58, 255)
GREEN = (110, 180, 70, 255)
LEAF = (130, 200, 90, 255)
BROWN = (150, 100, 60, 255)
DARK = (100, 64, 40, 255)
CREAM = (250, 236, 200, 255)
GOLD = (246, 196, 70, 255)
BLUE = (120, 170, 230, 255)


def line(d, pts, color, w):
    d.line(P(pts), fill=INK, width=(w + 4) * S, joint="curve")
    d.line(P(pts), fill=color, width=w * S, joint="curve")


def hi(d, box, color=(255, 255, 255, 170)):
    x0, y0, x1, y1 = box
    d.ellipse((x0 * S, y0 * S, x1 * S, y1 * S), fill=color)


def apple(d):
    ell(d, (14, 18, 50, 54), RED)
    hi(d, (20, 24, 28, 34))
    line(d, [(32, 20), (34, 10)], DARK, 3)
    poly(d, [(34, 14), (46, 8), (42, 18)], LEAF, 2)


def pear(d):
    ell(d, (14, 28, 50, 56), (196, 210, 90, 255))
    ell(d, (22, 12, 42, 36), (196, 210, 90, 255))
    d.ellipse((16 * S, 30 * S, 48 * S, 54 * S), fill=(196, 210, 90, 255))
    hi(d, (22, 32, 28, 42))
    line(d, [(32, 14), (34, 6)], DARK, 3)


def plum(d):
    line(d, [(32, 34), (32, 60)], (200, 160, 110, 255), 3)
    ell(d, (16, 10, 48, 42), (130, 60, 140, 255))
    hi(d, (22, 16, 30, 26), (255, 220, 255, 150))


def carrot(d):
    poly(d, [(18, 18), (30, 14), (48, 56)], (240, 130, 40, 255), 2)
    for a in [(24, 16, 14, 2), (26, 15, 26, 2), (28, 16, 36, 4)]:
        line(d, [(a[0], a[1]), (a[2], a[3])], GREEN, 3)


def cabbage(d):
    ell(d, (10, 16, 54, 56), (150, 210, 110, 255))
    ell(d, (18, 22, 46, 50), (190, 235, 150, 255), 2)
    line(d, [(32, 26), (32, 52)], (235, 250, 220, 255), 2)


def tomato(d):
    ell(d, (12, 18, 52, 54), (230, 74, 50, 255))
    hi(d, (18, 24, 26, 32))
    poly(d, [(24, 18), (32, 12), (40, 18), (32, 22)], GREEN, 2)


def fish(color, belly):
    def f(d):
        poly(d, [(8, 32), (20, 20), (40, 20), (50, 32), (40, 44), (20, 44)], color, 3)
        poly(d, [(48, 32), (60, 20), (58, 44)], color, 3)
        d.polygon(P([(14, 34), (40, 34), (36, 42), (20, 42)]), fill=belly)
        d.ellipse((15 * S, 27 * S, 19 * S, 31 * S), fill=INK)
    return f


def bread(d):
    ell(d, (6, 22, 58, 52), (214, 150, 70, 255))
    for x in (20, 32, 44):
        d.line(P([(x - 4, 28), (x + 4, 36)]), fill=(250, 210, 140, 255), width=3 * S)
    hi(d, (12, 26, 22, 32), (255, 230, 170, 180))


def bun(d):
    ell(d, (12, 20, 52, 52), (200, 140, 70, 255))
    ell(d, (20, 14, 44, 32), (140, 92, 50, 255), 2)
    hi(d, (18, 34, 26, 40), (255, 220, 160, 170))


def cake(d):
    poly(d, [(10, 30), (54, 30), (54, 52), (10, 52)], (240, 200, 110, 255), 3)
    poly(d, [(10, 24), (54, 24), (54, 32), (10, 32)], (250, 170, 60, 255), 3)
    for x in (16, 28, 40, 50):
        ell(d, (x - 3, 30, x + 3, 38), (250, 170, 60, 255), 0)
    ell(d, (28, 12, 36, 22), RED, 2)


def sausage(d):
    for k, y in enumerate((20, 36)):
        poly(d, [(10, y + 6), (16, y), (48, y), (54, y + 6), (48, y + 12), (16, y + 12)], (170, 70, 50, 255), 3)
        hi(d, (18, y + 2, 34, y + 5), (240, 160, 140, 170))


def pile(color, light):
    def f(d):
        ell(d, (8, 40, 56, 58), BROWN)
        poly(d, [(12, 46), (32, 14), (52, 46)], color, 3)
        d.polygon(P([(26, 26), (32, 16), (36, 30)]), fill=light)
    return f


def bark(d):
    for k in range(3):
        o = k * 9
        poly(d, [(10 + o, 52 - o), (16 + o, 46 - o), (52 - o * 0.2, 14 + o * 0.2), (46 - o * 0.2, 10 + o * 0.2)], (160, 90, 50, 255), 2)


def jar(liquid, label=None):
    def f(d):
        poly(d, [(16, 22), (48, 22), (50, 56), (14, 56)], liquid, 3)
        poly(d, [(18, 12), (46, 12), (46, 22), (18, 22)], (200, 150, 100, 255), 3)
        hi(d, (20, 28, 26, 46), (255, 255, 255, 120))
        if label:
            poly(d, [(22, 34), (42, 34), (42, 46), (22, 46)], label, 2)
    return f


def cup(d):
    poly(d, [(12, 26), (46, 26), (42, 54), (16, 54)], (200, 120, 90, 255), 3)
    d.arc((40 * S, 30 * S, 56 * S, 46 * S), -90, 90, fill=INK, width=4 * S)
    d.ellipse((14 * S, 24 * S, 44 * S, 32 * S), fill=(150, 110, 50, 255))
    for x in (22, 32):
        d.arc((x * S, 6 * S, (x + 8) * S, 22 * S), 180, 360, fill=(255, 255, 255, 170), width=2 * S)


def pouch(color, dots=None):
    def f(d):
        ell(d, (12, 22, 52, 58), color)
        poly(d, [(22, 12), (42, 12), (38, 24), (26, 24)], color, 3)
        line(d, [(22, 24), (42, 24)], (200, 160, 90, 255), 2)
        if dots:
            for x, y in [(26, 38), (34, 44), (38, 34), (30, 48)]:
                d.ellipse(((x - 2) * S, (y - 2) * S, (x + 2) * S, (y + 2) * S), fill=dots)
    return f


def sapling(d):
    poly(d, [(18, 40), (46, 40), (42, 58), (22, 58)], (190, 100, 60, 255), 3)
    line(d, [(32, 42), (32, 20)], DARK, 3)
    ell(d, (16, 8, 48, 32), LEAF)
    ell(d, (24, 14, 34, 22), (170, 230, 120, 255), 0)


def rope(d):
    for r in (22, 15, 8):
        d.ellipse(((32 - r) * S - 2 * S, (34 - r) * S - 2 * S, (32 + r) * S + 2 * S, (34 + r) * S + 2 * S), outline=INK, width=8 * S)
        d.ellipse(((32 - r) * S, (34 - r) * S, (32 + r) * S, (34 + r) * S), outline=(210, 170, 110, 255), width=5 * S)


def hook(d):
    d.arc((18 * S, 28 * S, 42 * S, 54 * S), 0, 200, fill=INK, width=8 * S)
    d.arc((18 * S, 28 * S, 42 * S, 54 * S), 0, 200, fill=(235, 225, 200, 255), width=4 * S)
    line(d, [(42, 41), (42, 10)], (235, 225, 200, 255), 3)
    poly(d, [(16, 40), (22, 34), (22, 44)], (235, 225, 200, 255), 1)


def ribbon(d):
    poly(d, [(32, 30), (10, 16), (12, 44)], (250, 140, 60, 255), 3)
    poly(d, [(32, 30), (54, 16), (52, 44)], (250, 140, 60, 255), 3)
    poly(d, [(30, 32), (22, 58), (30, 54)], (250, 140, 60, 255), 2)
    poly(d, [(34, 32), (42, 58), (34, 54)], (250, 140, 60, 255), 2)
    ell(d, (27, 25, 37, 35), (255, 180, 100, 255), 2)


def scarf(d):
    poly(d, [(10, 16), (54, 16), (54, 30), (10, 30)], (140, 90, 200, 255), 3)
    poly(d, [(36, 28), (50, 28), (50, 58), (36, 58)], (140, 90, 200, 255), 3)
    for x in (38, 42, 46):
        d.line(P([(x, 52), (x, 58)]), fill=(200, 170, 250, 255), width=2 * S)


def mushroom(d):
    poly(d, [(26, 32), (38, 32), (40, 56), (24, 56)], CREAM, 3)
    ell(d, (8, 12, 56, 38), (170, 100, 60, 255))
    for x, y in [(20, 22), (34, 18), (44, 26)]:
        d.ellipse(((x - 3) * S, (y - 3) * S, (x + 3) * S, (y + 3) * S), fill=(230, 190, 150, 255))


def berries(d):
    for x, y in [(22, 30), (40, 30), (31, 44), (18, 46), (44, 46)]:
        ell(d, (x - 8, y - 8, x + 8, y + 8), (110, 50, 140, 255), 2)
        hi(d, (x - 5, y - 5, x - 1, y - 1), (230, 190, 255, 160))
    poly(d, [(30, 20), (20, 8), (36, 12)], LEAF, 2)


def herb(d):
    for a in (-30, 0, 30):
        r = math.radians(a)
        tx, ty = 32 + 22 * math.sin(r), 34 - 22 * math.cos(r)
        line(d, [(32, 56), (tx, ty)], (90, 150, 70, 255), 2)
        poly(d, [(tx, ty - 8), (tx + 7, ty + 2), (tx, ty + 8), (tx - 7, ty + 2)], LEAF, 2)
    line(d, [(24, 50), (40, 50)], (200, 160, 90, 255), 3)


def firewood(d):
    for y, o in [(40, 0), (28, 6), (16, 12)]:
        poly(d, [(8 + o, y), (52 - o * 0.3, y), (52 - o * 0.3, y + 12), (8 + o, y + 12)], (150, 96, 56, 255), 3)
        ell(d, (46 - o * 0.3, y, 58 - o * 0.3, y + 12), (220, 180, 120, 255), 2)


def feather(d):
    poly(d, [(14, 54), (22, 30), (40, 10), (50, 14), (40, 36), (22, 52)], BLUE, 3)
    d.polygon(P([(30, 30), (40, 14), (46, 16), (38, 32)]), fill=GOLD)
    line(d, [(12, 58), (44, 14)], CREAM, 2)


def scales(d):
    for x, y in [(22, 24), (40, 24), (31, 38), (18, 44), (44, 44)]:
        poly(d, [(x - 9, y), (x, y - 10), (x + 9, y), (x, y + 10)], (90, 170, 100, 255), 2)
        d.line(P([(x - 3, y - 3), (x + 3, y - 3)]), fill=(200, 240, 200, 255), width=2 * S)


def fang(d):
    poly(d, [(18, 12), (46, 12), (34, 58)], CREAM, 3)
    poly(d, [(18, 12), (46, 12), (44, 20), (20, 20)], (200, 180, 150, 255), 2)


def bowl(fill, bits):
    def f(d):
        poly(d, [(6, 30), (58, 30), (48, 54), (16, 54)], (180, 120, 80, 255), 3)
        d.ellipse((8 * S, 24 * S, 56 * S, 36 * S), fill=fill)
        for x, y, c in bits:
            ell(d, (x - 4, y - 3, x + 4, y + 3), c, 1)
    return f


def pie(d):
    poly(d, [(8, 34), (56, 34), (50, 52), (14, 52)], (190, 130, 70, 255), 3)
    ell(d, (8, 20, 56, 42), (226, 170, 90, 255))
    for x in (20, 32, 44):
        d.line(P([(x - 6, 26), (x + 6, 36)]), fill=(180, 120, 60, 255), width=2 * S)
    poly(d, [(22, 12), (34, 8), (40, 16), (30, 20)], BLUE, 2)


def pancakes(d):
    for y in (44, 36, 28):
        ell(d, (10, y - 6, 54, y + 6), (226, 170, 90, 255), 2)
    poly(d, [(22, 20), (42, 20), (40, 30), (24, 30)], GOLD, 2)
    line(d, [(30, 28), (28, 40)], GOLD, 2)


def flask(d):
    ell(d, (12, 22, 52, 58), (110, 190, 230, 255))
    poly(d, [(26, 8), (38, 8), (38, 24), (26, 24)], (200, 150, 100, 255), 3)
    hi(d, (18, 30, 26, 44))


def cloak(d):
    poly(d, [(20, 10), (44, 10), (56, 58), (8, 58)], (90, 160, 70, 255), 3)
    for x in (16, 26, 38, 48):
        poly(d, [(x - 6, 58), (x, 48), (x + 6, 58)], (70, 130, 60, 255), 1)
    ell(d, (28, 10, 36, 18), GOLD, 2)


def bracelet(d):
    d.ellipse((12 * S, 18 * S, 52 * S, 50 * S), outline=INK, width=10 * S)
    d.ellipse((14 * S, 20 * S, 50 * S, 48 * S), outline=(90, 150, 70, 255), width=6 * S)
    for x, y in [(14, 30), (32, 18), (50, 36)]:
        poly(d, [(x, y - 5), (x + 7, y), (x, y + 5), (x - 7, y)], LEAF, 1)


def purse(d):
    pouch((170, 110, 60, 255))(d)
    ell(d, (38, 38, 54, 54), GOLD, 2)


ICONS = {
    "apple": apple, "pear": pear, "plum": plum, "carrot": carrot, "cabbage": cabbage, "tomato": tomato,
    "trout": fish((150, 170, 200, 255), (230, 220, 210, 255)), "perch": fish((140, 170, 90, 255), (240, 220, 150, 255)),
    "honey_bread": bread, "acorn_bun": bun, "honey_cake": cake, "sausage": sausage,
    "cinnamon": bark, "ember_root": pile((214, 70, 40, 255), (250, 140, 90, 255)),
    "sap_salt": pile((236, 224, 170, 255), (255, 250, 230, 255)),
    "willow_tea": cup, "moss_salve": jar((110, 170, 90, 255), (240, 230, 200, 255)), "honey_jar": jar(GOLD),
    "rice_seed": pouch((210, 190, 140, 255), (250, 240, 210, 255)), "flower_seeds": pouch((200, 130, 170, 255), (90, 60, 40, 255)),
    "sapling": sapling, "rope": rope, "lamp_oil": jar((230, 200, 110, 255), (120, 80, 50, 255)), "fishing_hook": hook,
    "ribbon": ribbon, "scarf": scarf, "mushroom": mushroom, "berries": berries, "herb": herb, "firewood": firewood,
    "feather": feather, "snake_scale": scales, "snake_fang": fang,
    "veg_stew": bowl((200, 110, 60, 255), [(22, 30, (240, 130, 40, 255)), (34, 28, GREEN), (44, 31, (240, 130, 40, 255))]),
    "fruit_salad": bowl((250, 230, 200, 255), [(20, 29, RED), (30, 27, GOLD), (40, 30, (130, 60, 140, 255)), (48, 28, GREEN)]),
    "fish_pie": pie, "honey_pancakes": pancakes, "flask": flask, "leaf_cloak": cloak, "vine_bracelet": bracelet,
    "bundle": pouch((180, 140, 90, 255)), "purse": purse,
}


if __name__ == "__main__":
    for name, fn in ICONS.items():
        im = canvas(64, 64)
        fn(ImageDraw.Draw(im))
        save(im, name)
    print("wrote", len(ICONS), "icons")
