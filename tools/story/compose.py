"""Original score for Knate & Elara — Episode I (procedurally rendered).
Leitmotif: the 'Heartwood' melody returns in Hearth (music box) and Grimoire (minor, choir)."""
import sys, os
sys.path.insert(0, '/home/claude/tools')
from synth import *
OUT = '/home/claude/knate/assets/audio/music/'
os.makedirs(OUT, exist_ok=True)

CH = {  # chord tones (midi, root position-ish, around octave 3-4)
    'D': ['D3', 'F#3', 'A3'], 'Bm': ['B2', 'D3', 'F#3'], 'G': ['G2', 'B2', 'D3'], 'A': ['A2', 'C#3', 'E3'],
    'F#m': ['F#2', 'A2', 'C#3'], 'Em': ['E2', 'G2', 'B2'], 'Dm': ['D3', 'F3', 'A3'], 'Bb': ['Bb2', 'D3', 'F3'],
    'C': ['C3', 'E3', 'G3'], 'Gm': ['G2', 'Bb2', 'D3'], 'F': ['F2', 'A2', 'C3'], 'Am': ['A2', 'C3', 'E3'],
    'Cm': ['C3', 'Eb3', 'G3'], 'Ab': ['Ab2', 'C3', 'Eb3'], 'Gmaj': ['G2', 'B2', 'D3'], 'B': ['B2', 'D#3', 'F#3'],
    'E': ['E2', 'G#2', 'B2'], 'Fm': ['F2', 'Ab2', 'C3'],
}
def tones(ch, up=0): return [n(x) + up for x in CH[ch]]

MEL_A = [('A4',2),('F#4',1),('D5',3),('F#4',2),('B4',1),('A4',3),('G4',1),('A4',1),('B4',1),('D5',2),('B4',1),('C#5',2),('B4',1),('A4',3),
         ('A4',2),('D5',1),('F#5',3),('E5',2),('C#5',1),('A4',3),('B4',1),('D5',1),('G5',1),('F#5',2),('E5',1),('E5',2),('C#5',1),('D5',3)]
MEL_B = [('G5',2),('E5',1),('B4',3),('C#5',2),('E5',1),('A4',3),('F#5',1),('E5',1),('D5',1),('B4',2),('D5',1),('E5',2),('D5',1),('C#5',3),
         ('B4',1),('C#5',1),('D5',1),('E5',2),('A4',1),('F#5',2),('A5',1),('F#5',3),('G5',2),('F#5',1),('E5',2),('C#5',1),('D5',3),(None,3)]
CH_A = ['D','D','Bm','Bm','G','G','A','A','D','D','F#m','F#m','G','G','A','D']
CH_B = ['Em','Em','A','A','D','Bm','G','A','Em','A','D','Bm','G','A','D','D']

def to_minor(m):  # D major melody -> D minor (F#->F, C#->C, B->Bb)
    return m.replace('F#', 'F').replace('C#', 'C').replace('B4', 'Bb4').replace('B5', 'Bb5')
MINOR_CH = {'D': 'Dm', 'Bm': 'Bb', 'G': 'Gm', 'A': 'A', 'F#m': 'F', 'Em': 'Gm'}


def heartwood():
    bpm = 88; beat = 60 / bpm; bars = 32; L = bars * 3 * beat
    tr = Track(L)
    chords = CH_A + CH_B
    for b, ch in enumerate(chords):
        t0 = b * 3 * beat
        ts = tones(ch, 12)
        arp = [ts[0], ts[1], ts[2], ts[0] + 12, ts[2], ts[1]]
        for i, m in enumerate(arp):
            tr.add(pluck_fast(midi(m), 1.6, 0.45, 0.997), t0 + i * beat / 2, 0.32, -0.3 + 0.1 * (i % 3))
        tr.add(pad(midi(ts[0]), 3 * beat + 0.4, 1100, 0.8, 0.8), t0, 0.10, -0.2)
        tr.add(pad(midi(ts[2]), 3 * beat + 0.4, 1100, 0.8, 0.8), t0, 0.08, 0.2)
        tr.add(bass(midi(ts[0] - 12), 3 * beat * 0.95), t0, 0.32)
        for k in (1, 2):
            tr.add(shaker(), t0 + k * beat, 0.25, 0.5)
    tt = 0.0
    for i, (note, beats) in enumerate(MEL_A + MEL_B):
        if note:
            if tt >= 0:  # melody starts after 2 bars intro? keep from top for loop
                tr.add(flute(midi(n(note)), beats * beat * 0.98), tt, 0.30, 0.1)
        tt += beats * beat
    return tr.render(0.26, 2.6)


