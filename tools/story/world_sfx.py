"""Synthesised wildlife, village and ambience sounds for the populated Heartwood.

    python3 tools/story/world_sfx.py
writes  assets/audio/sfx/{bird_chirp,bird_flutter,bee_buzz,frog_croak,frog_plop,
        duck_quack,chicken_cluck,sheep_baa,cow_moo,hoe_thunk,chime}.wav
and     assets/audio/music/{meadow_amb,brook_amb,market_amb}.ogg  (seamless loops)
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from synth import *  # noqa: E402,F401  (numpy as np, SR, t, noise, lp, hp, bp, env, reverb, write, saw, sine)

ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
SFX = os.path.join(ROOT, "assets", "audio", "sfx")
MUSIC = os.path.join(ROOT, "assets", "audio", "music")
R = np.random.default_rng(11)


def norm(x, g=0.9):
    return x / (np.max(np.abs(x)) + 1e-9) * g


def mix(*xs):
    L = max(len(x) for x in xs)
    out = np.zeros(L)
    for x in xs:
        out[:len(x)] += x
    return out


def at(x, start, total):
    out = np.zeros(int(total * SR))
    i = int(start * SR)
    n = min(len(x), len(out) - i)
    if n > 0:
        out[i:i + n] += x[:n]
    return out


def glide(f0, f1, d, curve=1.0):
    tt = t(d)
    k = (tt / d) ** curve
    f = f0 + (f1 - f0) * k
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def gl_saw(f, d):
    ph = np.cumsum(f) / SR
    return 2 * (ph - np.floor(ph + 0.5))


def tone_env(d, a=0.005, r=0.05):
    return env(d, a, 0.02, 1.0, r)


def save_sfx(name, x, rev=None):
    y = np.stack([x, x], 1)
    if rev:
        y = reverb(y, *rev)
    write(os.path.join(SFX, name + ".wav"), norm(y, 0.85), ogg=False)


# ------------------------------------------------------------------ wildlife
def chirp_note(f0, f1, d):
    return glide(f0, f1, d, 0.6) * np.sin(np.pi * np.linspace(0, 1, int(d * SR))) ** 1.5


def bird_chirp():
    total = 0.75
    out = np.zeros(int(total * SR))
    start = 0.0
    base = 3200
    for k in range(4):
        d = 0.05 + 0.03 * R.random()
        n = chirp_note(base * (1 + 0.15 * R.random()), base * (1.35 + 0.2 * R.random()), d)
        out += at(n, start, total)
        start += d + 0.04 + 0.05 * R.random()
    trill = chirp_note(4200, 3600, 0.16) * (0.5 + 0.5 * np.sin(2 * np.pi * 38 * t(0.16)))
    out += at(trill * 0.7, start + 0.02, total)
    return out


def bird_flutter():
    total = 0.5
    out = np.zeros(int(total * SR))
    for k in range(9):
        burst = bp(noise(0.035), 600, 3200) * np.exp(-t(0.035) * 70)
        out += at(burst * (1 - k / 11), k * 0.045, total)
    return out


def bee_buzz():
    d = 1.1
    tt = t(d)
    f = 210 + 12 * np.sin(2 * np.pi * 5.5 * tt) + 25 * np.sin(2 * np.pi * 0.9 * tt)
    x = gl_saw(f, d)
    x = bp(x, 180, 2400) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * tt) ** 2)
    return x * np.sin(np.pi * np.linspace(0, 1, len(x))) ** 0.8


def frog_croak():
    total = 0.7
    out = np.zeros(int(total * SR))
    for s in (0.0, 0.32):
        d = 0.22
        tt = t(d)
        carrier = gl_saw(np.full(len(tt), 140.0) + 30 * tt, d)
        pulses = (np.sin(2 * np.pi * 34 * tt) > 0.2).astype(float)
        c = bp(carrier * lp(pulses, 300), 300, 1400) * tone_env(d, 0.01, 0.06)
        out += at(c, s, total)
    return out


def frog_plop():
    d = 0.35
    blip = glide(900, 260, 0.09) * np.exp(-t(0.09) * 30)
    splash = bp(noise(d), 500, 4000) * np.exp(-t(d) * 14) * 0.5
    return mix(blip, splash)


def duck_quack():
    total = 0.65
    out = np.zeros(int(total * SR))
    for s, f in ((0.0, 260), (0.3, 240)):
        d = 0.2
        tt = t(d)
        x = gl_saw(f + 40 * np.exp(-tt * 20), d)
        x = mix(bp(x, 700, 1500) * 1.4, bp(x, 1800, 2600) * 0.6) * tone_env(d, 0.004, 0.08)
        out += at(x, s, total)
    return out


def chicken_cluck():
    total = 1.1
    out = np.zeros(int(total * SR))
    s = 0.0
    for k in range(4):
        d = 0.07
        x = mix(glide(650, 480, d), bp(noise(d), 800, 2500) * 0.4)
        x = bp(x, 400, 2500) * tone_env(d, 0.003, 0.03)
        out += at(x, s, total)
        s += 0.12 + 0.04 * R.random()
    d = 0.32
    tt = t(d)
    bawk = gl_saw(520 + 260 * np.sin(np.pi * tt / d), d)
    bawk = bp(bawk, 600, 2800) * tone_env(d, 0.01, 0.12)
    out += at(bawk * 0.8, s + 0.05, total)
    return out


def sheep_baa():
    d = 0.9
    tt = t(d)
    f = 290 + 30 * np.sin(np.pi * tt / d)
    x = gl_saw(f, d) * (0.6 + 0.4 * np.sin(2 * np.pi * 26 * tt))
    x = mix(bp(x, 500, 1100), bp(x, 1600, 2600) * 0.5) * tone_env(d, 0.04, 0.25)
    return x


def cow_moo():
    d = 1.6
    tt = t(d)
    f = 108 + 30 * np.sin(np.pi * np.clip(tt / 0.9, 0, 1)) - 12 * np.clip((tt - 0.9) / 0.7, 0, 1)
    x = gl_saw(f, d)
    cut = 350 + 700 * np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 0.7
    y = np.zeros_like(x)
    hop = 1024
    for i in range(0, len(x), hop):
        seg = x[max(0, i - 2048):i + hop]
        y[i:i + hop] = lp(seg, cut[i])[-min(hop, len(x) - i):]
    return y * tone_env(d, 0.12, 0.4)


def hoe_thunk():
    d = 0.3
    thud = glide(130, 60, d) * np.exp(-t(d) * 22)
    dirt = bp(noise(d), 300, 2500) * np.exp(-t(d) * 25) * 0.6
    return mix(thud, dirt)


def chime():
    d = 2.4
    tt = t(d)
    x = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * dec) * g
            for f, dec, g in [(1568, 2.2, 1.0), (2349, 2.8, 0.6), (3136, 3.4, 0.4), (4186, 4.5, 0.25), (784, 1.8, 0.3)])
    return x


# ------------------------------------------------------------------ ambience
def loopify(y, fade=2.0):
    """Crossfade the tail into the head so the file loops without a seam."""
    n = int(fade * SR)
    head = y[:n].copy()
    tail = y[-n:].copy()
    w = np.linspace(0, 1, n)[:, None] if y.ndim == 2 else np.linspace(0, 1, n)
    y = y[:-n].copy()
    y[:n] = head * w + tail * (1 - w)
    return y


def wind(d):
    x = lp(noise(d), 380)
    swell = 0.6 + 0.4 * np.sin(2 * np.pi * np.linspace(0, d / 9.0, int(d * SR)))
    return x * swell * 0.35


def scatter(total, sound_fn, n, gain, pan_spread=0.8):
    L = np.zeros(int(total * SR))
    Rr = np.zeros(int(total * SR))
    for k in range(n):
        s = sound_fn()
        p = (R.random() * 2 - 1) * pan_spread
        start = R.random() * (total - len(s) / SR - 0.1)
        g = gain * (0.35 + 0.65 * R.random())
        L += at(s * g * (1 - max(0, p)), start, total)
        Rr += at(s * g * (1 + min(0, p)), start, total)
    return np.stack([L, Rr], 1)


def meadow(total=34.0):
    base = wind(total)
    y = np.stack([base, base * 0.95], 1)
    y += scatter(total, bird_chirp, 16, 0.32)
    y += scatter(total, lambda: bee_buzz() * 0.5, 4, 0.18)
    crickets = bp(noise(total), 4200, 5200) * (0.5 + 0.5 * np.sin(2 * np.pi * 14 * t(total)) ** 8) * 0.05
    y += np.stack([crickets, crickets], 1)
    y = reverb(y, 1.2, 0.18)
    return loopify(norm(y, 0.5))


def brook(total=34.0):
    water = mix(bp(noise(total), 300, 1800) * 0.5, bp(noise(total), 2000, 6000) * 0.12)
    burble = 0.7 + 0.3 * lp(R.uniform(-1, 1, int(total * SR)), 6) * 20
    w = water * np.clip(burble, 0.3, 1.2)
    y = np.stack([w, np.roll(w, 900)], 1) * 0.6
    y += scatter(total, bird_chirp, 10, 0.22)
    y += scatter(total, frog_croak, 4, 0.12)
    y = reverb(y, 1.0, 0.15)
    return loopify(norm(y, 0.5))


def babble_voice(total):
    """One indistinct voice: formant-filtered buzz chopped into syllables."""
    tt = t(total)
    f0 = R.uniform(110, 240)
    pitch = f0 * (1 + 0.08 * np.sin(2 * np.pi * R.uniform(0.2, 0.6) * tt))
    src = gl_saw(pitch, total)
    syl_rate = R.uniform(3.5, 5.5)
    syl = np.clip(np.sin(2 * np.pi * syl_rate * tt + R.uniform(0, 6)), 0, 1) ** 1.5
    phrase = (lp(R.uniform(-1, 1, len(tt)), 0.4) * 400 > -0.1).astype(float)
    phrase = lp(phrase, 3)
    v = mix(bp(src, 400, 900), bp(src, 1100, 2200) * 0.6) * syl * phrase
    return v


def market(total=34.0):
    L = np.zeros(int(total * SR))
    Rr = np.zeros(int(total * SR))
    for k in range(14):
        v = babble_voice(total) * R.uniform(0.3, 1.0)
        p = R.uniform(-0.8, 0.8)
        L += v * (1 - max(0, p))
        Rr += v * (1 + min(0, p))
    y = np.stack([lp(L, 2600), lp(Rr, 2600)], 1) * 0.5
    y += scatter(total, bird_chirp, 6, 0.15)
    y += scatter(total, chicken_cluck, 3, 0.12)
    y += np.stack([wind(total), wind(total)], 1) * 0.5
    y = reverb(y, 1.4, 0.3)
    return loopify(norm(y, 0.45))


if __name__ == "__main__":
    os.makedirs(SFX, exist_ok=True)
    save_sfx("bird_chirp", bird_chirp(), (0.6, 0.12))
    save_sfx("bird_flutter", bird_flutter())
    save_sfx("bee_buzz", bee_buzz())
    save_sfx("frog_croak", frog_croak(), (0.5, 0.15))
    save_sfx("frog_plop", frog_plop())
    save_sfx("duck_quack", duck_quack(), (0.5, 0.12))
    save_sfx("chicken_cluck", chicken_cluck(), (0.4, 0.1))
    save_sfx("sheep_baa", sheep_baa(), (0.6, 0.15))
    save_sfx("cow_moo", cow_moo(), (0.8, 0.18))
    save_sfx("hoe_thunk", hoe_thunk())
    save_sfx("chime", chime(), (2.0, 0.35))
    write(os.path.join(MUSIC, "meadow_amb.ogg"), meadow())
    write(os.path.join(MUSIC, "brook_amb.ogg"), brook())
    write(os.path.join(MUSIC, "market_amb.ogg"), market())
    print("ok")
