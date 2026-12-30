"""Makes audio/wind_loop.wav: a soft, seamless sea breeze for the day, from filtered noise.

Run from the project root: python3 tools/make_wind_loop.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 16.0
FADE_S = 2.0
SEED = 7
OUT = "audio/wind_loop.wav"
PEAK = 0.4


def one_pole(samples, cutoff_hz):
    a = math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def gust(t):
    """Slow swells whose periods divide the loop, so they join up at the seam."""
    turn = 2.0 * math.pi * t / SECONDS
    return 0.6 + 0.25 * math.sin(turn + 0.7) + 0.12 * math.sin(3.0 * turn + 2.1)


def main():
    rng = random.Random(SEED)
    total = int((SECONDS + FADE_S) * RATE)
    white = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    # A low rush: noise through two low passes, so there is no hiss.
    rush = one_pole(one_pole(white, 500.0), 500.0)
    # A thin whistle that rises with the gusts: the noise between two passes.
    high = one_pole(white, 1400.0)
    whistle = [h - l for h, l in zip(high, one_pole(high, 700.0))]
    mixed = []
    for i in range(total):
        g = gust((i / RATE) % SECONDS)
        mixed.append(rush[i] * g * 4.0 + whistle[i] * g * g * 0.6)
    # Seamless: the extra seconds are cross-faded into the start.
    length = int(SECONDS * RATE)
    fade = int(FADE_S * RATE)
    loop = mixed[:length]
    for i in range(fade):
        t = i / fade
        loop[i] = loop[i] * t + mixed[length + i] * (1.0 - t)
    gain = PEAK / max(abs(s) for s in loop)
    with wave.open(OUT, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in loop))


if __name__ == "__main__":
    main()
