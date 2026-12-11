"""Synthesised sound effects for Knate & Elara."""
import sys, os, shutil
sys.path.insert(0, '/home/claude/tools')
from synth import *
OUT = '/home/claude/knate/assets/audio/sfx/'
os.makedirs(OUT, exist_ok=True)

def norm(x, g=0.9):
    return x / (np.max(np.abs(x)) + 1e-9) * g

def sweep_noise(d, f0, f1, q=1.6, shape=None):
    """Band-passed noise whose centre frequency sweeps f0->f1 (whooshes)."""
    N = int(d * SR); x = noise(d); out = np.zeros(N); hop = 512
    for i in range(0, N, hop):
        k = i / N; fc = f0 + (f1 - f0) * k
        seg = x[max(0, i - 2048):i + hop]
        y = bp(seg, max(40, fc / q), min(20000, fc * q))
        out[i:i + hop] = y[-min(hop, N - i):]
    e = shape if shape is not None else np.sin(np.pi * np.linspace(0, 1, N)) ** 1.5
    return out * e

def tone(f, d, decay=8, kind='sine'):
    tt = t(d)
    w = np.sin(2 * np.pi * f * tt) if kind == 'sine' else tri(f, d)
    return w * np.exp(-tt * decay)

def chirp(f0, f1, d, decay=6):
    tt = t(d); f = f0 + (f1 - f0) * (tt / d); ph = np.cumsum(f) / SR
    return np.sin(2 * np.pi * ph) * np.exp(-tt * decay)

def cat(*xs): return np.concatenate(xs)
def mix(*xs):
    L = max(len(x) for x in xs); out = np.zeros(L)
    for x in xs: out[:len(x)] += x
    return out
def pad_to(x, d): return np.concatenate([x, np.zeros(max(0, int(d * SR) - len(x)))])
def rv(x, s=1.2, w=0.3): return reverb(np.stack([x, x], 1), s, w)
def save(name, x, stereo_rev=None):
    y = x if x.ndim == 2 else np.stack([x, x], 1)
    if stereo_rev: y = reverb(y, *stereo_rev)
    write(OUT + name + '.wav', norm(y), ogg=False)

