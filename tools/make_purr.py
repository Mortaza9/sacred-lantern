"""Makes audio/cat_purr.wav: a soft cat purr for petting the cat on the island, about 1.8 s.

A purr is a low buzz pulsed about 26 times a second. Here filtered noise and a low hum are
pulsed at that rate, over two breaths (out, then a quieter in) that swell and fade, with
nothing sharp in it, so it stays gentle on a phone's speaker.
Run from the project root: python3 tools/make_purr.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 1.8
# Pulses a second: a purr's rattle.
PULSE_HZ = 26.0
# The hum under the rattle, and its first overtone.
HUM_HZ = 52.0
HUM_GAIN = 0.55
# Each breath: start, length and loudness. The in-breath is quieter and a little faster.
BREATHS = ((0.0, 1.0, 1.0), (0.95, 0.8, 0.65))
# Noise is kept low and soft: a rumble, not a hiss.
NOISE_CUTOFF_HZ = 420.0
SEED = 41
OUT = "audio/cat_purr.wav"
PEAK = 0.4


def one_pole(samples, cutoff_hz):
    a = math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def breath(t, start, length):
    """0 outside the breath, a smooth swell and fade inside it."""
    x = (t - start) / length
    if x <= 0.0 or x >= 1.0:
        return 0.0
    return math.sin(math.pi * x) ** 1.5


def pulse(t):
    """The rattle: short soft bumps, one per period, never fully silent between them."""
    phase = (t * PULSE_HZ) % 1.0
    return 0.25 + 0.75 * math.exp(-((phase - 0.3) ** 2) / 0.02)


def main():
    rng = random.Random(SEED)
    total = int(SECONDS * RATE)
    noise = one_pole([rng.uniform(-1.0, 1.0) for _ in range(total)], NOISE_CUTOFF_HZ)
    noise = one_pole(noise, NOISE_CUTOFF_HZ)
    noise_gain = 1.0 / max(abs(n) for n in noise)
    sound = []
    for i in range(total):
        t = i / RATE
        level = sum(gain * breath(t, start, length) for start, length, gain in BREATHS)
        hum = math.sin(2.0 * math.pi * HUM_HZ * t) + 0.5 * math.sin(4.0 * math.pi * HUM_HZ * t)
        sample = noise[i] * noise_gain + HUM_GAIN * hum
        sound.append(sample * pulse(t) * level)
    # Rounds off the pulses' edges.
    sound = one_pole(sound, 900.0)
    gain = PEAK / max(abs(s) for s in sound)
    with wave.open(OUT, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in sound))


if __name__ == "__main__":
    main()
