"""Paint the in-game world map from the game's own level art.

    godot --headless --path . res://tests/tools/run.tscn -- tool=gen_world_map
    python3 tools/story/world_map.py

Reads assets/ui/map/world_map.json (where each level sits, from the Map Flow
board) and the level previews in addons/map_flow/previews, and writes for each
region (heartwood, thornhold, frostveil):

  assets/ui/map/<region>.webp         the painted map: every level's own
                                      painting, stitched, on a ground that is
                                      blended from the neighbouring art
  assets/ui/map/<region>_sketch.webp  the same map as an ink sketch on
                                      parchment, shown for places not yet
                                      visited

No new artwork is invented: colours, paper and ink are all sampled from the
existing levels and the parchment of assets/ui/dialogue_box.png.
Run from the project root. Needs Pillow, numpy, scipy.
"""
import json
import os

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
MAP = os.path.join(ROOT, "assets/ui/map")
PREVIEWS = os.path.join(ROOT, "addons/map_flow/previews")

# Parchment and ink, sampled from assets/ui/dialogue_box.png.
PAPER = np.array([226, 168, 114], np.float32)
PAPER_LIGHT = np.array([238, 205, 160], np.float32)
INK = np.array([92, 44, 48], np.float32)

# How the ground between maps is painted, per region.
GROUND = {
    "heartwood": {"dark": 0.62, "feather": 10, "ink": 0.8},   # deep forest canopy
    "thornhold": {"dark": 0.42, "feather": 0, "ink": 0.8},    # dark castle stone
    "frostveil": {"dark": 0.92, "feather": 8, "ink": 0.45},   # snowfields (busy art: lighter ink)
    "ice_castle": {"dark": 0.42, "feather": 0, "ink": 0.7},   # frozen halls
}


def picture(tid):
    """The level's Map Flow preview, or its first painted background if it has none yet."""
    p = os.path.join(PREVIEWS, tid + ".webp")
    if os.path.exists(p):
        return p
    for d in ("scenes/levels", "scenes/levels/snow"):
        scene = os.path.join(ROOT, d, tid + ".tscn")
        if os.path.exists(scene):
            m = __import__("re").search(r'type="Texture2D" path="res://([^"]+)"', open(scene).read())
            if m:
                return os.path.join(ROOT, m.group(1))
    raise FileNotFoundError(tid)