def hearth():
    bpm = 70; beat = 60 / bpm; bars = 32; L = bars * 3 * beat
    tr = Track(L)
    for b, ch in enumerate(CH_A + CH_B):
        t0 = b * 3 * beat; ts = tones(ch, 12)
        tr.add(pad(midi(ts[0]), 3 * beat + 0.6, 900, 1.0, 1.0), t0, 0.12, -0.3)
        tr.add(pad(midi(ts[1]), 3 * beat + 0.6, 900, 1.0, 1.0), t0, 0.08, 0.3)
        tr.add(pluck_fast(midi(ts[0] - 12), 2.5, 0.3, 0.998), t0, 0.25)
        tr.add(pluck_fast(midi(ts[2]), 2.0, 0.3, 0.997), t0 + 1.5 * beat, 0.16, 0.4)
    tt = 0.0
    for note, beats in MEL_A + MEL_B:
        if note:
            tr.add(musicbox(midi(n(note) + 12), 1.8), tt, 0.26, 0.15)
        tt += beats * beat
    return tr.render(0.32, 3.0)


def grimoire():
    bpm = 62; beat = 60 / bpm; bars = 16; L = bars * 3 * beat
    tr = Track(L)
    chords = ['D', 'D', 'Bm', 'Bm', 'G', 'G', 'A', 'A', 'D', 'D', 'F#m', 'F#m', 'G', 'G', 'A', 'D']
    for b, ch in enumerate(chords):
        t0 = b * 3 * beat; mc = MINOR_CH.get(ch, ch); ts = tones(mc, 12)
        tr.add(choir(midi(ts[0]), 3 * beat + 0.8, 'o'), t0, 0.16, -0.3)
        tr.add(choir(midi(ts[2]), 3 * beat + 0.8, 'u'), t0, 0.12, 0.3)
        tr.add(sine(midi(ts[0] - 24), 3 * beat) * env(3 * beat, 0.4, 0.2, 0.9, 0.5), t0, 0.22)
        if b % 2 == 0:
            tr.add(taiko(1.2, 60), t0, 0.35)
    tt = 0.0
    for note, beats in MEL_A:
        if note:
            tr.add(bell(midi(n(to_minor(note))), 2.8, 3.01, 1.5), tt, 0.20, 0.2)
        tt += beats * beat
    return tr.render(0.4, 3.6)


def village():
    bpm = 108; beat = 60 / bpm; bars = 32; L = bars * 3 * beat
    tr = Track(L)
    G = {'D': 'Gmaj', 'Bm': 'Em', 'G': 'C', 'A': 'D', 'F#m': 'Bm', 'Em': 'Am'}
    CH['Bm'] = ['B2', 'D3', 'F#3']
    for b, ch0 in enumerate(CH_A + CH_B):
        ch = G.get(ch0, ch0)
        if ch not in CH: ch = 'Gmaj'
        t0 = b * 3 * beat; ts = tones(ch, 12)
        tr.add(bass(midi(ts[0] - 12), beat * 0.9), t0, 0.35)
        for k in (1, 2):
            for m in ts:
                tr.add(pluck_fast(midi(m), 0.6, 0.6, 0.995), t0 + k * beat, 0.11, -0.2 + 0.2 * (m % 3))
        tr.add(kick(0.3, 100, 50), t0, 0.35)
        tr.add(shaker(), t0 + 1.5 * beat, 0.2, 0.4)
        tr.add(hat(), t0 + 2 * beat, 0.25, -0.4)
    tt = 0.0
    for note, beats in MEL_A + MEL_B:
        if note:
            m = n(note) + 5  # D -> G major
            tr.add(bell(midi(m), min(1.6, beats * beat + 0.4), 2.0, 1.0), tt, 0.22, 0.2)
            tr.add(flute(midi(m - 12), beats * beat * 0.95), tt, 0.10, -0.1)
        tt += beats * beat
    return tr.render(0.2, 2.0)


