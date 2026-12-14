"""Synthesises the optional background music loop (original; Phase 18.8).

Everything is generated here from sine primitives (no samples, no
third-party audio), so the output is original work owned by the project.
Deterministic: the same code always writes the same file.

    python tool/audio/generate_music.py

Writes assets/audio/music/lab_loop.ogg (stereo, 44.1 kHz, Ogg Vorbis via
ffmpeg). The loop is seamless: the piece is rendered twice and the second
pass is kept, so the echoes of the end ring into the start.

"Lab Loop": a calm, bright ambient bed for menus and play. 84 BPM,
16 bars, D major with a lifted fourth (Lydian colour): soft pads, a sub
bass, a glassy plucked arpeggio that enters after four bars and a quiet
bell every four bars. Mixed low so it never competes with the effects.
"""
from __future__ import annotations

import pathlib
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
BPM = 84
BEAT = 60 / BPM
BARS = 16
LOOP = BARS * 4 * BEAT
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio" / "music"

# Two bars per chord, MIDI notes (root position voicings, mid register).
CHORDS = [
    (50, [62, 66, 69, 73, 76]),  # Dmaj9
    (47, [59, 62, 66, 69, 73]),  # Bm9
    (43, [59, 62, 67, 69, 73]),  # Gmaj7(#11 colour via C#)
    (45, [57, 62, 64, 69, 71]),  # A6sus
    (50, [62, 66, 69, 73, 76]),  # Dmaj9
    (54, [61, 66, 69, 73, 76]),  # F#m11
    (43, [59, 62, 67, 71, 73]),  # Gmaj9
    (45, [57, 61, 64, 69, 71]),  # A6
]


def hz(midi: float) -> float:
    return 440.0 * 2 ** ((midi - 69) / 12)


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
    """One-pole low-pass, vectorised per block via an IIR recurrence."""
    a = np.exp(-2 * np.pi * cutoff / RATE)
    out = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        out[i] = acc
    return out


def adsr(n: int, attack: float, release: float) -> np.ndarray:
    x = np.arange(n) / RATE
    up = np.clip(x / attack, 0, 1)
    down = np.clip((n / RATE - x) / release, 0, 1)
    return np.sin(up * np.pi / 2) ** 2 * np.sin(down * np.pi / 2) ** 2


def pad(notes: list[int], seconds: float, detune: float) -> np.ndarray:
    x = np.arange(int(seconds * RATE)) / RATE
    sig = np.zeros_like(x)
    for m in notes:
        f = hz(m)
        for d in (-detune, 0.0, detune):
            ph = 2 * np.pi * f * (1 + d) * x
            sig += np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
    slow = 1 + 0.12 * np.sin(2 * np.pi * 0.11 * x)  # gentle swell
    return sig * slow * adsr(len(x), 1.2, 1.4) / (len(notes) * 3)


def tail(n: int, seconds: float = 0.12) -> np.ndarray:
    """Fades the last [seconds] of a one-shot to zero, so no note clicks."""
    k = min(n, int(seconds * RATE))
    out = np.ones(n)
    out[n - k :] = np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return out


def pluck(midi: int, seconds: float = 1.4) -> np.ndarray:
    x = np.arange(int(seconds * RATE)) / RATE
    f = hz(midi)
    body = (
        np.sin(2 * np.pi * f * x)
        + 0.35 * np.sin(2 * np.pi * 2 * f * x) * np.exp(-6 * x)
        + 0.12 * np.sin(2 * np.pi * 3.01 * f * x) * np.exp(-10 * x)
    )
    return body * np.clip(x / 0.006, 0, 1) * np.exp(-3.2 * x) * tail(len(x))


def bell(midi: int, seconds: float = 3.0) -> np.ndarray:
    x = np.arange(int(seconds * RATE)) / RATE
    f = hz(midi)
    partials = ((1.0, 1.0, 1.6), (2.76, 0.4, 2.8), (5.4, 0.18, 4.5))
    sig = sum(a * np.sin(2 * np.pi * f * r * x) * np.exp(-d * x) for r, a, d in partials)
    return sig * np.clip(x / 0.004, 0, 1) * tail(len(x), 0.3)


