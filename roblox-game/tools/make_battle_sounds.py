"""Fighting sounds: every effect sits in one file (sounds/battle.wav), so the game loads one asset
and plays pieces of it; the pieces are listed in src/shared/SoundMap.luau. Also the battle music."""
import re, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve

RATE = 44100
rng = np.random.default_rng(7)
T = lambda s: np.arange(int(RATE * s)) / RATE

def filt(x, kind, freq):
    return sosfilt(butter(2, freq, kind, fs=RATE, output="sos"), x)
def noise(s): return rng.normal(size=int(RATE * s)) * 0.4
def low(x, f): return filt(x, "low", f)
def high(x, f): return filt(x, "high", f)
def band(x, a, b): return filt(x, "bandpass", (a, b))
def env(s, attack=0.002, decay=8.0):
    t = T(s)
    return np.minimum(1, t / attack) * np.exp(-t * decay) * np.clip((s - t) / 0.02, 0, 1)
def arch(s, peak=0.4, power=2):
    x = T(s) / s
    return np.where(x < peak, x / peak, (1 - x) / (1 - peak)) ** power
def sweep(a, b, s, harmonics=1, soft=1.4):
    phase = 2 * np.pi * np.cumsum(np.geomspace(a, b, int(RATE * s))) / RATE
    return sum(np.sin(phase * h) / h ** soft for h in range(1, harmonics + 1))
def moving(x, a, b, width=0.6):
    """noise whose pitch slides from a to b, cut into short pieces with overlap"""
    n, hop = 2048, 512
    out, window = np.zeros(len(x) + n), np.hanning(n)
    f = np.fft.rfftfreq(n, 1 / RATE) + 1
    for i in range(0, len(x), hop):
        c = a * (b / a) ** (i / len(x))
        piece = np.pad(x[i:i + n], (0, max(0, n - len(x[i:i + n]))))
        out[i:i + n] += np.fft.irfft(np.fft.rfft(piece * window) * np.exp(-(np.log(f / c) / width) ** 2)) * window
    return out[:len(x)]
def mix(s, *layers):
    out = np.zeros(int(RATE * s))
    for at, x in layers:
        i = int(RATE * at)
        x = x[: len(out) - i]
        out[i:i + len(x)] += x
    return out
def room(x, s=0.5, amount=0.25, bright=4500):
    tail = low(noise(s), bright) * np.exp(-T(s) * 7 / s)
    wet = fftconvolve(x, tail)
    wet *= amount * np.max(np.abs(x)) / (np.max(np.abs(wet)) + 1e-9)
    wet[: len(x)] += x
    return wet
def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def bell(f, s, decay=6):
    t = T(s)
    return (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 14) + 0.25 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 30)) * env(s, decay=decay)

def punch(weight, crunch):
    body = sweep(190 / weight, 48 / weight, 0.3, 2) * env(0.3, 0.001, 13)
    snap = band(noise(0.09), 900, 5200) * env(0.09, 0.0005, 48)
    grit = low(noise(0.2), 1500) * env(0.2, 0.001, 24)
    return drive(mix(0.32, (0, body * 1.1), (0, snap * crunch), (0, grit * 0.8)), 1.8)
def swish(a, b, s, k=0.5): return moving(noise(s), a, b) * arch(s, 0.45) * k * 3
def zap(s=0.4):
    t = T(s)
    crackle = high(noise(s), 1800) * (rng.random(len(t)) > 0.965).astype(float)
    crackle = np.convolve(crackle, np.exp(-np.arange(300) / 60), "same")
    buzz = drive(sweep(2400, 180, s, 6, 0.8), 2) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 63 * t)))
    return (crackle * 1.6 + buzz * 0.35) * env(s, 0.001, 9)
