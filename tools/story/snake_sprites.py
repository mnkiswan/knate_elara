"""Cut the five snake sprite sheets into Godot SpriteFrames.

Usage:  python3 tools/story/snake_sprites.py <folder with the sheets> [repo root]

The sheets are the artist's transparent PNGs (one frame = one blob of opaque
pixels). Frames are found by connected components, grouped into rows, and
mapped to animations below. Right-facing rows are drawn as mirrors of the
left-facing rows, so they are read right-to-left.

Outputs, per snake kind:  assets/characters/snake_<kind>/snake_<kind>_{atlas.png,frames.tres,sprite.tscn}
and the spitter's venom blob:  assets/fx/venom_blob.png
"""
import json, math, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

Image.MAX_IMAGE_PIXELS = None
SRC = sys.argv[1] if len(sys.argv) > 1 else '/mnt/user-data/uploads'
ROOT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), '..', '..')
OUT = os.path.join(ROOT, 'assets', 'characters')

SHEETS = {  # kind: (main sheet, attack sheet)
    'basic': ('SnakeUpdated-colored.png', 'basicSnakeAttack.png'),
    'ambush': ('Ambush.png', 'ambushAttack.png'),
    'speed': ('Speed.png', 'flashAttack.png'),
    'tank': ('Tank.png', 'tankAttack.png'),
    'spitter': ('Spitter .png', 'spitAttack.png'),
}
# Height of the idle pose on screen, in pixels (the old green snake was 118).
HEIGHT = {'basic': 112, 'ambush': 108, 'speed': 96, 'tank': 150, 'spitter': 116}
FPS = {'idle': 6, 'run': 10, 'attack': 14, 'hurt': 12, 'death': 9}


def find(name):
    for f in os.listdir(SRC):
        if f.endswith(name) or f.replace('_', ' ').endswith(name) or f.endswith(name.replace(' ', '_')):
            return os.path.join(SRC, f)
    raise SystemExit('missing sheet ' + name)


class Sheet:
    def __init__(self, path, thr=40, dil=12, minpix=3000):
        self.img = Image.open(path).convert('RGBA')
        a = np.array(self.img)
        m = a[..., 3] > thr
        self.lab, n = ndimage.label(ndimage.binary_dilation(m, iterations=dil))
        self.blobs = []
        for i, sl in enumerate(ndimage.find_objects(self.lab)):
            if (m[sl] & (self.lab[sl] == i + 1)).sum() < minpix:
                continue
            self.blobs.append(dict(id=i + 1, x0=sl[1].start, y0=sl[0].start, x1=sl[1].stop, y1=sl[0].stop))
        self.arr = a

    def rows(self, bands=None):
        """Blobs grouped into rows by vertical centre; `bands` = explicit y splits."""
        bs = sorted(self.blobs, key=lambda b: (b['y0'] + b['y1']) / 2)
        rows = []
        if bands:
            edges = [-1] + bands + [10 ** 9]
            for lo, hi in zip(edges, edges[1:]):
                rows.append(sorted([b for b in bs if lo <= (b['y0'] + b['y1']) / 2 < hi], key=lambda b: b['x0']))
            return rows
        for b in bs:
            cy = (b['y0'] + b['y1']) / 2
            if rows and abs(cy - rows[-1][0]) < (b['y1'] - b['y0']) * 0.45:
                rows[-1][1].append(b)
            else:
                rows.append([cy, [b]])
        return [sorted(r, key=lambda b: b['x0']) for _, r in rows]

    def cut(self, b):
        sl = (slice(b['y0'], b['y1']), slice(b['x0'], b['x1']))
        a = self.arr[sl].copy()
        a[..., 3] = np.where(self.lab[sl] == b['id'], a[..., 3], 0)
        im = Image.fromarray(a)
        bb = im.getbbox()
        return im.crop(bb), (b['x0'] + bb[0], b['y0'] + bb[1], b['x0'] + bb[2], b['y0'] + bb[3])