def battle(boss=False):
    bpm = 150 if boss else 138; beat = 60 / bpm; bars = 32; L = bars * 4 * beat
    tr = Track(L)
    prog = (['Cm', 'Cm', 'Ab', 'Ab', 'Fm', 'Fm', 'G', 'G'] if boss else ['Dm', 'Dm', 'Bb', 'Bb', 'C', 'C', 'A', 'A']) * 4
    root_off = 0
    for b, ch in enumerate(prog):
        t0 = b * 4 * beat; ts = tones(ch, 12)
        r = ts[0]
        pattern = [r, r, r + 3 if 'm' in ch else r + 4, r, r, r + 7, r, r + 5]
        for i in range(16):
            m = pattern[i % 8] - 12
            tr.add(strings(midi(m), beat / 2 * 0.9, 0.005, 0.05, 2200), t0 + i * beat / 4 * 2 / 2, 0.15 if i % 2 else 0.2, -0.3)
        # brass stabs
        if b % 2 == 0:
            for m in ts:
                tr.add(brass(midi(m), beat * 0.9), t0, 0.14, 0.2)
                tr.add(brass(midi(m), beat * 0.6), t0 + 2.5 * beat, 0.11, 0.2)
        tr.add(choir(midi(ts[0]), 4 * beat + 0.3, 'a' if boss else 'o'), t0, 0.09, 0.0)
        tr.add(choir(midi(ts[2]), 4 * beat + 0.3, 'o'), t0, 0.07, 0.3)
        tr.add(bass(midi(r - 24), 4 * beat * 0.95), t0, 0.3)
        # drums
        tr.add(taiko(0.9, 80 if boss else 90), t0, 0.55)
        tr.add(taiko(0.9, 80 if boss else 90), t0 + 2 * beat, 0.45)
        if boss:
            tr.add(taiko(0.6, 120), t0 + 1.5 * beat, 0.3)
            tr.add(taiko(0.6, 120), t0 + 3.5 * beat, 0.3)
        tr.add(snare(), t0 + beat, 0.3, 0.1)
        tr.add(snare(), t0 + 3 * beat, 0.3, 0.1)
        for i in range(8):
            tr.add(hat(), t0 + i * beat / 2, 0.16 if i % 2 else 0.22, 0.35)
        if b % 4 == 3:
            for i in range(8):
                tr.add(snare(0.15), t0 + 3 * beat + i * beat / 8, 0.12 + i * 0.02, -0.1)
    # lead melody in second half
    lead = ['D5', 'F5', 'E5', 'D5', 'C5', 'A4', 'Bb4', 'C5', 'D5', 'D5', 'A5', 'G5', 'F5', 'E5', 'C#5', 'E5'] if not boss else \
           ['C5', 'Eb5', 'D5', 'C5', 'G4', 'Ab4', 'Bb4', 'C5', 'Eb5', 'F5', 'G5', 'F5', 'Eb5', 'D5', 'B4', 'D5']
    for i, note in enumerate(lead * 2):
        at = (16 * 4 + i * 2) * beat
        if at < L:
            tr.add(brass(midi(n(note)), beat * 1.8) if boss else strings(midi(n(note)), beat * 1.9, 0.05, 0.2, 3500), at, 0.2, 0.1)
    return tr.render(0.16, 1.8, master=0.92)


def journey():
    bpm = 100; beat = 60 / bpm; bars = 32; L = bars * 4 * beat
    tr = Track(L)
    prog = ['Em', 'Em', 'C', 'C', 'Gmaj', 'Gmaj', 'D', 'D', 'Em', 'Em', 'C', 'C', 'D', 'D', 'B', 'B'] * 2
    CH['D'] = ['D3', 'F#3', 'A3']
    for b, ch in enumerate(prog):
        t0 = b * 4 * beat; ts = tones(ch, 12)
        for i in range(8):
            m = [ts[0], ts[1], ts[2], ts[1]][i % 4]
            tr.add(pluck_fast(midi(m), 0.8, 0.55, 0.996), t0 + i * beat / 2, 0.18, -0.35)
        tr.add(strings(midi(ts[0]), 4 * beat, 0.5, 0.6, 1800), t0, 0.12, -0.2)
        tr.add(strings(midi(ts[2]), 4 * beat, 0.5, 0.6, 1800), t0, 0.10, 0.2)
        tr.add(bass(midi(ts[0] - 12), 2 * beat * 0.9), t0, 0.3)
        tr.add(bass(midi(ts[0] - 12), 2 * beat * 0.9), t0 + 2 * beat, 0.25)
        tr.add(taiko(0.8, 110), t0, 0.35)
        tr.add(taiko(0.5, 150), t0 + 1.5 * beat, 0.2)
        tr.add(taiko(0.8, 110), t0 + 2.5 * beat, 0.25)
        tr.add(shaker(), t0 + beat, 0.2); tr.add(shaker(), t0 + 3 * beat, 0.2)
    mel = [('E5', 2), ('G5', 1), ('F#5', 1), ('E5', 2), ('B4', 2), ('C5', 2), ('E5', 2), ('G5', 4), ('F#5', 2), ('D5', 2), ('A4', 4),
           ('E5', 2), ('G5', 1), ('A5', 1), ('B5', 3), ('A5', 1), ('G5', 2), ('E5', 2), ('C5', 4), ('D5', 2), ('F#5', 2), ('B4', 4)]
    tt = 16 * 4 * beat
    for note, bts in mel:
        tr.add(flute(midi(n(note)), bts * beat * 0.97), tt, 0.26, 0.15)
        tt += bts * beat
    return tr.render(0.24, 2.4)


