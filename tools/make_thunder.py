"""Makes audio/thunder.wav: one soft roll of distant thunder, from filtered noise.

No crack: far-off thunder is a low rumble that swells and rolls away, so it never startles.
A short hush at the start lets it follow the flash, as sound does from far away.
Run from the project root: python3 tools/make_thunder.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 4.5
LEAD_S = 0.6
SWELL_S = 0.5
SEED = 31
OUT = "audio/thunder.wav"
PEAK = 0.5


def one_pole(samples, cutoff_hz):
    a = math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def envelope(t):
    """Silent, then a soft swell, then a long roll away with a few slow surges in it."""
    if t < LEAD_S:
        return 0.0
    t -= LEAD_S
    rise = min(1.0, t / SWELL_S)
    rise = rise * rise * (3.0 - 2.0 * rise)
    tail = math.exp(-t / 1.1)
    surge = 0.75 + 0.25 * math.sin(2.0 * math.pi * t * 1.3 + 0.8)
    return rise * tail * surge


def main():
    rng = random.Random(SEED)
    total = int(SECONDS * RATE)
    white = [rng.uniform(-1.0, 1.0) for _ in range(total)]
    # A deep rumble: three low passes leave only the lowest noise.
    rumble = one_pole(one_pole(one_pole(white, 140.0), 140.0), 180.0)
    sound = [r * envelope(i / RATE) for i, r in enumerate(rumble)]
    # The last few milliseconds fade to nothing, so it ends without a click.
    fade = int(0.05 * RATE)
    for i in range(fade):
        sound[total - 1 - i] *= i / fade
    gain = PEAK / max(abs(s) for s in sound)
    with wave.open(OUT, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in sound))


if __name__ == "__main__":
    main()