def bass(midi: int, seconds: float) -> np.ndarray:
    x = np.arange(int(seconds * RATE)) / RATE
    f = hz(midi - 12)
    sig = np.sin(2 * np.pi * f * x) + 0.2 * np.sin(4 * np.pi * f * x)
    return sig * np.clip(x / 0.02, 0, 1) * np.exp(-1.4 * x) * tail(len(x), 0.25)


def place(track: np.ndarray, sound: np.ndarray, at: float, gain: float) -> None:
    """Adds [sound] at [at] seconds into a two-loop-long [track]."""
    s = int(at * RATE)
    end = min(len(track), s + len(sound))
    track[s:end] += sound[: end - s] * gain


def render() -> tuple[np.ndarray, np.ndarray]:
    n = int(2 * LOOP * RATE) + RATE * 4
    left = np.zeros(n)
    right = np.zeros(n)
    bar = 4 * BEAT
    for rep in range(2):
        base = rep * LOOP
        for i, (root, notes) in enumerate(CHORDS):
            start = base + i * 2 * bar
            length = 2 * bar + 1.2  # overlap into the next chord
            place(left, pad(notes, length, 0.0021), start, 0.55)
            place(right, pad(notes, length, 0.0029), start, 0.55)
            for b in (0, 2, 4, 6):
                place(left, bass(root, 1.6), start + b * BEAT, 0.42)
                place(right, bass(root, 1.6), start + b * BEAT, 0.42)
            if i >= 2:  # the arpeggio enters after four bars
                tones = sorted(notes)[1:] + [notes[1] + 12]
                for k in range(16):  # eighth notes over two bars
                    m = tones[(k * 3) % len(tones)] + 12
                    g = 0.16 if k % 4 == 0 else 0.1
                    pan = 0.3 + 0.4 * ((k * 5) % 7) / 6
                    s = pluck(m)
                    place(left, s, start + k * BEAT / 2, g * (1 - pan))
                    place(right, s, start + k * BEAT / 2, g * pan)
            if i % 2 == 0:
                b = bell(notes[-1] + 12)
                place(left, b, start + 3 * BEAT, 0.09)
                place(right, b, start + 3.02 * BEAT, 0.08)
    return left, right


def echo(left: np.ndarray, right: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Dotted-eighth ping-pong echo plus a short diffuse tail."""
    d = int(0.75 * BEAT * RATE)
    wl, wr = np.zeros_like(left), np.zeros_like(right)
    src_l, src_r = left.copy(), right.copy()
    gain = 0.32
    for k in range(1, 7):
        shift = d * k
        a, b = (src_r, src_l) if k % 2 else (src_l, src_r)
        wl[shift:] += a[:-shift] * gain**k
        wr[shift:] += b[:-shift] * gain**k
    for delay, g in ((0.031, 0.3), (0.053, 0.24), (0.079, 0.18), (0.113, 0.12)):
        s = int(delay * RATE)
        wl[s:] += right[:-s] * g
        wr[s:] += left[:-s] * g
    return left + lowpass(wl, 4200) * 0.6, right + lowpass(wr, 4200) * 0.6


def main() -> None:
    left, right = echo(*render())
    # Keep the second pass: its start already carries the first pass's tails.
    a, b = int(LOOP * RATE), int(2 * LOOP * RATE)
    stereo = np.stack([left[a:b], right[a:b]], axis=1)
    stereo -= stereo.mean(axis=0)
    stereo *= 0.5 / np.max(np.abs(stereo))  # peak −6 dBFS: headroom for effects
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = pathlib.Path(tmp) / "lab_loop.wav"
        with wave.open(str(wav), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes((stereo * 32767).astype("<i2").tobytes())
        subprocess.run(
            [
                "ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
                "-c:a", "libvorbis", "-q:a", "4", "-map_metadata", "-1",
                "-bitexact", str(OUT / "lab_loop.ogg"),
            ],
            check=True,
        )
    print(f"wrote {OUT / 'lab_loop.ogg'} ({LOOP:.1f} s loop)")


if __name__ == "__main__":
    main()