def paper_grain(w, h, seed=7):
    rng = np.random.default_rng(seed)
    g = rng.normal(0, 1, (h // 8 + 1, w // 8 + 1)).astype(np.float32)
    g = ndimage.gaussian_filter(g, 2.0)
    g = np.array(Image.fromarray(g / (g.std() + 1e-6)).resize((w, h), Image.BICUBIC))
    fine = ndimage.gaussian_filter(rng.normal(0, 1, (h, w)).astype(np.float32), 0.7)
    fine /= fine.std() + 1e-6
    return (g * 0.3 + fine * 0.7) / 16.0


def fill_gaps(rgb, alpha, sigma):
    """Normalised blur: spreads neighbouring colours into the empty ground."""
    out = np.zeros_like(rgb)
    w = ndimage.gaussian_filter(alpha, sigma)
    for c in range(3):
        out[..., c] = ndimage.gaussian_filter(rgb[..., c] * alpha, sigma)
    return out / np.maximum(w, 1e-4)[..., None]


def build(region, data):
    W, H = map(int, data["size"])
    tiles = data["tiles"]
    rgb = np.zeros((H, W, 3), np.float32)
    alpha = np.zeros((H, W), np.float32)
    feather = GROUND[region]["feather"]
    for tid, (x, y, w, h) in tiles.items():
        x, y, w, h = int(x), int(y), int(w), int(h)
        im = Image.open(picture(tid)).convert("RGBA").resize((w, h), Image.LANCZOS)
        a = np.asarray(im, np.float32)[..., 3] / 255.0
        im = im.convert("RGB")
        if feather:
            a = a * np.minimum.reduce([np.clip((np.arange(w)[None, :] + 1) / feather, 0, 1).repeat(h, 0),
                                   np.clip((w - np.arange(w)[None, :]) / feather, 0, 1).repeat(h, 0),
                                   np.clip((np.arange(h)[:, None] + 1) / feather, 0, 1).repeat(w, 1),
                                   np.clip((h - np.arange(h)[:, None]) / feather, 0, 1).repeat(w, 1)])
        x0, y0 = max(x, 0), max(y, 0)
        x1, y1 = min(x + w, W), min(y + h, H)
        src = np.asarray(im, np.float32)[y0 - y:y1 - y, x0 - x:x1 - x]
        sa = a[y0 - y:y1 - y, x0 - x:x1 - x]
        rgb[y0:y1, x0:x1] = rgb[y0:y1, x0:x1] * (1 - sa[..., None]) + src * sa[..., None]
        alpha[y0:y1, x0:x1] = np.maximum(alpha[y0:y1, x0:x1], sa)

    # Ground: the art's own colours spread out and darkened (or lightened for snow).
    mean = (rgb * alpha[..., None]).sum((0, 1)) / max(alpha.sum(), 1)
    ground = fill_gaps(rgb, alpha, 60) * 0.35 + mean * 0.65
    k = GROUND[region]["dark"]
    ground = ground * k if k < 0.9 else ground * 0.55 + 255 * 0.45 * k
    grain = paper_grain(W, H)
    ground = ground * (1 + grain[..., None])
    painted = ground * (1 - alpha[..., None]) + rgb * alpha[..., None]

    # Soft ink shadow around each map so they read as places on the page.
    edge = ndimage.gaussian_filter((alpha > 0.5).astype(np.float32), 6) * (alpha < 0.5)
    painted = painted * (1 - edge[..., None] * 0.35)

    # Fade the outer border into parchment, like a painting on a page.
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    border = np.minimum.reduce([xx, W - 1 - xx, yy, H - 1 - yy])
    fade = np.clip((border - 6) / 70.0, 0, 1)
    page = PAPER_LIGHT * (1 + grain[..., None])
    painted = page * (1 - fade[..., None]) + painted * fade[..., None]
    Image.fromarray(np.clip(painted, 0, 255).astype(np.uint8)).save(
        os.path.join(MAP, region + ".webp"), quality=90)

    # Ink sketch: the painting's edges in ink, over a faint sepia wash, on parchment.
    lum = rgb @ np.array([0.3, 0.55, 0.15], np.float32)
    filled = fill_gaps(lum[..., None].repeat(3, 2), alpha, 4)[..., 0]
    lum = lum * alpha + filled * (1 - alpha)
    lines = np.abs(ndimage.gaussian_filter(lum, 1.0) - ndimage.gaussian_filter(lum, 3.0))
    inside = ndimage.binary_erosion(alpha > 0.5, iterations=4).astype(np.float32)
    lines = np.clip((lines - 2.5) / 10.0, 0, 1) * ndimage.gaussian_filter(inside, 2)
    wash = (1 - lum / 255.0)[..., None] * 0.22 * alpha[..., None]
    sketch = page * (1 - wash) + (INK * 0.6 + page * 0.4) * wash
    ink = GROUND[region]["ink"]
    sketch = sketch * (1 - lines[..., None] * ink) + INK * lines[..., None] * ink
    sketch = page * (1 - fade[..., None]) + sketch * fade[..., None]
    Image.fromarray(np.clip(sketch, 0, 255).astype(np.uint8)).save(
        os.path.join(MAP, region + "_sketch.webp"), quality=88)
    print("painted", region, W, H)


def icons():
    """Small UI pieces cut or built from the game's own art."""
    box = Image.open(os.path.join(ROOT, "assets/ui/dialogue_box.png")).convert("RGBA")
    # The wooden name plank under the portrait frame.
    box.crop((96, 330, 432, 402)).save(os.path.join(MAP, "plank.png"))
    # The parchment panel (top right) for the quest panel and map page.
    box.crop((452, 42, 1502, 408)).save(os.path.join(MAP, "parchment.png"))
    # Map button: the round frame of btn_bag.png with a folded map drawn in the same ink.
    from PIL import ImageDraw
    bag = Image.open(os.path.join(ROOT, "assets/ui/btn_bag.png")).convert("RGBA")
    S = 4
    big = bag.resize((bag.width * S, bag.height * S), Image.LANCZOS)
    a = np.asarray(big).astype(np.float32)
    cx, cy = big.width / 2, big.height / 2
    yy, xx = np.mgrid[0:big.height, 0:big.width]
    r = np.hypot(xx - cx, yy - cy)
    inner = r < big.width * 0.36
    slate = np.median(a[(r > big.width * 0.30) & (r < big.width * 0.34)], axis=0)
    a[inner] = slate
    out = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(out)
    u = big.width / 256.0
    ink = tuple(int(v) for v in INK) + (255,)
    panels = [[(70, 88), (110, 74), (110, 176), (70, 190)], [(110, 74), (148, 88), (148, 190), (110, 176)],
              [(148, 88), (188, 74), (188, 176), (148, 190)]]
    fills = [tuple(int(v) for v in PAPER_LIGHT) + (255,), tuple(int(v) for v in PAPER) + (255,), tuple(int(v) for v in PAPER_LIGHT) + (255,)]
    for p, f in zip(panels, fills):
        d.polygon([(x * u, y * u) for x, y in p], fill=f, outline=ink, width=int(5 * u))
    # A dotted trail and a red cross, like the paths on the painted map.
    for i, (x, y) in enumerate([(84, 160), (96, 148), (108, 138), (122, 134), (136, 128), (150, 120), (160, 110)]):
        d.ellipse([(x - 4) * u, (y - 4) * u, (x + 4) * u, (y + 4) * u], fill=ink)
    red = (200, 60, 56, 255)
    for dx in (-1, 1):
        d.line([((170 - 10) * u, (100 - 10 * dx) * u), ((170 + 10) * u, (100 + 10 * dx) * u)], fill=red, width=int(7 * u))
    out.resize(bag.size, Image.LANCZOS).save(os.path.join(ROOT, "assets/ui/btn_map.png"))


if __name__ == "__main__":
    data = json.load(open(os.path.join(MAP, "world_map.json")))
    for region in data:
        build(region, data[region])
    icons()
