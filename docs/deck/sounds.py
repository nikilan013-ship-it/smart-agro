"""Original sounds for the walkthrough video (no third-party audio):
click (tap), ring (incoming call), music (calm pad + soft plucks, 150 s)."""
import math
import pathlib
import random
import struct
import wave

OUT = pathlib.Path(__file__).parent / "sfx"
OUT.mkdir(exist_ok=True)
RATE = 44100


def save(name, samples, rate=RATE):
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(rate)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in samples))


# Tap: a short, soft wooden tick.
n = int(RATE * 0.06)
save("click.wav", [(math.sin(2 * math.pi * 1800 * i / RATE) * 0.35 + math.sin(2 * math.pi * 420 * i / RATE) * 0.25)
                   * math.exp(-i / (RATE * 0.008)) for i in range(n)])

# Ring: two gentle rising notes, twice, then a pause (one 3 s cycle).
cyc = []
for t in range(int(RATE * 3.0)):
    s = t / RATE
    v = 0.0
    for start, f in [(0.0, 659.25), (0.18, 880.0), (0.6, 659.25), (0.78, 880.0)]:
        if s >= start:
            d = s - start
            v += math.sin(2 * math.pi * f * d) * math.exp(-4.0 * d) * 0.35
    cyc.append(v)
save("ring.wav", cyc)

# Music: Am - F - C - G pad (8 s per chord) with pentatonic plucks; 152 s.
random.seed(7)
dur = 152
chords = [[220.0, 261.63, 329.63], [174.61, 220.0, 261.63], [196.0, 261.63, 329.63], [196.0, 246.94, 293.66]]
penta = [440.0, 523.25, 587.33, 659.25, 783.99, 880.0]
plucks = []
t = 2.0
while t < dur - 3:
    plucks.append((t, random.choice(penta)))
    t += random.choice([1.0, 1.5, 2.0, 2.0, 3.0])
samples = []
for i in range(int(RATE * dur)):
    s = i / RATE
    ci = int(s // 8) % 4
    phase = (s % 8) / 8
    env = min(1, phase * 6) * min(1, (1 - phase) * 6)  # soft chord swells
    v = sum(math.sin(2 * math.pi * f * s) + 0.3 * math.sin(2 * math.pi * f * 2 * s) for f in chords[ci]) * 0.06 * (0.6 + 0.4 * env)
    for (pt, pf) in plucks:
        d = s - pt
        if 0 <= d < 2.5:
            v += math.sin(2 * math.pi * pf * d) * math.exp(-2.2 * d) * 0.10
    fade = min(1, s / 3, (dur - s) / 4)
    samples.append(v * fade)
save("music.wav", samples)
print("sounds ok")
