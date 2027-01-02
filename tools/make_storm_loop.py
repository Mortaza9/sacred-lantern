"""Makes audio/storm_loop.wav: a seamless stormy night of gusting wind and steady rain.

Strong, slow gusts of low wind with a thin whistle that rises with them, over a dense rain
hiss: rougher than the day's breeze, but kept soft enough to sit under the waves.
Run from the project root: python3 tools/make_storm_loop.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 16.0
FADE_S = 2.0
SEED = 23
OUT = "audio/storm_loop.wav"
PEAK = 0.45


def one_pole(samples, cutoff_hz):
    a = math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def gust(t):
    """Swells whose periods divide the loop, so they join up at the seam. Deeper than the
    day's breeze: the wind drops away between gusts."""
    turn = 2.0 * math.pi * t / SECONDS
    swell = 0.55 + 0.3 * math.sin(2.0 * turn + 0.4) + 0.15 * math.sin(5.0 * turn + 1.9)
    return max(0.15, swell)


def main():
    rng = random.Random(SEED)
    total = int((SECONDS + FADE_S) * RATE)
    white = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    # A low roar: noise through two low passes, so there is no hiss in it.
    roar = one_pole(one_pole(white, 380.0), 380.0)
    # A whistle that rises with the gusts: the noise between two passes.
    high = one_pole(white, 1600.0)
    whistle = [h - l for h, l in zip(high, one_pole(high, 800.0))]
    # Rain: a second noise between two passes, steady under the wind.
    rain_white = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    soft = one_pole(rain_white, 3200.0)
    rain = [s - l for s, l in zip(soft, one_pole(soft, 400.0))]
    mixed = []
    for i in range(total):
        g = gust((i / RATE) % SECONDS)
        mixed.append(roar[i] * g * 5.0 + whistle[i] * g * g * 0.9 + rain[i] * 0.55)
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
