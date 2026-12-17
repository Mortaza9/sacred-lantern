"""Makes audio/rain_loop.wav: a soft, seamless rain loop from filtered noise and drips.

Run from the project root: python3 tools/make_rain_loop.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 8.0
FADE_S = 1.0
SEED = 4
OUT = "audio/rain_loop.wav"


def one_pole(samples, cutoff_hz):
    a = math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def main():
    rng = random.Random(SEED)
    total = int((SECONDS + FADE_S) * RATE)
    white = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    # A hiss: the noise between two low passes, so it has neither rumble nor sharp fizz.
    soft = one_pole(white, 3500.0)
    low = one_pole(soft, 300.0)
    hiss = [s - l for s, l in zip(soft, low)]
    # Drips: short decaying ticks at random times.
    drips = [0.0] * total
    for _ in range(int(SECONDS * 30)):
        at = rng.randrange(total - 2000)
        size = rng.uniform(0.2, 0.7)
        pitch = rng.uniform(1800.0, 4200.0)
        for i in range(600):
            drips[at + i] += size * math.exp(-i / 90.0) * math.sin(2.0 * math.pi * pitch * i / RATE)
    mixed = [h * 0.9 + d * 0.35 for h, d in zip(hiss, drips)]
    # Seamless: the extra second is cross-faded into the start.
    length = int(SECONDS * RATE)
    fade = int(FADE_S * RATE)
    loop = mixed[:length]
    for i in range(fade):
        t = i / fade
        loop[i] = loop[i] * t + mixed[length + i] * (1.0 - t)
    peak = max(abs(s) for s in loop)
    gain = 0.5 / peak
    with wave.open(OUT, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in loop))


if __name__ == "__main__":
    main()