def boom(s=1.0): return drive(sweep(110, 30, s, 2) * env(s, 0.002, 4.5) + low(noise(s), 500) * env(s, 0.003, 6) * 1.6, 2)
def growl(a, b, s, rough=31):
    t = T(s)
    x = drive(sweep(a, b, s, 14, 0.9), 3) * (0.62 + 0.38 * np.sin(2 * np.pi * rough * t + 2 * np.sin(2 * np.pi * 5 * t)))
    return (band(x, 90, 1500) + band(noise(s), 200, 1400) * 0.35) * arch(s, 0.25, 1)

S = {}
S["hit1"], S["hit2"], S["hit3"] = punch(1.0, 1.2), punch(1.15, 0.9), punch(0.88, 1.4)
S["heavy"] = room(mix(0.7, (0, punch(1.7, 1.5) * 1.3), (0, boom(0.6) * 0.7)), 0.4, 0.3)
S["crit"] = room(mix(0.6, (0, punch(1.1, 1.8)), (0.0, bell(1568, 0.5, 9) * 0.5), (0.03, bell(2349, 0.45, 10) * 0.4)), 0.4, 0.25)
S["strong"] = room(mix(0.5, (0, sweep(300, 900, 0.16, 5) * env(0.16, 0.01, 8) * 0.6), (0.08, bell(1175, 0.4, 9) * 0.6)), 0.3, 0.2)
S["dodge"] = swish(500, 2600, 0.32) + np.pad(swish(2200, 700, 0.2, 0.3), (int(RATE * 0.12), 0))[: int(RATE * 0.32)]
S["perfect"] = room(mix(1.0, (0, swish(800, 5000, 0.3, 0.4)), *[(0.05 + i * 0.045, bell(f, 0.8, 6) * 0.5) for i, f in enumerate((1319, 1760, 2637))]), 0.7, 0.35, 8000)
S["warn"] = mix(0.45, *[(i * 0.14, (sweep(330, 300, 0.12, 6) * env(0.12, 0.004, 12)) * 0.8) for i in range(3)])
S["slam"] = room(mix(1.2, (0, boom(1.1) * 1.2), (0.02, low(noise(0.9), 2200) * env(0.9, 0.002, 7) * 0.9), *[(0.1 + rng.random() * 0.5, band(noise(0.05), 600, 3000) * env(0.05, 0.001, 60) * 0.7) for _ in range(14)]), 0.8, 0.35, 2500)
S["wave"] = low(noise(1.1), 900) * arch(1.1, 0.3) * 2.4 + sweep(70, 38, 1.1, 3) * arch(1.1, 0.3) * 0.8
S["shatter"] = room(mix(1.3, (0, boom(0.7) * 0.8), *[(rng.random() * 0.35, bell(rng.uniform(1800, 5200), 0.5, 13) * rng.uniform(0.12, 0.35)) for _ in range(26)], (0, high(noise(0.5), 2500) * env(0.5, 0.001, 11) * 0.8)), 0.8, 0.35, 8000)
S["hurt"] = mix(0.35, (0, punch(1.3, 0.5) * 0.9), (0, sweep(240, 110, 0.25, 6) * env(0.25, 0.004, 10) * 0.5))
S["fall"] = room(mix(0.9, (0, growl(210, 70, 0.55) * 1.1), (0.28, moving(noise(0.6), 2500, 300) * env(0.6, 0.05, 5) * 2.2)), 0.5, 0.3)
S["fallboss"] = room(mix(2.4, (0, growl(150, 38, 1.7, 23) * 1.4), (0.9, boom(1.2)), (0.9, moving(noise(1.4), 3000, 200) * env(1.4, 0.1, 3) * 1.6)), 1.2, 0.45, 2500)
S["rage"] = room(growl(95, 180, 1.3, 27) * 1.3 + low(noise(1.3), 300) * arch(1.3, 0.3) * 1.2, 1.0, 0.45, 2500)
S["snarl1"], S["snarl2"] = growl(230, 150, 0.35, 38), growl(170, 230, 0.4, 33)
S["gear"] = room(mix(0.9, (0, band(noise(0.12), 2500, 7000) * env(0.12, 0.001, 30)), (0.0, bell(830, 0.6, 8) * 0.6), (0.09, bell(1245, 0.7, 7) * 0.6), (0.18, bell(1865, 0.7, 6) * 0.5)), 0.6, 0.3, 7000)
S["forge"] = room(mix(0.6, (0, bell(620, 0.5, 12)), (0, bell(1493, 0.5, 16) * 0.7), (0, high(noise(0.05), 3000) * env(0.05, 0.0005, 70))), 0.4, 0.25, 6000)
S["ready"] = mix(0.35, (0, bell(988, 0.25, 14) * 0.5), (0.07, bell(1480, 0.27, 12) * 0.5))
# one signature sound for each element's special
S["Storm"] = room(mix(1.5, (0, zap(0.4) * 0.7), (0.4, zap(0.5) * 1.3), (0.4, boom(1.0)), (0.45, low(noise(1.0), 700) * arch(1.0, 0.15) * 1.6)), 1.0, 0.4, 3500)
S["Fire"] = room(mix(1.5, (0, moving(noise(0.45), 250, 1500) * arch(0.45, 0.9) * 2), (0.4, moving(noise(1.05), 1100, 260, 0.9) * env(1.05, 0.02, 2.6) * 3.4), (0.4, boom(0.8) * 0.9), *[(0.5 + rng.random() * 0.8, band(noise(0.02), 1500, 6000) * env(0.02, 0.0005, 150) * 1.2) for _ in range(28)]), 0.6, 0.25, 3000)
S["Nature"] = room(mix(1.2, *[(0.38 + i * 0.045, band(noise(0.1), 500 + i * 160, 2600 + i * 200) * env(0.1, 0.001, 35) * 1.3) for i in range(8)], (0, moving(noise(0.42), 400, 1800) * arch(0.42, 0.85)), (0.4, sweep(150, 70, 0.4, 5) * env(0.4, 0.003, 9)), (0.4, punch(1.4, 1.0))), 0.5, 0.25)
water = sum(np.pad(sweep(f, f * 2.2, 0.07) * env(0.07, 0.004, 25), (int(RATE * at), int(RATE * 1.2) - int(RATE * at) - int(RATE * 0.07))) * 0.35 for f, at in zip(rng.uniform(300, 1200, 24), rng.uniform(0.05, 0.95, 24)))
S["Spirit"] = room(moving(noise(1.2), 500, 1600, 0.8) * arch(1.2, 0.42) * 2.4 + water + mix(1.2, (0.4, bell(784, 0.7, 5) * 0.3), (0.45, bell(1175, 0.7, 5) * 0.3)), 0.9, 0.45, 6000)
whisper = sum(moving(noise(1.3), a, b, 0.15) * arch(1.3, p) for a, b, p in ((700, 420, 0.3), (1300, 900, 0.5), (2400, 1500, 0.4)))
S["Shadow"] = room(mix(1.5, (0, whisper * 2.6), (0.32, swish(3500, 400, 0.4, 0.9)), (0.4, punch(1.6, 0.6)), (0.3, sweep(98, 62, 1.0, 9, 1.1) * arch(1.0, 0.2) * 0.55)), 1.1, 0.5, 2500)

