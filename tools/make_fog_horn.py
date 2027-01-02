"""Makes audio/fog_horn.wav: one low, warm blast of a lighthouse fog horn, about 2 s.

A deep reed tone: a low note with soft overtones that swells in, holds with a slow waver, and
sinks a little in pitch as it dies away, like the grunt at the end of an old diaphone. A touch
of breath noise keeps it from sounding electronic. Overtones up to about 800 Hz let a
phone's small speaker carry the low note; nothing higher, so it never startles.
Run from the project root: python3 tools/make_fog_horn.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 2.2
BASE_HZ = 98.0
ATTACK_S = 0.18
RELEASE_S = 0.7
# The pitch sinks this much, as a share of the note, over the release.
DROP = 0.08
# Overtone n is this many times quieter than the note, to the power n - 1.
ROLLOFF = 0.7
OVERTONES = 8
# Breath noise, as a share of the note.
BREATH = 0.15
SEED = 17
OUT = "audio/fog_horn.wav"
PEAK = 0.6


def one_pole(samples, cutoff_hz):
    a = math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def smooth(x):
    x = min(1.0, max(0.0, x))
    return x * x * (3.0 - 2.0 * x)


def envelope(t):
    """A soft swell, a steady hold, then a slow fade to nothing."""
    rise = smooth(t / ATTACK_S)
    fall = 1.0 - smooth((t - (SECONDS - RELEASE_S)) / RELEASE_S)
    return rise * fall


def pitch(t):
    """The note, with a slow waver, sinking over the release."""
    waver = 1.0 + 0.004 * math.sin(2.0 * math.pi * 4.5 * t)
    sink = 1.0 - DROP * smooth((t - (SECONDS - RELEASE_S)) / RELEASE_S)
    return BASE_HZ * waver * sink


def main():
    rng = random.Random(SEED)
    total = int(SECONDS * RATE)
    breath = one_pole(one_pole([rng.uniform(-1.0, 1.0) for _ in range(total)], 400.0), 400.0)
    breath_gain = BREATH / max(abs(b) for b in breath)
    sound, phase = [], 0.0
    for i in range(total):
        t = i / RATE
        phase += 2.0 * math.pi * pitch(t) / RATE
        tone = sum(ROLLOFF ** (n - 1) * math.sin(n * phase) for n in range(1, OVERTONES + 1))
        sound.append((tone + breath[i] * breath_gain) * envelope(t))
    # A gentle low pass rounds off the reed's edge.
    sound = one_pole(sound, 1200.0)
    gain = PEAK / max(abs(s) for s in sound)
    with wave.open(OUT, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in sound))


if __name__ == "__main__":
    main()