S = {}
S['swing'] = sweep_noise(0.2, 4500, 900, 1.8)
S['enemy_swing'] = sweep_noise(0.26, 2600, 500, 1.8)
S['dash'] = sweep_noise(0.28, 900, 3800, 1.5)
S['whoosh'] = sweep_noise(0.5, 400, 2400, 1.4)
S['feathers'] = cat(*[sweep_noise(0.09, 5000, 2000, 2.0) for _ in range(4)])
S['wing_flap'] = cat(*[pad_to(sweep_noise(0.22, 300, 120, 1.6), 0.3) for _ in range(3)])
S['hit'] = mix(lp(noise(0.12), 3000) * np.exp(-t(0.12) * 40), tone(140, 0.15, 25) * 0.9)
S['hit_heavy'] = mix(lp(noise(0.3), 2500) * np.exp(-t(0.3) * 18), chirp(160, 50, 0.4, 9) * 1.2, hp(noise(0.08), 3000) * np.exp(-t(0.08) * 50) * 0.5)
S['hit_flesh'] = mix(lp(noise(0.12), 1600) * np.exp(-t(0.12) * 35), tone(110, 0.14, 26))
S['hit_armor'] = mix(lp(noise(0.1), 4000) * np.exp(-t(0.1) * 45) * 0.7, *(tone(f, 0.45, 9) * g for f, g in [(1730, 0.4), (2470, 0.3), (3890, 0.2), (620, 0.3)]))
S['hit_player'] = mix(lp(noise(0.16), 1200) * np.exp(-t(0.16) * 28), chirp(220, 90, 0.2, 14))
S['player_hurt'] = chirp(420, 180, 0.22, 10) * 0.6
S['enemy_die'] = mix(sweep_noise(0.5, 1800, 200, 1.6), chirp(500, 90, 0.5, 6) * 0.5)
S['player_die'] = cat(*[tone(f, 0.28, 7, 'tri') for f in (392, 330, 262, 196)])
S['step'] = lp(noise(0.07), 900) * np.exp(-t(0.07) * 60)
S['ui_move'] = tone(1500, 0.04, 90)
S['ui_tick'] = tone(2200, 0.025, 140)
S['ui_confirm'] = cat(tone(1319, 0.07, 30), tone(1976, 0.18, 18))
S['ui_deny'] = cat(tone(220, 0.09, 20, 'tri'), tone(165, 0.16, 15, 'tri'))
S['ui_open'] = mix(chirp(600, 1400, 0.25, 8), tone(1760, 0.3, 10) * 0.3)
S['quest_new'] = cat(*[bell(midi(m), 0.16, 3.0, 0.8) for m in (74, 79, 83)], bell(midi(86), 0.6, 3.0, 0.8))
S['quest_done'] = cat(*[bell(midi(m), 0.12, 2.0, 0.9) for m in (72, 76, 79)], mix(bell(midi(84), 1.0, 2.0, 0.9), bell(midi(88), 1.0, 2.0, 0.6) * 0.5))
S['chapter'] = mix(bell(midi(38), 3.0, 1.41, 3.0) * 1.2, choir(midi(50), 3.0, 'o') * 0.4, bell(midi(74), 2.5, 3.5, 1.0) * 0.2)
S['blip'] = tone(520, 0.04, 70, 'tri') * 0.6
S['emote'] = chirp(500, 1300, 0.12, 14)
S['pickup'] = cat(bell(midi(88), 0.07, 2.0, 0.6), bell(midi(95), 0.3, 2.0, 0.6))
S['heal'] = cat(*[bell(midi(m), 0.1, 2.0, 0.5) for m in (72, 76, 79, 84)])
S['rustle'] = cat(*[bp(noise(0.08), 2500, 9000) * np.exp(-t(0.08) * 25) for _ in range(5)])
S['cast'] = cat(sweep_noise(0.3, 1200, 3500, 1.6), pad_to(chirp(900, 300, 0.15, 20), 0.2))
S['bite'] = mix(chirp(300, 900, 0.1, 25), cat(np.zeros(int(0.12 * SR)), chirp(300, 900, 0.1, 25)))
S['reel'] = cat(*[pad_to(hp(noise(0.012), 2000) * np.exp(-t(0.012) * 200), 0.045) for _ in range(12)])
S['splash'] = mix(lp(noise(0.7), 2500) * np.exp(-t(0.7) * 6), chirp(600, 150, 0.2, 18) * 0.4)
S['thud'] = mix(chirp(110, 40, 0.35, 10), lp(noise(0.2), 600) * np.exp(-t(0.2) * 20) * 0.6)
S['stone_drag'] = lp(noise(0.42), 500) * np.sin(np.pi * np.linspace(0, 1, int(0.42 * SR))) * (1 + 0.5 * np.sin(2 * np.pi * 23 * t(0.42)))
S['plate_on'] = mix(tone(180, 0.2, 20), bell(midi(67), 0.8, 2.0, 1.0) * 0.6)
S['plate_off'] = tone(140, 0.15, 25)
S['metal_break'] = mix(*(tone(f, 0.8, 5) * g for f, g in [(840, 0.5), (1310, 0.4), (2210, 0.35), (3570, 0.3)]), hp(noise(0.5), 3000) * np.exp(-t(0.5) * 8) * 0.8, chirp(150, 60, 0.3, 10))
S['gate_open'] = mix(lp(noise(1.4), 250) * np.sin(np.pi * np.linspace(0, 1, int(1.4 * SR))), *[pad_to(cat(np.zeros(int(k * 0.11 * SR)), tone(2400 + 300 * (k % 3), 0.05, 60) * 0.3), 1.4) for k in range(10)])
S['snake_hiss'] = bp(noise(0.55), 3500, 9000) * np.sin(np.pi * np.linspace(0, 1, int(0.55 * SR))) ** 0.6
def growl(d, f=75):
    tt = t(d); fm = f * (1 + 0.12 * np.sin(2 * np.pi * 7 * tt) + 0.05 * rng.normal(0, 1, len(tt)).cumsum() / 300)
    ph = np.cumsum(fm) / SR; s = 2 * (ph - np.floor(ph + 0.5))
    s = mix(bp(s, 200, 900) * 1.2, bp(s, 900, 2400) * 0.6, lp(noise(d), 800) * 0.5)
    return s * env(d, 0.08, 0.2, 0.8, 0.4)
