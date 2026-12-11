"""Tiny numpy synth + sequencer used to compose the demo's original score and SFX."""
import numpy as np
from scipy import signal
SR = 44100
rng = np.random.default_rng(7)

def t(d): return np.arange(int(d * SR)) / SR
def midi(n): return 440.0 * 2 ** ((n - 69) / 12)
NOTE = {'C':0,'C#':1,'Db':1,'D':2,'D#':3,'Eb':3,'E':4,'F':5,'F#':6,'Gb':6,'G':7,'G#':8,'Ab':8,'A':9,'A#':10,'Bb':10,'B':11}
def n(s):
    """'D4' -> midi"""
    name = s[:-1]; octv = int(s[-1]); return 12 * (octv + 1) + NOTE[name]

def env(length, a=0.01, d=0.1, s=0.7, r=0.2):
    N = int(length * SR); e = np.ones(N) * s
    A = min(N, int(a * SR)); D = min(N - A, int(d * SR)); R = min(N, int(r * SR))
    if A: e[:A] = np.linspace(0, 1, A)
    if D: e[A:A + D] = np.linspace(1, s, D)
    if R: e[-R:] *= np.linspace(1, 0, R)
    return e

def lp(x, cutoff, order=2):
    b, a = signal.butter(order, min(0.99, cutoff / (SR / 2)), 'low'); return signal.lfilter(b, a, x)
def hp(x, cutoff, order=2):
    b, a = signal.butter(order, min(0.99, cutoff / (SR / 2)), 'high'); return signal.lfilter(b, a, x)
def bp(x, lo, hi, order=2):
    b, a = signal.butter(order, [lo / (SR / 2), min(0.99, hi / (SR / 2))], 'band'); return signal.lfilter(b, a, x)

def saw(f, d, detune=0.0):
    tt = t(d); ph = (f * (1 + detune)) * tt
    return 2 * (ph - np.floor(ph + 0.5))
def sine(f, d, phase=0.0): return np.sin(2 * np.pi * f * t(d) + phase)
def tri(f, d): return 2 * np.abs(saw(f, d)) - 1
def noise(d): return rng.uniform(-1, 1, int(d * SR))

# ------------------------------------------------------------- instruments
def pluck(f, d, bright=0.5, decay=0.996):
    """Karplus-Strong plucked string (harp / lute)."""
    N = int(d * SR); p = max(2, int(SR / f))
    buf = rng.uniform(-1, 1, p) * 0.8
    buf = lp(buf, 2000 + 6000 * bright, 1)
    out = np.zeros(N); idx = 0
    b = buf.copy()
    for i in range(N):
        out[i] = b[idx]
        nxt = (idx + 1) % p
        b[idx] = decay * 0.5 * (b[idx] + b[nxt])
        idx = nxt
    return out * env(d, 0.002, 0.05, 1.0, 0.08)

def pluck_fast(f, d, bright=0.5, decay=0.996):
    """Vectorised-ish KS using recursive filter (faster for long renders)."""
    N = int(d * SR); p = max(2, int(round(SR / f)))
    x = np.zeros(N); burst = rng.uniform(-1, 1, p) * 0.8
    burst = lp(burst, 1500 + 7000 * bright, 1)
    x[:p] = burst
    # y[n] = x[n] + decay*0.5*(y[n-p] + y[n-p-1])
    a = np.zeros(p + 2); a[0] = 1; a[p] = -decay * 0.5; a[p + 1] = -decay * 0.5
    y = signal.lfilter([1.0], a, x)
    return y * env(d, 0.001, 0.05, 1.0, 0.06)

