"""Makes audio/ghost_chime.wav: a soft, eerie shimmer for sighting the ghost ship, about 3 s.

Two glassy notes a fifth apart, each a pair of slightly detuned sines so they beat slowly,
with a faint bell-like partial above. They swell in slowly and fade away longer still, with a
hint of hiss like wind over water. Quiet, with nothing sharp in it, so it never
startles. Run from the project root: python3 tools/make_ghost_chime.py
Only the standard library, so the same seed always gives the same file.
"""

import math
import random
import struct
import wave

RATE = 22050
SECONDS = 3.2
# A minor-key pair a fifth apart: A4 and E5.
NOTES_HZ = (440.0, 659.3)
# Each note's twin is this many hertz off, so the pair beats slowly.
DETUNE_HZ = 1.6
# The bell partial sits this many times above each note, this much quieter.
BELL_RATIO = 2.76
BELL_GAIN = 0.18
ATTACK_S = 0.9
RELEASE_S = 2.0
# The higher note comes in this much later, like a second voice.
SECOND_NOTE_S = 0.35
HISS = 0.05
SEED = 29
OUT = "audio/ghost_chime.wav"
PEAK = 0.35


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


def envelope(t, start_s):
    """A slow swell from start_s, then a long fade to nothing by the end."""
    rise = smooth((t - start_s) / ATTACK_S)
    fall = 1.0 - smooth((t - (SECONDS - RELEASE_S)) / RELEASE_S)
    return rise * fall


def voice(t, hz):
    twin = math.sin(2.0 * math.pi * hz * t) + math.sin(2.0 * math.pi * (hz + DETUNE_HZ) * t)
    bell = BELL_GAIN * math.sin(2.0 * math.pi * hz * BELL_RATIO * t)
    return 0.5 * twin + bell


def main():
    rng = random.Random(SEED)
    total = int(SECONDS * RATE)
    hiss = one_pole([rng.uniform(-1.0, 1.0) for _ in range(total)], 2500.0)
    hiss_gain = HISS / max(abs(h) for h in hiss)
    sound = []
    for i in range(total):
        t = i / RATE
        tone = voice(t, NOTES_HZ[0]) * envelope(t, 0.0)
        tone += 0.7 * voice(t, NOTES_HZ[1]) * envelope(t, SECOND_NOTE_S)
        sound.append(tone + hiss[i] * hiss_gain * envelope(t, 0.0))
    # Rounds off the top, so the bell partial stays soft on a phone's speaker.
    sound = one_pole(sound, 3000.0)
    gain = PEAK / max(abs(s) for s in sound)
    with wave.open(OUT, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in sound))


if __name__ == "__main__":
    main()