S['boss_roar_short'] = growl(0.9, 85)
S['boss_roar'] = growl(2.0, 70)
S['slam'] = mix(chirp(90, 30, 0.9, 4) * 1.4, lp(noise(0.8), 1200) * np.exp(-t(0.8) * 6), hp(noise(0.3), 2500) * np.exp(-t(0.3) * 12) * 0.4)
S['boom'] = mix(chirp(70, 25, 2.0, 2.2) * 1.4, lp(noise(2.0), 900) * np.exp(-t(2.0) * 2.5))
S['boss_die'] = cat(S['boss_roar'][:int(1.2 * SR)], mix(S['boom'], choir(midi(45), 2.0, 'o') * 0.4))
S['magic_charge'] = mix(chirp(200, 800, 1.5, 0.3) * 0.5, sweep_noise(1.5, 400, 4000, 1.3, np.linspace(0, 1, int(1.5 * SR)) ** 2))
rev_sw = sweep_noise(1.2, 300, 5000, 1.3, np.linspace(0, 1, int(1.2 * SR)) ** 3)
S['summon'] = cat(rev_sw, mix(chirp(120, 40, 0.9, 5), choir(midi(50), 1.2, 'a') * 0.35, choir(midi(57), 1.2, 'o') * 0.25))
S['unsummon'] = cat(*[bell(midi(m), 0.1, 3.0, 1.0) * 0.6 for m in (84, 79, 74)], sweep_noise(0.4, 3000, 300, 1.5))
S['portal'] = mix(sweep_noise(2.2, 200, 6000, 1.2, np.linspace(0, 1, int(2.2 * SR)) ** 2), chirp(60, 400, 2.2, 0.2) * 0.5, choir(midi(50), 2.2, 'o') * 0.3)
S['book'] = mix(cat(*[pad_to(bp(noise(0.05), 2000, 7000) * np.exp(-t(0.05) * 50), 0.07) for _ in range(5)]), pad_to(sine(110, 1.2) * env(1.2, 0.3, 0.2, 0.6, 0.5) * 0.4, 1.2))
S['gasp'] = bp(noise(0.35), 600, 3000) * np.sin(np.pi * np.linspace(0, 1, int(0.35 * SR))) ** 2 * np.linspace(0.6, 1, int(0.35 * SR))
crk = np.zeros(int(2.6 * SR))
for _ in range(240):
    i = rng.integers(0, len(crk) - 400); crk[i:i + 300] += hp(noise(300 / SR), 2500)[:300] * np.exp(-np.arange(300) / 40) * rng.uniform(0.2, 1)
S['sizzle'] = crk + hp(noise(2.6), 4000) * 0.15
S['heartbeat'] = cat(chirp(80, 40, 0.18, 14), np.zeros(int(0.12 * SR)), chirp(70, 35, 0.25, 12), np.zeros(int(0.4 * SR)))
def clack(f): return mix(bp(noise(0.04), f * 0.8, f * 1.3) * np.exp(-t(0.04) * 90), tone(f, 0.05, 80) * 0.4)
S['laugh'] = cat(*[pad_to(clack(f), 0.11) for f in (1400, 1600, 1350, 1700, 1300, 1550, 1250)])
S['ambush'] = mix(*(brass(midi(m), 0.6) for m in (50, 53, 57)), taiko(0.9, 85) * 1.2)
for k, x in S.items():
    rev = (1.0, 0.18) if k in ('chapter', 'summon', 'portal', 'boss_roar', 'boss_die', 'boom', 'quest_done', 'quest_new', 'heal', 'metal_break', 'slam', 'magic_charge', 'unsummon', 'book', 'bite') else None
    save(k, x, rev)
# Kenney footsteps (CC0) from the original project
for src, dst in [('/home/claude/src2/Actors/Player/Elara/footstep_wood_000.ogg', 'step.ogg')]:
    if os.path.exists(src):
        shutil.copy(src, OUT + dst)
        if os.path.exists(OUT + 'step.wav'): os.remove(OUT + 'step.wav')
print(len(S), 'sfx')
