"""Generate rich, realistic fossil excavation SFX and Korean voice WAVs.

Standard 44-byte RIFF PCM 16-bit 44100Hz mono WAVs with peak normalization
so playback is loud, crisp, and reliable on Android devices and emulators.
"""

import math
import os
import random
import struct
import subprocess
import wave
from pathlib import Path

SR = 44100
OUT = Path(__file__).resolve().parent / 'assets' / 'audio'


def save_wav(filename: str, samples: list[float], target_peak: float = 0.90):
    OUT.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = (target_peak / peak) if peak > 1e-6 else 1.0
    # Smooth 4ms fade in/out to avoid any DC click
    fade = min(int(SR * 0.004), len(samples) // 4)
    for i in range(fade):
        w = i / fade
        samples[i] *= w
        samples[-1 - i] *= w
    pcm = struct.pack(
        '<' + 'h' * len(samples),
        *(max(-32767, min(32767, round(s * scale * 32767))) for s in samples),
    )
    with wave.open(str(OUT / filename), 'wb') as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm)
    print(f'Generated {filename} ({len(samples)/SR:.2f}s)')


def make_tts(filename: str, text: str, rate: int = 195):
    tmp = f'/tmp/{filename}'
    subprocess.run(
        [
            'say',
            '-v',
            'Yuna',
            '-r',
            str(rate),
            '--data-format=LEI16@44100',
            '-o',
            tmp,
            text,
        ],
        check=True,
    )
    with wave.open(tmp, 'rb') as rf:
        raw = rf.readframes(rf.getnframes())
    vals = [x[0] / 32768.0 for x in struct.iter_unpack('<h', raw)]
    th = 0.012
    i0 = next((i for i, v in enumerate(vals) if abs(v) > th), 0)
    i1 = len(vals) - next((i for i, v in enumerate(reversed(vals)) if abs(v) > th), 0)
    i0 = max(0, i0 - 1100)
    i1 = min(len(vals), i1 + 2000)
    save_wav(filename, vals[i0:i1], target_peak=0.92)
    os.remove(tmp)


def gen_brush():
    """Realistic sand brushing sound: crisp granular swish ('사각사각~')."""
    rng = random.Random(101)
    n = int(SR * 0.28)
    s = [0.0] * n
    bp1 = 0.0
    bp2 = 0.0
    for i in range(n):
        t = i / SR
        env = (math.sin(math.pi * t / 0.28) ** 1.3) * (0.75 + 0.25 * math.sin(t * 68))
        white = rng.uniform(-1.0, 1.0)
        # Band-passed sand grit texture
        bp1 += 0.34 * (white - bp1)
        bp2 += 0.12 * (bp1 - bp2)
        sand_grit = bp1 - bp2
        # Tiny dry grain ticks
        grain = (rng.uniform(-1.0, 1.0) * 0.55) if rng.random() < 0.08 else 0.0
        s[i] = (sand_grit * 1.4 + grain) * env
    save_wav('fossil_brush.wav', s, target_peak=0.82)


def gen_hammer():
    """Crisp rock-chisel tap + gravel crumble ('탁! 바스락')."""
    rng = random.Random(202)
    n = int(SR * 0.26)
    s = [0.0] * n
    lp = 0.0
    for i in range(n):
        t = i / SR
        # Woody/stone impact transient
        clack = (
            math.sin(2 * math.pi * (920 * math.exp(-t * 28) + 210) * t) * math.exp(-t * 38)
            + 0.45 * math.sin(2 * math.pi * 1680 * t) * math.exp(-t * 55)
        )
        # Crumbling rock dust tail
        white = rng.uniform(-1.0, 1.0)
        lp += 0.25 * (white - lp)
        crumble_env = math.exp(-max(0.0, t - 0.02) * 16) * (1.0 if t > 0.015 else t / 0.015)
        pebble = (rng.uniform(-1, 1) * 0.5) if (t > 0.03 and rng.random() < 0.04) else 0.0
        s[i] = clack * 0.85 + (lp * 0.45 + pebble) * crumble_env
    save_wav('fossil_hammer.wav', s, target_peak=0.90)


def gen_radar():
    """Playful fossil detector sonar ping ('띠리링~ 핑!')."""
    n = int(SR * 0.46)
    s = [0.0] * n
    pings = [(0.0, 880.0, 0.16), (0.12, 1174.66, 0.18), (0.24, 1567.98, 0.22)]
    for i in range(n):
        t = i / SR
        val = 0.0
        for st, f, dur in pings:
            if st <= t < st + dur:
                lt = t - st
                env = math.sin(min(1.0, lt / 0.015) * math.pi / 2) * math.exp(-lt * 11)
                val += (math.sin(2 * math.pi * f * lt) + 0.3 * math.sin(2 * math.pi * f * 2 * lt)) * env
        s[i] = val
    save_wav('fossil_radar.wav', s, target_peak=0.88)