def side_layout(sh):
    """Ambush / Speed / Tank / Spitter: 5 rows (idle+move, idle+move, hurt, fall, lie)."""
    r = sh.rows()
    assert [len(x) for x in r] == [8, 8, 8, 6, 4], [len(x) for x in r]
    rr = lambda row: list(reversed(row))
    A = {}
    A['idle_left'] = r[0][:4]
    A['run_left'] = r[0][:4] + r[0][4:]
    A['idle_right'] = rr(r[1])[:4]
    A['run_right'] = rr(r[1])[:4] + rr(r[1])[4:]
    A['hurt_left'] = r[2][4:]
    A['hurt_right'] = rr(r[2][:4])
    A['death_left'] = r[3][3:] + r[4][2:]
    A['death_right'] = rr(r[3][:3]) + rr(r[4][:2])
    return A


def basic_layout(sh):
    r = sh.rows()
    sizes = [len(x) for x in r]
    assert sizes == [8, 8, 4, 4, 3, 4, 2, 8, 3, 4, 2], sizes
    rr = lambda row: list(reversed(row))
    A = {}
    A['idle_left'] = r[0][:4]
    A['run_left'] = r[0]
    A['idle_right'] = rr(r[1])[:4]
    A['run_right'] = rr(r[1])
    A['idle_up'] = r[3]
    A['run_up'] = r[3] + r[5]
    A['idle_down'] = r[7][:4]
    A['run_down'] = r[7][:4] + r[9]
    A['hurt_left'] = r[2]
    A['hurt_right'] = rr(r[7][4:])
    A['death_left'] = r[4] + r[6]
    A['death_right'] = rr(r[8]) + rr(r[10])
    return A


def attack_layout(sh, kind):
    xs = sorted(sh.blobs, key=lambda b: b['y0'])
    mid = (min(b['y0'] for b in xs) + max(b['y1'] for b in xs)) / 2
    top = sorted([b for b in xs if (b['y0'] + b['y1']) / 2 < mid], key=lambda b: b['x0'])
    bot = sorted([b for b in xs if (b['y0'] + b['y1']) / 2 >= mid], key=lambda b: b['x0'])
    proj = None
    if kind == 'spitter':
        # Drop the lone venom blobs and the frame where blob and snake touch.
        blobs = [b for b in top + bot if b['x1'] - b['x0'] < 220]
        proj = blobs[0]
        top = [b for b in top if b not in blobs and b['x1'] - b['x0'] < 500]
        bot = [b for b in bot if b not in blobs and b['x1'] - b['x0'] < 500]
    return {'attack_left': top, 'attack_right': list(reversed(bot))}, proj


