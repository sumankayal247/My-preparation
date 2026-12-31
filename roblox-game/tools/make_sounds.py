"""Synthesizes the game's sound effects and music loop into sounds/*.wav (needs numpy)."""
import wave
import numpy as np

RATE = 44100
rng = np.random.default_rng(1)

def note(midi):
    return 440 * 2 ** ((midi - 69) / 12)

def env(n, attack=0.004, decay=4.0):
    t = np.arange(n) / RATE
    return np.minimum(1, t / attack) * np.exp(-t * decay) * np.minimum(1, (n / RATE - t) / 0.02)

def bell(freq, seconds, decay=6.0):
    """marimba-like: a warm fundamental with quickly fading overtones"""
    t = np.arange(int(RATE * seconds)) / RATE
    wavey = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 3.93 * t) * np.exp(-t * 25) + 0.2 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 9)
    return wavey * env(len(t), decay=decay)

def sweep(start, end, seconds, decay=3.0, harmonics=1):
    n = int(RATE * seconds)
    phase = 2 * np.pi * np.cumsum(np.geomspace(start, end, n)) / RATE
    return sum(np.sin(phase * h) / h ** 1.4 for h in range(1, harmonics + 1)) * env(n, 0.01, decay)

def smooth_noise(seconds, width):
    n = int(RATE * seconds)
    return np.convolve(rng.uniform(-1, 1, n), np.ones(width) / width, "same") * width ** 0.5

def mix(length, *layers):
    out = np.zeros(int(RATE * length))
    for start, sound in layers:
        i = int(RATE * start)
        part = sound[: len(out) - i]
        out[i : i + len(part)] += part
    return out

def echo(x, delay=0.09, amount=0.3, times=3):
    pad = int(RATE * delay * times)
    out = np.concatenate([x, np.zeros(pad)])
    for k in range(1, times + 1):
        i = int(RATE * delay * k)
        out[i : i + len(x)] += x * amount ** k
    return out

n_roar = int(RATE * 1.3)
growl = np.tanh(3 * sweep(120, 48, 1.3, 1.6, 12)) * (0.7 + 0.3 * np.sin(2 * np.pi * 27 * np.arange(n_roar) / RATE))
rumble = smooth_noise(1.3, 60) * env(n_roar, 0.05, 2.0)

SOUNDS = {
    "grab": echo(mix(0.35, (0, bell(note(76), 0.25, 14)), (0.07, bell(note(83), 0.28, 12)))),
    "hatch": echo(mix(1.3, *[(i * 0.09, bell(note(m), 0.9, 5)) for i, m in enumerate([72, 76, 79, 84, 88])], (0.45, 0.4 * bell(note(96), 0.8, 5)))),
    "power": echo(sweep(220, 1100, 0.45, 3, 4) * 0.7 + smooth_noise(0.45, 8) * env(int(RATE * 0.45), 0.12, 6) * 0.35),
    "stolen": echo(mix(0.6, (0, sweep(620, 520, 0.2, 5, 6)), (0.2, sweep(440, 290, 0.38, 4, 6)))),
    "caught": mix(0.9, (0, sweep(190, 45, 0.7, 4, 5)), (0, smooth_noise(0.25, 30) * env(int(RATE * 0.25), 0.003, 16)), (0.18, 0.6 * sweep(120, 40, 0.6, 5, 3))),
    "upgrade": echo(mix(1.1, *[(i * 0.11, bell(note(m), 0.8, 5)) for i, m in enumerate([67, 71, 74, 79])], *[(0.44, 0.6 * bell(note(m), 0.65, 4)) for m in (79, 83, 86)])),
    "roar": growl * 0.8 + rumble * 0.7,
}

# music: 16 bars at 100 bpm; tails wrap around so the loop has no seam
beat = 0.6
total = int(RATE * beat * 64)
music = np.zeros(total)

def add(at, sound, volume):
    index = (int(at * beat * RATE) + np.arange(len(sound))) % total
    np.add.at(music, index, sound * volume)

chords = [(48, 64, 67, 72), (45, 64, 69, 72), (41, 65, 69, 72), (43, 62, 67, 71)] * 2 + [(45, 64, 69, 72), (41, 65, 69, 72), (48, 64, 67, 72), (43, 62, 67, 71)] * 2
tune = {0: 79, 1.5: 76, 2: 74, 3: 72, 8: 81, 9.5: 79, 10: 77, 12: 74, 13: 76, 14: 79}
for bar, (bass, *triad) in enumerate(chords):
    for b in (0, 1.5, 2.5):
        add(bar * 4 + b, bell(note(bass), 1.1, 3), 0.55)
    for k, step in enumerate((0, 1, 2, 1, 0, 2, 1, 2)):
        add(bar * 4 + k * 0.5, bell(note(triad[step]), 0.7, 7), 0.2)
    t = np.arange(int(RATE * beat * 4.4)) / RATE
    swell = np.clip(np.sin(np.pi * t / t[-1]), 0, 1) ** 0.7
    add(bar * 4, sum(np.sin(2 * np.pi * note(m) * t) for m in triad) * swell, 0.05)
    for b in range(4):
        add(bar * 4 + b + 0.5, np.diff(rng.uniform(-1, 1, 2200), prepend=0) * env(2200, 0.001, 90), 0.05)
for repeat in range(4):
    if repeat != 2:
        for at, midi in tune.items():
            add(repeat * 16 + at, bell(note(midi), 1.2, 4), 0.32)
SOUNDS["music"] = music

for name, x in SOUNDS.items():
    assert np.isfinite(x).all(), name
    x = x / np.max(np.abs(x)) * 0.85
    with wave.open(f"sounds/{name}.wav", "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, round(len(x) / RATE, 2), "s")
