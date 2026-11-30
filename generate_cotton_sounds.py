"""Generate gentle cotton-candy effects: python3 generate_cotton_sounds.py.

Deterministic, original PCM assets; no external packages or recordings needed.
Rounded attacks/releases and restrained peaks avoid sharp clicks and harsh buzz.
"""

import math
from pathlib import Path
import random
import struct
import wave

RATE = 44100
OUT = Path(__file__).resolve().parent / 'assets' / 'audio'


def note(samples, start, duration, frequency, gain, glide=0):
    phase = 0.0
    count = int(duration * RATE)
    for i in range(count):
        j = int(start * RATE) + i
        if j >= len(samples):
            break
        t = i / RATE
        phase += 2 * math.pi * (frequency + glide * i / count) / RATE
        attack = math.sin(min(t / 0.025, 1) * math.pi / 2) ** 2
        release = math.sin(min((count - 1 - i) / RATE / 0.09, 1) * math.pi / 2) ** 2
        tone = math.sin(phase) + 0.12 * math.sin(2 * phase)
        samples[j] += gain * attack * release * math.exp(-3 * t / duration) * tone


def render(name, duration, notes, airy=False):
    samples = [0.0] * int(RATE * duration)
    for args in notes:
        note(samples, *args)
    if airy:
        rng = random.Random(42)
        smooth = 0.0
        for i in range(len(samples)):
            smooth += 0.035 * (rng.uniform(-1, 1) - smooth)
            samples[i] += smooth * 0.10 * math.sin(math.pi * i / (len(samples) - 1)) ** 2
    peak = max(map(abs, samples))
    assert peak < 0.5, (name, peak)
    assert abs(samples[0]) < 0.0001 and abs(samples[-1]) < 0.0001
    with wave.open(str(OUT / name), 'wb') as wav:
        wav.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        wav.writeframes(struct.pack('<' + 'h' * len(samples),
                                    *(round(s * 32767) for s in samples)))
    print(f'{name}: {duration:.2f}s, peak {20 * math.log10(peak):.1f} dBFS')


if __name__ == '__main__':
    render('cotton_sugar_pour.wav', 0.46, [
        (0, 0.24, 660, 0.22), (0.09, 0.25, 784, 0.18),
        (0.19, 0.27, 880, 0.15)], airy=True)
    render('cotton_spin_whir.wav', 0.34, [
        (0, 0.34, 330, 0.16, 55), (0.04, 0.28, 495, 0.06, 82.5)], airy=True)
    # Separate from cotton_munch_bite.wav, which the ice-cream game also uses.
    render('cotton_soft_bite.wav', 0.38, [
        (0, 0.19, 440, 0.24, -100), (0.15, 0.23, 523.25, 0.18, -80)])
    render('cotton_decorate.wav', 0.34, [
        (0, 0.22, 659.25, 0.21), (0.10, 0.24, 880, 0.16)])
    render('cotton_magic.wav', 0.70, [
        (0, 0.30, 523.25, 0.22), (0.12, 0.32, 659.25, 0.20),
        (0.24, 0.34, 784, 0.18), (0.36, 0.34, 1046.5, 0.14)])
    render('cotton_ready.wav', 0.96, [
        (0, 0.40, 523.25, 0.23), (0.17, 0.42, 659.25, 0.21),
        (0.34, 0.62, 784, 0.19), (0.34, 0.62, 523.25, 0.08)])
    render('cotton_yummy.wav', 0.82, [
        (0, 0.30, 659.25, 0.22), (0.15, 0.30, 784, 0.20),
        (0.32, 0.50, 523.25, 0.23)])
