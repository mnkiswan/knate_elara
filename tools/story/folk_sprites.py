"""Cut the Heartwood folk sheets (farmers, gardeners, children, the Elder) into
Godot SpriteFrames.

Usage:  python3 tools/story/folk_sprites.py <folder with the sheets> [repo root]

Sheets (the artist's transparent PNGs, one frame = one blob of pixels):
  couplefarmer.png   two rice farmers, 9-frame planting loop each (him left, her right)
  couplegardner.png  two gardeners: walk down/up/right/left (8 each), then idle
                     front/back and a 7-frame raking loop front/back (him left, her right)
  childrens...png    rows: boy, girl, Thorn (already has art), Elder Willowbark; 8 frames each
                     (also writes the Elder's dialogue portrait)

Outputs, per character:  assets/characters/folk/<id>/<id>_{atlas.png,frames.tres,sprite.tscn}
The sprite's origin is the feet, like every other actor.
"""
import math, os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from snake_sprites import Sheet  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
SRC = sys.argv[1] if len(sys.argv) > 1 else '/mnt/user-data/uploads'
ROOT = sys.argv[2] if len(sys.argv) > 2 else os.path.join(os.path.dirname(__file__), '..', '..')
OUT = os.path.join(ROOT, 'assets', 'characters', 'folk')

# On-screen height of the first idle frame, in pixels (market merchants are ~170).
HEIGHT = {'farmer_hollis': 150, 'farmer_wren': 146, 'gardener_basil': 150, 'gardener_bramble': 146,
          'child_boy': 118, 'child_girl': 112, 'elder_willowbark': 172}
FPS = {'idle': 5, 'run': 10, 'work': 6}


def find(*keys):
    for f in os.listdir(SRC):
        low = f.lower()
        if all(k in low for k in keys):
            return os.path.join(SRC, f)
    raise SystemExit('missing sheet with ' + ' '.join(keys))


def write(cid, frames):
    """frames: anim name -> list of (sheet, blob). Writes atlas, SpriteFrames, sprite scene."""
    ref_sheet, ref_blob = frames['idle_down'][0]
    ref, _ = ref_sheet.cut(ref_blob)
    sc = HEIGHT[cid] / ref.height
    cache, placed = {}, {}
    for name, fl in frames.items():
        out = []
        for sh, b in fl:
            key = (id(sh), b['id'])
            if key not in cache:
                im, _ = sh.cut(b)
                im = im.resize((max(1, round(im.width * sc)), max(1, round(im.height * sc))), Image.LANCZOS)
                al = np.array(im)[..., 3].astype(float)
                # Centre on the body, not on tools or ripples: use the top 70% of the frame.
                top = al[: int(im.height * 0.7)]
                cols = top.sum(0)
                cx = (cols * np.arange(len(cols))).sum() / max(1.0, cols.sum())
                cache[key] = (im, -cx, -im.height)
            out.append(cache[key])
        placed[name] = out
    minx = min(x for fl in placed.values() for _, x, _ in fl)
    maxx = max(x + im.width for fl in placed.values() for im, x, _ in fl)
    miny = min(y for fl in placed.values() for _, _, y in fl)
    half = math.ceil(max(-minx, maxx)) + 2
    top = math.ceil(-miny) + 2
    W, H = 2 * half, top + 4
    uniq = list({id(v[0]): v[0] for v in cache.values()}.values())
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
    d = os.path.join(OUT, cid)
    os.makedirs(d, exist_ok=True)
    atlas.save(os.path.join(d, cid + '_atlas.png'), optimize=True)
    subs, sid, anim_txt = [], {}, []
    for name, fl in placed.items():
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
        anim_txt.append('{\n"frames": [%s],\n"loop": true,\n"name": &"%s",\n"speed": %.1f\n}'
                        % (', '.join(parts), name, FPS[base]))
    res = 'res://assets/characters/folk/%s/' % cid
    with open(os.path.join(d, cid + '_frames.tres'), 'w') as f:
        f.write('[gd_resource type="SpriteFrames" load_steps=%d format=3]\n\n'
                '[ext_resource type="Texture2D" path="%s%s_atlas.png" id="1_atlas"]\n\n' % (len(subs) + 2, res, cid))
        f.write('\n'.join(subs))
        f.write('\n[resource]\nanimations = [%s]\n' % ', '.join(anim_txt))
    with open(os.path.join(d, cid + '_sprite.tscn'), 'w') as f:
        f.write('[gd_scene load_steps=2 format=3]\n\n[ext_resource type="SpriteFrames" path="%s%s_frames.tres" id="1_frames"]\n\n'
                '[node name="Sprite" type="AnimatedSprite2D"]\nsprite_frames = ExtResource("1_frames")\nanimation = &"idle_down"\n'
                'autoplay = "idle_down"\ncentered = false\noffset = Vector2(%d, %d)\n' % (res, cid, -half, -top))
    print(cid, 'cell', W, H, 'atlas', atlas.size, {k: len(v) for k, v in placed.items()})


def farmers():
    sh = Sheet(find('farmer'), dil=8, minpix=1500)
    rows = sh.rows()
    assert [len(r) for r in rows] == [2] * 9, [len(r) for r in rows]
    for col, cid in ((0, 'farmer_hollis'), (1, 'farmer_wren')):
        f = [(sh, r[col]) for r in rows]
        write(cid, {'idle_down': [f[0], f[0], f[8], f[8]], 'work_down': f})


def gardeners():
    sh = Sheet(find('gard'), dil=3, minpix=1500)
    bands = [630, 1000, 1370, 1750, 2150, 2510, 2880, 3250, 3600, 3970, 4330]
    rows = sh.rows(bands)
    mid = 2300
    for side, cid in ((0, 'gardener_basil'), (1, 'gardener_bramble')):
        r = [[b for b in row if (b['x0'] < mid) == (side == 0)] for row in rows]
        assert [len(x) for x in r] == [8, 8, 8, 8] + [2] * 8, [len(x) for x in r]
        g = lambda row: [(sh, b) for b in row]
        write(cid, {
            'idle_down': [(sh, r[4][0])], 'idle_up': [(sh, r[4][1])],
            'run_down': g(r[0]), 'run_up': g(r[1]), 'run_right': g(r[2]), 'run_left': g(r[3]),
            'work_down': [(sh, r[i][0]) for i in range(5, 12)],
            'work_up': [(sh, r[i][1]) for i in range(5, 12)],
        })


def children():
    sh = Sheet(find('children'), dil=6, minpix=1500)
    rows = sh.rows()
    assert [len(r) for r in rows] == [8, 8, 8, 8], [len(r) for r in rows]
    for i, cid in ((0, 'child_boy'), (1, 'child_girl'), (3, 'elder_willowbark')):
        f = [(sh, b) for b in rows[i]]
        write(cid, {'idle_down': f, 'run_down': f})
    # The Elder's dialogue portrait: head and shoulders of his first frame.
    im, _ = sh.cut(rows[3][0])
    im = im.crop((0, 0, im.width, int(im.height * 0.72)))
    im = im.resize((round(im.width * 300 / im.height), 300), Image.LANCZOS)
    im.save(os.path.join(ROOT, 'assets', 'portraits', 'elder', 'default.png'), optimize=True)
    print('elder portrait', im.size)


if __name__ == '__main__':
    farmers()
    gardeners()
    children()
