"""Makes audio/fog_loop.wav: a soft, seamless hush for foggy nights, from filtered noise.

A low, still murmur of air that slowly breathes, with a faint airy shimmer on top: quieter
and darker than the day's breeze, so the waves still carry the night.
Run from the project root: python3 tools/make_fog_loop.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 12.0
FADE_S = 2.0
SEED = 11
OUT = "audio/fog_loop.wav"
PEAK = 0.32


def one_pole(samples, cutoff_hz):
    a = math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def breath(t):
    """Slow swells whose periods divide the loop, so they join up at the seam."""
    turn = 2.0 * math.pi * t / SECONDS
    return 0.7 + 0.18 * math.sin(turn + 1.3) + 0.08 * math.sin(2.0 * turn + 0.4)


def main():
    rng = random.Random(SEED)
    total = int((SECONDS + FADE_S) * RATE)
    white = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    # A deep murmur: noise through three low passes, with no hiss at all.
    murmur = one_pole(one_pole(one_pole(white, 220.0), 220.0), 220.0)
    # A faint shimmer of air: the noise between two passes, kept very quiet.
    high = one_pole(white, 1100.0)
    air = [h - l for h, l in zip(high, one_pole(high, 500.0))]
    mixed = []
    for i in range(total):
        b = breath((i / RATE) % SECONDS)
        mixed.append(murmur[i] * b * 9.0 + air[i] * b * b * 0.25)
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