GAP = 0.12
track, regions, at = [], {}, 0.05
track.append(np.zeros(int(RATE * 0.05)))
LEVEL = {"dodge": 0.5, "ready": 0.4, "warn": 0.55, "snarl1": 0.5, "snarl2": 0.5, "strong": 0.5, "hit1": 0.7, "hit2": 0.7, "hit3": 0.7}
for name, x in S.items():
    assert np.isfinite(x).all(), name
    x = high(x, 28)
    fade = min(len(x), int(RATE * 0.03))
    x[-fade:] *= np.linspace(1, 0, fade)
    x = x / np.max(np.abs(x)) * LEVEL.get(name, 0.88)
    regions[name] = (round(at, 3), round(at + len(x) / RATE, 3))
    track += [x, np.zeros(int(RATE * GAP))]
    at += len(x) / RATE + int(RATE * GAP) / RATE

def save(path, x):
    with wave.open(path, "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    print(path, round(len(x) / RATE, 2), "s")
save("sounds/battle.wav", np.concatenate(track))
lines = "\n".join(f"\t{n} = {{ {a}, {b} }}," for n, (a, b) in regions.items())
open("src/shared/SoundMap.luau", "w").write(f"-- written by tools/make_battle_sounds.py: where each effect sits in the battle sound, in seconds\nreturn {{\n{lines}\n}}\n")

# battle music: 16 bars at 140 bpm in D minor: drums, driving bass, stabs and a horn line
beat = 60 / 140
total = int(RATE * beat * 64)
music = np.zeros(total)
def add(b, x, v): np.add.at(music, (int(b * beat * RATE) + np.arange(len(x))) % total, x * v)
note = lambda m: 440 * 2 ** ((m - 69) / 12)
kick = drive(sweep(150, 42, 0.3) * env(0.3, 0.001, 11), 2)
snare = mix(0.22, (0, band(noise(0.22), 700, 6500) * env(0.22, 0.001, 18) * 1.6), (0, sweep(230, 160, 0.12) * env(0.12, 0.001, 22) * 0.6))
tom = sweep(140, 70, 0.35, 2) * env(0.35, 0.001, 9)
hat = high(noise(0.05), 7000) * env(0.05, 0.0005, 70)
def saw(m, s, cutoff, decay=5):
    x = sweep(note(m), note(m), s, 10, 1.0) + sweep(note(m) * 1.006, note(m) * 1.006, s, 10, 1.0)
    return low(x, cutoff) * env(s, 0.006, decay)
def horn(m, s):
    t = T(s)
    v = 2 * np.pi * note(m) * t + 0.15 * np.sin(2 * np.pi * 5 * t) * np.minimum(1, t * 2)
    return low(sum(np.sin(v * h) / h for h in range(1, 7)), 1700) * np.minimum(1, t / 0.05) * np.clip((s - t) / 0.12, 0, 1)
roots = [38, 38, 34, 36, 38, 38, 41, 33, 43, 43, 38, 38, 34, 36, 38, 33]
chords = {38: (62, 65, 69), 34: (62, 65, 70), 36: (60, 64, 67), 41: (60, 65, 69), 33: (61, 64, 69), 43: (62, 67, 70)}
tune = [(0, 74, 1.5), (1.5, 77, .5), (2, 76, 1), (3, 72, 1), (4, 74, 3), (8, 70, 1.5), (9.5, 74, .5), (10, 77, 1), (11, 79, 1), (12, 76, 3.5)]
for bar, root in enumerate(roots):
    b = bar * 4
    for k in range(8):
        add(b + k * .5, saw(root + (12 if k in (3, 6) else 0), 0.24, 700), 0.34)
    for k in (0, 1.5, 2, 3.25): add(b + k, kick, 0.8)
    for k in (1, 3): add(b + k, snare, 0.5)
    for k in range(8): add(b + k * .5 + .25, hat, 0.16)
    for m in chords[root]:
        for k in (0, .75, 2.5): add(b + k, saw(m, 0.3, 2200, 9), 0.08)
    if bar % 4 == 3:
        for k in range(4): add(b + 3 + k * .25, tom, 0.6)
for start in (0, 32):
    for at_, m, s in tune:
        add(start + at_ + (16 if start else 0), horn(m, s * beat), 0.17)
music = drive(music / np.max(np.abs(music)) * 1.6, 1.1)
save("sounds/battlemusic.wav", music / np.max(np.abs(music)) * 0.8)