def gen_exposed():
    """Sparkling 'glint' chime when a bone becomes fully uncovered."""
    n = int(SR * 0.38)
    s = [0.0] * n
    notes = [(0.0, 1046.5), (0.07, 1318.51), (0.14, 1567.98)]
    for i in range(n):
        t = i / SR
        val = 0.0
        for st, f in notes:
            if t >= st:
                lt = t - st
                env = math.exp(-lt * 14)
                val += (math.sin(2 * math.pi * f * lt) + 0.35 * math.sin(2 * math.pi * f * 2 * lt)) * env * 0.5
        s[i] = val
    save_wav('fossil_exposed.wav', s, target_peak=0.88)


def gen_found():
    """Bright marimba + bone-pop sound when collecting a fossil piece."""
    n = int(SR * 0.46)
    s = [0.0] * n
    notes = [(0.0, 587.33), (0.08, 783.99), (0.16, 1174.66)]
    for i in range(n):
        t = i / SR
        val = 0.0
        # Hollow bone pop at t=0
        if t < 0.08:
            pop_f = 340 + 420 * (t / 0.08)
            val += math.sin(2 * math.pi * pop_f * t) * math.exp(-t * 36) * 0.55
        for st, f in notes:
            if t >= st:
                lt = t - st
                env = math.exp(-lt * 9.5)
                val += (
                    math.sin(2 * math.pi * f * lt)
                    + 0.32 * math.sin(2 * math.pi * f * 2 * lt)
                    + 0.14 * math.sin(2 * math.pi * f * 3 * lt)
                ) * env * 0.45
        s[i] = val
    save_wav('fossil_found.wav', s, target_peak=0.92)


def gen_awake():
    """Joyful adventure fanfare when a dinosaur awakens!"""
    n = int(SR * 1.10)
    s = [0.0] * n
    chord = [
        (0.00, 523.25, 0.24),
        (0.11, 659.25, 0.24),
        (0.22, 783.99, 0.26),
        (0.35, 1046.50, 0.72),
        (0.35, 659.25, 0.72),
        (0.35, 783.99, 0.72),
        (0.46, 1318.51, 0.58),
    ]
    for i in range(n):
        t = i / SR
        val = 0.0
        for st, f, dur in chord:
            if st <= t < st + dur:
                lt = t - st
                attack = min(1.0, lt / 0.015)
                env = attack * math.exp(-lt * (4.2 if dur > 0.5 else 9.0))
                val += (
                    math.sin(2 * math.pi * f * lt)
                    + 0.35 * math.sin(2 * math.pi * f * 2 * lt)
                    + 0.15 * math.sin(2 * math.pi * f * 3 * lt)
                ) * env * 0.30
        s[i] = val
    save_wav('fossil_awake.wav', s, target_peak=0.92)


if __name__ == '__main__':
    gen_brush()
    gen_hammer()
    gen_radar()
    gen_exposed()
    gen_found()
    gen_awake()

    voices = {
        'voice_fossil_intro.wav': '모래를 쓱쓱 문질러서 숨어있는 공룡 뼈를 찾아봐요!',
        'voice_fossil_hint.wav': '반짝이는 곳을 쓱쓱 문질러 봐요!',
        'voice_fossil_part_0.wav': '머리뼈 발견!',
        'voice_fossil_part_1.wav': '갈비뼈 발견!',
        'voice_fossil_part_2.wav': '척추 발견!',
        'voice_fossil_part_3.wav': '꼬리뼈 발견!',
        'voice_fossil_part_4.wav': '다리뼈 발견!',
        'voice_fossil_part_5.wav': '발뼈 발견!',
        'voice_fossil_dino_0.wav': '우와! 티라노사우루스가 깨어났어요!',
        'voice_fossil_dino_1.wav': '우와! 트리케라톱스가 깨어났어요!',
        'voice_fossil_dino_2.wav': '우와! 브라키오사우루스가 깨어났어요!',
        'voice_fossil_dino_3.wav': '우와! 스테고사우루스가 깨어났어요!',
        'voice_fossil_dino_4.wav': '우와! 안킬로사우루스가 깨어났어요!',
        'voice_fossil_dino_5.wav': '우와! 스피노사우루스가 깨어났어요!',
        'voice_fossil_dino_6.wav': '우와! 파라사우롤로푸스가 깨어났어요!',
        'voice_fossil_dino_7.wav': '우와! 파키케팔로사우루스가 깨어났어요!',
        'voice_fossil_dino_8.wav': '우와! 디플로도쿠스가 깨어났어요!',
        'voice_fossil_dino_9.wav': '우와! 카르노타우루스가 깨어났어요!',
        'voice_fossil_dino_10.wav': '우와! 딜로포사우루스가 깨어났어요!',
        'voice_fossil_dino_11.wav': '우와! 테리지노사우루스가 깨어났어요!',
    }
    for fn, txt in voices.items():
        make_tts(fn, txt)
    print('All fossil SFX and Korean voices generated successfully!')