def pad(f, d, bright=1500, a=0.6, r=0.8, voices=5):
    s = sum(saw(f, d, (i - voices // 2) * 0.004) for i in range(voices)) / voices
    s = lp(s, bright, 2)
    return s * env(d, a, 0.3, 0.85, r)

def strings(f, d, a=0.15, r=0.3, bright=2800):
    tt = t(d); vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * tt) * np.clip(tt / 0.4, 0, 1)
    ph = np.cumsum(f * vib) / SR
    s = 2 * (ph - np.floor(ph + 0.5))
    s2 = 2 * ((ph * 1.003) - np.floor(ph * 1.003 + 0.5))
    return lp((s + s2) * 0.5, bright, 2) * env(d, a, 0.2, 0.8, r)

def flute(f, d, a=0.06, r=0.15):
    tt = t(d); vib = 1 + 0.006 * np.sin(2 * np.pi * 5.0 * tt) * np.clip((tt - 0.15) / 0.3, 0, 1)
    ph = np.cumsum(f * vib) / SR
    s = np.sin(2 * np.pi * ph) + 0.25 * np.sin(4 * np.pi * ph) + 0.08 * np.sin(6 * np.pi * ph)
    breath = bp(noise(d), f * 0.8, min(f * 4, 18000)) * 0.08
    return (s * 0.8 + breath) * env(d, a, 0.1, 0.85, r)

def bell(f, d, ratio=3.5, index=2.5):
    tt = t(d); e = np.exp(-tt * 3.0)
    mod = np.sin(2 * np.pi * f * ratio * tt) * index * e
    return np.sin(2 * np.pi * f * tt + mod) * e * env(d, 0.002, 0.01, 1.0, 0.05)

def musicbox(f, d):
    tt = t(d); e = np.exp(-tt * 4.5)
    return (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(2 * np.pi * f * 4.01 * tt) * np.exp(-tt * 9)) * e

def bass(f, d, a=0.01, r=0.1):
    return (0.75 * sine(f, d) + 0.25 * tri(f, d)) * env(d, a, 0.1, 0.8, r)

def brass(f, d):
    tt = t(d); cutoff = 600 + 2600 * np.clip(tt / 0.08, 0, 1) * np.exp(-tt * 2)
    s = (saw(f, d) + saw(f, d, 0.003)) * 0.5
    # time-varying LP approximated by blending
    return (lp(s, 900) * 0.6 + lp(s, 3000) * 0.4 * np.exp(-tt * 3)) * env(d, 0.03, 0.15, 0.7, 0.15)

def choir(f, d, vowel='a'):
    forms = {'a': [(800, 1.0), (1150, 0.5), (2900, 0.25)], 'o': [(450, 1.0), (800, 0.4), (2830, 0.15)], 'u': [(325, 1.0), (700, 0.3), (2530, 0.1)]}[vowel]
    src = sum(saw(f, d, dt) for dt in (-0.006, -0.002, 0.002, 0.006)) / 4
    out = sum(bp(src, fr * 0.85, fr * 1.15) * g for fr, g in forms)
    return out * env(d, 0.5, 0.3, 0.9, 0.8) * 2.2

# ------------------------------------------------------------------ drums
def kick(d=0.4, f0=120, f1=42):
    tt = t(d); f = f1 + (f0 - f1) * np.exp(-tt * 28)
    ph = np.cumsum(f) / SR
    return np.sin(2 * np.pi * ph) * np.exp(-tt * 7) + lp(noise(d), 1200) * np.exp(-tt * 60) * 0.3

def taiko(d=0.9, f0=95):
    tt = t(d); f = f0 * (1 + 0.6 * np.exp(-tt * 18))
    ph = np.cumsum(f) / SR
    body = np.sin(2 * np.pi * ph) * np.exp(-tt * 4.5)
    skin = lp(noise(d), 700) * np.exp(-tt * 14) * 0.6
    return body + skin

def snare(d=0.25):
    tt = t(d)
    return hp(noise(d), 1500) * np.exp(-tt * 18) * 0.7 + np.sin(2 * np.pi * 190 * tt) * np.exp(-tt * 25) * 0.5

def hat(d=0.08, open_=False):
    tt = t(d); return hp(noise(d), 7000) * np.exp(-tt * (12 if open_ else 55)) * 0.5

def shaker(d=0.12):
    tt = t(d); e = np.sin(np.pi * np.clip(tt / d, 0, 1)) ** 2
    return bp(noise(d), 4000, 12000) * e * 0.35

# ------------------------------------------------------------------ fx
def reverb(x, seconds=2.2, wet=0.25, damp=5000, pre=0.02):
    """Stereo convolution reverb with a synthetic decaying-noise impulse."""
    N = int(seconds * SR); tt = np.arange(N) / SR
    outs = []
    for ch in range(2):
        ir = rng.normal(0, 1, N) * np.exp(-tt * (6.9 / seconds))
        ir = lp(ir, damp, 1)
        ir[:int(pre * SR)] = 0
        ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
        src = x[:, ch] if x.ndim == 2 else x
        outs.append(signal.fftconvolve(src, ir)[:len(src)])
    w = np.stack(outs, 1)
    dry = x if x.ndim == 2 else np.stack([x, x], 1)
    return dry * (1 - wet) + w * wet

def pan(x, p):
    """p in [-1,1] -> stereo"""
    l = np.cos((p + 1) * np.pi / 4); r = np.sin((p + 1) * np.pi / 4)
    return np.stack([x * l, x * r], 1)

class Track:
    def __init__(self, seconds):
        self.buf = np.zeros((int(seconds * SR) + SR * 4, 2))
        self.len = int(seconds * SR)
    def add(self, x, at, gain=1.0, p=0.0):
        i = int(at * SR)
        if x.ndim == 1: x = pan(x, p)
        e = min(len(self.buf), i + len(x))
        self.buf[i:e] += x[:e - i] * gain
    def render(self, rev=0.22, rev_len=2.4, loop=True, master=0.9):
        y = reverb(self.buf, rev_len, rev)
        if loop:
            # fold the tail back onto the start for seamless looping
            tail = y[self.len:]
            y = y[:self.len].copy()
            k = min(len(tail), self.len)
            y[:k] += tail[:k]
        y = y / (np.max(np.abs(y)) + 1e-9) * master
        return np.tanh(y * 1.2) / np.tanh(1.2)

def write(path, y, ogg=True):
    import subprocess, os, tempfile
    y = np.clip(y, -1, 1)
    pcm = (y * 32767).astype(np.int16)
    if pcm.ndim == 1: pcm = np.stack([pcm, pcm], 1)
    import wave
    tmp = path + '.tmp.wav'
    with wave.open(tmp, 'wb') as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    if ogg:
        subprocess.run(['ffmpeg', '-loglevel', 'error', '-y', '-i', tmp, '-c:a', 'libvorbis', '-q:a', '5', path], check=True)
        os.remove(tmp)
    else:
        os.replace(tmp, path)