def build(kind):
    main = Sheet(find(SHEETS[kind][0]))
    atk = Sheet(find(SHEETS[kind][1]))
    anims = basic_layout(main) if kind == 'basic' else side_layout(main)
    aanims, proj = attack_layout(atk, kind)
    ref_img, _ = main.cut(anims['idle_left'][0])
    scale = HEIGHT[kind] / ref_img.height
    a0, _ = atk.cut(aanims['attack_left'][0])
    ascale = HEIGHT[kind] / a0.height
    frames = {}   # name -> list of (img, x_left, y_top) relative to feet origin
    cache = {}

    def place(sheet, b, sc, lift=0.0):
        key = (id(sheet), b['id'], round(lift, 1))
        if key in cache:
            return cache[key]
        im, box = sheet.cut(b)
        im = im.resize((max(1, round(im.width * sc)), max(1, round(im.height * sc))), Image.LANCZOS)
        al = np.array(im)[..., 3].astype(float)
        cols = al.sum(0)
        cx = (cols * np.arange(len(cols))).sum() / max(1.0, cols.sum())
        cache[key] = (im, -cx, -im.height - lift)
        return cache[key]

    for name, blobs in anims.items():
        frames[name] = [place(main, b, scale) for b in blobs]
    for name, blobs in aanims.items():
        # Keep the leap: lift each frame by how far it sits above the row's
        # baseline (interpolated between the first and last frames' feet).
        b0, b1 = blobs[0]['y1'], blobs[-1]['y1']
        out = []
        for i, b in enumerate(blobs):
            _, box = atk.cut(b)
            base = b0 + (b1 - b0) * i / max(1, len(blobs) - 1)
            out.append(place(atk, b, ascale, max(0.0, (base - box[3]) * ascale)))
        frames[name] = out

    # One shared cell around the feet origin.
    minx = min(x for fl in frames.values() for _, x, _ in fl)
    maxx = max(x + im.width for fl in frames.values() for im, x, _ in fl)
    miny = min(y for fl in frames.values() for _, _, y in fl)
    half = math.ceil(max(-minx, maxx)) + 2
    top = math.ceil(-miny) + 2
    W, H = 2 * half, top + 4
    uniq = []
    for fl in frames.values():
        for f in fl:
            if all(f[0] is not u for u in uniq):
                uniq.append(f[0])
    # Shelf-pack the atlas.
    order = sorted(range(len(uniq)), key=lambda i: -uniq[i].height)
    x = y = rowh = AW = 0
    pos = [None] * len(uniq)
    for i in order:
        w, h = uniq[i].size
        if x + w + 2 > 2048:
            x, y, rowh = 0, y + rowh + 2, 0
        pos[i] = (x, y)
        x += w + 2
        rowh = max(rowh, h)
        AW = max(AW, x)
    atlas = Image.new('RGBA', (AW, y + rowh), (0, 0, 0, 0))
    for im, p in zip(uniq, pos):
        atlas.paste(im, p)
    cid = 'snake_' + kind
    d = os.path.join(OUT, cid)
    os.makedirs(d, exist_ok=True)
    atlas.save(os.path.join(d, cid + '_atlas.png'), optimize=True)
    subs, sid, anim_txt = [], {}, []
    for name, fl in frames.items():
        parts = []
        for im, fx, fy in fl:
            ui = next(i for i, u in enumerate(uniq) if u is im)
            l, t = round(fx + half), round(fy + top)
            key = (ui, l, t)
            if key not in sid:
                sid[key] = 'AtlasTexture_%d' % (len(sid) + 1)
                ax, ay = pos[ui]
                subs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("1_atlas")\n'
                            'region = Rect2(%d, %d, %d, %d)\nmargin = Rect2(%d, %d, %d, %d)\nfilter_clip = true\n'
                            % (sid[key], ax, ay, im.width, im.height, l, t, W - im.width, H - im.height))
            parts.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sid[key])
        base = name.split('_')[0]
        loop = base in ('idle', 'run')
        anim_txt.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %.1f\n}'
                        % (', '.join(parts), 'true' if loop else 'false', name, FPS[base]))
    res = 'res://assets/characters/%s/' % cid
    with open(os.path.join(d, cid + '_frames.tres'), 'w') as f:
        f.write('[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n'
                '[ext_resource type="Texture2D" path="%s%s_atlas.png" id="1_atlas"]\n\n' % (len(subs) + 2, res, cid))
        f.write('\n'.join(subs))
        f.write('\n[resource]\nanimations = [%s]\n' % ', '.join(anim_txt))
    with open(os.path.join(d, cid + '_sprite.tscn'), 'w') as f:
        f.write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="SpriteFrames" path="%s%s_frames.tres" id="1_frames"]\n\n'
                '[node name="Sprite" type="AnimatedSprite2D"]\nsprite_frames = ExtResource("1_frames")\nanimation = &"idle_left"\n'
                'centered = false\noffset = Vector2(%d, %d)\n' % (res, cid, -half, -top))
    print(cid, 'cell', W, H, 'atlas', atlas.size, 'frames', len(uniq), {k: len(v) for k, v in frames.items()})
    if proj:
        im, _ = atk.cut(proj)
        im = im.resize((round(im.width * ascale * 1.3), round(im.height * ascale * 1.3)), Image.LANCZOS)
        im.save(os.path.join(ROOT, 'assets', 'fx', 'venom_blob.png'), optimize=True)
        print('venom_blob', im.size)
    return frames, (W, H, half, top)


if __name__ == '__main__':
    for k in SHEETS:
        build(k)
