"""Synthesizes the game's own sound effects into sounds/*.wav."""
import math, random, struct, wave

RATE = 44100
random.seed(1)

def tone(freq, seconds, end=None, shape="sine", volume=0.5, noise=0.0):
    out, phase, n = [], 0.0, int(RATE * seconds)
    for i in range(n):
        t = i / n
        phase += (freq + ((end or freq) - freq) * t) / RATE
        v = math.sin(2 * math.pi * phase)
        if shape == "square":
            v = 0.5 if v > 0 else -0.5
        v = v * (1 - noise) + random.uniform(-1, 1) * noise
        out.append(v * volume * min(1, i / 300) * (1 - t) ** 1.5)
    return out

SOUNDS = {
    "grab": tone(420, 0.18, 880),
    "hatch": tone(523, 0.12) + tone(659, 0.12) + tone(784, 0.12) + tone(1047, 0.45),
    "power": tone(200, 0.45, 1200, noise=0.15),
    "stolen": tone(700, 0.16, shape="square", volume=0.35) + tone(450, 0.3, shape="square", volume=0.35),
    "caught": tone(160, 0.8, 50, shape="square", volume=0.5, noise=0.3),
    "swap": tone(900, 0.07, 600, volume=0.3),
}

for name, samples in SOUNDS.items():
    with wave.open(f"sounds/{name}.wav", "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples))