def dungeon():
    L = 64.0; tr = Track(L)
    for i, ch in enumerate(['Dm', 'Bb', 'Gm', 'A'] * 2):
        t0 = i * 8.0; ts = tones(ch, 0)
        tr.add(pad(midi(ts[0]), 8.6, 500, 2.0, 2.0), t0, 0.22, -0.3)
        tr.add(pad(midi(ts[2]), 8.6, 500, 2.0, 2.0), t0, 0.16, 0.3)
        tr.add(choir(midi(ts[1] + 12), 8.4, 'u'), t0 + 0.5, 0.05, 0.0)
    tr.add(lp(noise(L), 300) * 0.6, 0, 0.35)
    for k in range(26):
        at = rng.uniform(0, L - 1); f = rng.uniform(900, 1700)
        tt_ = t(0.25); drip = np.sin(2 * np.pi * (f + 800 * np.exp(-tt_ * 30)) * tt_) * np.exp(-tt_ * 22)
        tr.add(drip, at, 0.12, rng.uniform(-0.8, 0.8))
    for at in (6.0, 22.0, 38.0, 54.0):
        tr.add(bell(midi(n('D5')), 4.0, 3.5, 1.2), at, 0.08, rng.uniform(-0.6, 0.6))
    return tr.render(0.5, 4.0, master=0.75)


if __name__ == '__main__':
    which = sys.argv[1:] or ['forest', 'hearth', 'grimoire', 'village', 'battle', 'boss', 'journey', 'dungeon']
    fns = {'forest': heartwood, 'hearth': hearth, 'grimoire': grimoire, 'village': village, 'battle': lambda: battle(False),
           'boss': lambda: battle(True), 'journey': journey, 'dungeon': dungeon}
    for w in which:
        y = fns[w]()
        write(OUT + w + '.ogg', y)
        print('wrote', w, round(len(y) / SR, 1), 's')


def title():
    """Main theme: the Heartwood melody, orchestral — strings, choir, harp, taiko swells."""
    bpm = 76; beat = 60 / bpm; bars = 32; L = bars * 3 * beat
    tr = Track(L)
    chords = CH_A + CH_B
    for b, ch in enumerate(chords):
        t0 = b * 3 * beat; ts = tones(ch, 12)
        tr.add(strings(midi(ts[0]), 3 * beat + 0.3, 0.6, 0.6, 1800), t0, 0.13, -0.35)
        tr.add(strings(midi(ts[1]), 3 * beat + 0.3, 0.6, 0.6, 1800), t0, 0.10, 0.0)
        tr.add(strings(midi(ts[2]), 3 * beat + 0.3, 0.6, 0.6, 1800), t0, 0.10, 0.35)
        tr.add(choir(midi(ts[0]), 3 * beat + 0.5, 'o'), t0, 0.07, -0.2)
        tr.add(bass(midi(ts[0] - 12), 3 * beat * 0.95, 0.2, 0.4), t0, 0.28)
        arp = [ts[0] + 12, ts[1] + 12, ts[2] + 12, ts[1] + 12, ts[2] + 12, ts[0] + 24]
        for i, m in enumerate(arp):
            tr.add(pluck_fast(midi(m), 1.4, 0.4, 0.997), t0 + i * beat / 2, 0.14, 0.4)
        if b % 4 == 0:
            tr.add(taiko(1.4, 70), t0, 0.4)
        if b >= 16 and b % 2 == 0:
            tr.add(taiko(0.9, 95), t0 + 2 * beat, 0.25)
    tt = 0.0
    for i, (note, beats) in enumerate(MEL_A + MEL_B):
        if note:
            m = n(note)
            if tt < 16 * 3 * beat:
                tr.add(flute(midi(m), beats * beat * 0.98), tt, 0.28, 0.1)
            else:
                tr.add(strings(midi(m), beats * beat * 0.98, 0.08, 0.25, 4200), tt, 0.24, 0.1)
                tr.add(strings(midi(m - 12), beats * beat * 0.98, 0.08, 0.25, 3000), tt, 0.14, -0.1)
        tt += beats * beat
    return tr.render(0.3, 3.2)


if __name__ == '__main__' and 'title' in sys.argv:
    write(OUT + 'title.ogg', title()); print('wrote title')
