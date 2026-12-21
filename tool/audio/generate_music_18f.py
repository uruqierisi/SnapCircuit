"""Synthesises the adaptive music layers (original; Phase 18F §14.2).

Three layers that sit on top of "Lab Loop" (`generate_music.py`): the
same 84 BPM, the same 16 bars and the same chords, rendered to exactly
the same length, so the game can start them together and only move their
volumes (it never restarts the music between levels).

    python tool/audio/generate_music_18f.py

Writes assets/audio/music/layer_home.ogg, layer_tension.ogg and
layer_pulse.ogg (stereo, 44.1 kHz, Ogg Vorbis via ffmpeg). Like the base
loop, each piece is rendered twice and the second pass is kept, so the
loop is seamless. Everything comes from sine and noise primitives: no
samples, no third-party audio, deterministic.

- home: a warm, slow lead melody (welcoming, optimistic) for Home.
- tension: a low root-and-fifth drone with a slow tremolo and a quiet
  high shimmer, for Hard and Super Hard puzzles.
- pulse: a restrained heartbeat on the beat with soft off-beat ticks, for
  the last few moves.
"""
from __future__ import annotations

import pathlib
import subprocess
import sys
import tempfile
import wave

import numpy as np

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from generate_music import (  # noqa: E402
    BEAT,
    CHORDS,
    LOOP,
    OUT,
    RATE,
    adsr,
    echo,
    hz,
    lowpass,
    place,
    tail,
)

BAR = 4 * BEAT

# A light motif per chord (two bars, in beats): scale degrees of D major
# chosen from each chord's tones, so the melody always agrees.
MOTIF = [
    [(0, 74, 1.5), (1.5, 76, 0.5), (2, 78, 2), (6, 76, 2)],
    [(0, 74, 2), (2, 73, 1), (3, 71, 3)],
    [(0, 71, 1.5), (1.5, 73, 0.5), (2, 74, 2), (5, 79, 3)],
    [(0, 76, 3), (3, 74, 1), (4, 73, 4)],
    [(0, 78, 1.5), (1.5, 76, 0.5), (2, 74, 2), (6, 81, 2)],
    [(0, 81, 2), (2, 78, 2), (4, 76, 4)],
    [(0, 79, 1.5), (1.5, 78, 0.5), (2, 76, 2), (5, 74, 3)],
    [(0, 73, 3), (3, 76, 1), (4, 74, 4)],
]


def lead(midi: int, seconds: float) -> np.ndarray:
    """A soft, slightly hollow lead with a slow vibrato."""
    x = np.arange(int(seconds * RATE)) / RATE
    f = hz(midi)
    vib = 1 + 0.0025 * np.sin(2 * np.pi * 5.2 * x) * np.clip(x / 0.6, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vib) / RATE
    sig = np.sin(ph) + 0.3 * np.sin(3 * ph) + 0.12 * np.sin(5 * ph)
    return sig * adsr(len(x), 0.08, 0.5) * tail(len(x), 0.2)


def drone(root: int, seconds: float) -> np.ndarray:
    x = np.arange(int(seconds * RATE)) / RATE
    f = hz(root - 12)
    sig = np.sin(2 * np.pi * f * x) + 0.6 * np.sin(2 * np.pi * f * 1.5 * x)
    sig += 0.25 * np.sin(2 * np.pi * f * 4.02 * x)
    trem = 0.75 + 0.25 * np.sin(2 * np.pi * x / (BEAT * 2))
    return sig * trem * adsr(len(x), 0.9, 1.0)


def shimmer(midi: int, seconds: float = 0.5) -> np.ndarray:
    x = np.arange(int(seconds * RATE)) / RATE
    f = hz(midi + 24)
    return np.sin(2 * np.pi * f * x) * np.exp(-9 * x) * tail(len(x))


def thump(seconds: float = 0.35) -> np.ndarray:
    """A soft, round heartbeat (a falling sine), no click."""
    x = np.arange(int(seconds * RATE)) / RATE
    f = 70 * np.exp(-6 * x) + 42
    ph = 2 * np.pi * np.cumsum(f) / RATE
    return np.sin(ph) * np.clip(x / 0.004, 0, 1) * np.exp(-9 * x) * tail(len(x))


def tick(seconds: float = 0.06) -> np.ndarray:
    rng = np.random.default_rng(18)
    x = np.arange(int(seconds * RATE)) / RATE
    noise = lowpass(rng.standard_normal(len(x)), 6000) - lowpass(
        rng.standard_normal(len(x)), 1800
    )
    return noise * np.exp(-60 * x) * tail(len(x), 0.02)


def render(layer: str) -> tuple[np.ndarray, np.ndarray]:
    n = int(2 * LOOP * RATE) + RATE * 4
    left = np.zeros(n)
    right = np.zeros(n)
    for rep in range(2):
        base = rep * LOOP
        for i, (root, notes) in enumerate(CHORDS):
            start = base + i * 2 * BAR
            if layer == "home":
                for at, m, beats in MOTIF[i]:
                    s = lead(m, beats * BEAT + 0.4)
                    place(left, s, start + at * BEAT, 0.5)
                    place(right, s, start + at * BEAT + 0.012, 0.46)
            elif layer == "tension":
                d = drone(root, 2 * BAR + 1.0)
                place(left, d, start, 0.55)
                place(right, d, start, 0.55)
                for k in range(8):  # a quiet shimmer on the off-beats
                    s = shimmer(notes[(k * 2) % len(notes)])
                    t = start + (k + 0.5) * BEAT
                    place(left, s, t, 0.05 if k % 2 else 0.03)
                    place(right, s, t + 0.01, 0.03 if k % 2 else 0.05)
            else:  # pulse
                for b in range(8):
                    place(left, thump(), start + b * BEAT, 0.8)
                    place(right, thump(), start + b * BEAT, 0.8)
                    place(left, tick(), start + (b + 0.5) * BEAT, 0.12)
                    place(right, tick(), start + (b + 0.5) * BEAT, 0.16)
    return left, right


def write(name: str, left: np.ndarray, right: np.ndarray, peak: float) -> None:
    a, b = int(LOOP * RATE), int(2 * LOOP * RATE)
    stereo = np.stack([left[a:b], right[a:b]], axis=1)
    stereo -= stereo.mean(axis=0)
    stereo *= peak / np.max(np.abs(stereo))
    with tempfile.TemporaryDirectory() as tmp:
        wav = pathlib.Path(tmp) / f"{name}.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((stereo * 32767).astype("<i2").tobytes())
        subprocess.run(
            [
                "ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
                "-c:a", "libvorbis", "-q:a", "3", "-map_metadata", "-1",
                "-bitexact", str(OUT / f"{name}.ogg"),
            ],
            check=True,
        )
    print(f"wrote {OUT / (name + '.ogg')} ({LOOP:.1f} s loop, peak {peak})")


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    # Layers peak lower than the base loop (0.5): together they stay well
    # under full scale before the game's own music volume.
    write("layer_home", *echo(*render("home")), peak=0.35)
    write("layer_tension", *render("tension"), peak=0.3)
    write("layer_pulse", *render("pulse"), peak=0.3)


if __name__ == "__main__":
    main()
