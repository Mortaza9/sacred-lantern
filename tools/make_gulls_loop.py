"""Makes audio/gulls_loop.wav: a few far-off gull calls spread over a quiet loop, for the day.

Run from the project root: python3 tools/make_gulls_loop.py
Reads the CC0 calls in audio/source/gulls/ (see audio/CREDITS.md). Only the standard library.
"""

import math
import struct
import wave

RATE = 22050
SECONDS = 32.0
OUT = "audio/gulls_loop.wav"
SOURCE = "audio/source/gulls/ambient_%d.wav"
PEAK = 0.55
# Far off: the calls lose some of their edge.
DISTANCE_HZ = 4500.0
EDGE_S = 0.015
# (start in seconds, source call, gain). No call runs past the end, so the loop has no seam.
CALLS = [
    (1.0, 1, 0.55),
    (9.0, 4, 0.6),
    (10.3, 6, 0.45),
    (17.5, 5, 0.5),
    (24.0, 2, 0.9),
    (25.8, 3, 0.8),
    (29.5, 7, 0.9),
]


def one_pole(samples, cutoff_hz, rate):
    a = math.exp(-2.0 * math.pi * cutoff_hz / rate)
    out, y = [], 0.0
    for x in samples:
        y = (1.0 - a) * x + a * y
        out.append(y)
    return out


def read_call(number):
    """The call as mono floats at RATE (the sources are 16-bit 44.1 kHz)."""
    with wave.open(SOURCE % number) as f:
        channels, rate = f.getnchannels(), f.getframerate()
        raw = f.readframes(f.getnframes())
    values = struct.unpack("<%dh" % (len(raw) // 2), raw)
    mono = [sum(values[i : i + channels]) / (channels * 32768.0) for i in range(0, len(values), channels)]
    # Softened, which also keeps the halving of the rate clean.
    soft = one_pole(one_pole(mono, DISTANCE_HZ, rate), DISTANCE_HZ, rate)
    step = rate // RATE
    call = soft[::step]
    edge = int(EDGE_S * RATE)
    for i in range(edge):
        call[i] *= i / edge
        call[-1 - i] *= i / edge
    return call


def main():
    length = int(SECONDS * RATE)
    loop = [0.0] * length
    for start, number, gain in CALLS:
        at = int(start * RATE)
        call = read_call(number)
        assert at + len(call) <= length, "call %d runs past the end of the loop" % number
        for i, s in enumerate(call):
            loop[at + i] += s * gain
    gain = PEAK / max(abs(s) for s in loop)
    with wave.open(OUT, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(s * gain * 32767)) for s in loop))


if __name__ == "__main__":
    main()
