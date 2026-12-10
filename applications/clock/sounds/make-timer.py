#!/usr/bin/env python3
"""make-timer.py: writes timer.wav, the chime of Nuke Clock's timer: three soft
two-note bells, made from sine waves here, so there is no licence to keep."""
import math
import pathlib
import struct
import wave

RATE = 16000
LENGTH = 3.6
samples = [0.0] * int(RATE * LENGTH)
for ring in range(3):
    for start, pitch in ((0.0, 880.0), (0.16, 1318.5)):
        at = int(RATE * (ring * 1.0 + start))
        for i in range(min(int(RATE * 1.4), len(samples) - at)):
            t = i / RATE
            attack = min(1.0, t / 0.004)
            samples[at + i] += attack * (0.30 * math.exp(-4.5 * t) * math.sin(2 * math.pi * pitch * t)
                                         + 0.10 * math.exp(-8 * t) * math.sin(2 * math.pi * pitch * 2.76 * t))
fade = int(RATE * 0.2)
for i in range(fade):
    samples[-1 - i] *= i / fade
with wave.open(str(pathlib.Path(__file__).with_name("timer.wav")), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32000)) for s in samples))
