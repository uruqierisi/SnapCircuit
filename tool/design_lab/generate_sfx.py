"""Synthesises the design-lab sound effects (original; D-053, refined D-054).

Every sound is generated from sine/noise primitives in this file, so the
output is original work owned by the project. Deterministic (fixed seed).

    python tool/design_lab/generate_sfx.py

Writes 16-bit mono 44.1 kHz WAV files to assets/audio/design_lab/.

Phase 5.4 refinements: loudness is balanced by RMS per sound family (not
peak), harsh buzzes are low-passed, rewards get a short synthetic room
tail, and four sounds were added (tap, invalid, failure, ui).
"""
import pathlib
import wave

import numpy as np

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio" / "design_lab"
RNG = np.random.default_rng(54)

# Target loudness (RMS, full scale = 1) by family: interface ticks sit low,
# circuit events in the middle, rewards on top. Peaks are capped at PEAK.
QUIET, MID, LOUD = 0.05, 0.09, 0.13
PEAK = 0.89


def t(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def env(n, attack=0.004, decay=6.0):
    x = np.arange(n) / RATE
    a = np.clip(x / attack, 0, 1)
    return a * np.exp(-decay * x)


def tone(freq, seconds, decay=8.0, attack=0.003, harmonics=(1.0,)):
    x = t(seconds)
    f = np.broadcast_to(freq, x.shape) if np.ndim(freq) else np.full(x.shape, freq)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    sig = sum(h * np.sin(phase * (i + 1)) for i, h in enumerate(harmonics))
    return sig * env(len(x), attack, decay)


def noise(seconds, decay=20.0, smooth=1):
    n = RNG.standard_normal(int(RATE * seconds))
    if smooth > 1:
        n = np.convolve(n, np.ones(smooth) / smooth, mode="same")
    return n * env(len(n), 0.001, decay)


def lowpass(x, cutoff):
    """One-pole low-pass: takes the fizz off buzzes and noise."""
    a = np.exp(-2 * np.pi * cutoff / RATE)
    out = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = (1 - a) * v + a * acc
        out[i] = acc
    return out


def room(x, seconds=0.35, mix_level=0.22):
    """A small synthetic room: a few decaying echoes, no samples used."""
    taps = ((0.023, 0.5), (0.041, 0.36), (0.067, 0.26), (0.097, 0.18))
    out = np.concatenate([x, np.zeros(int(RATE * seconds))])
    wet = np.zeros_like(out)
    for delay, gain in taps:
        d = int(delay * RATE)
        wet[d : d + len(x)] += x * gain
    return out + lowpass(wet, 3500) * mix_level


def mix(*parts):
    n = max(len(p) + int(at * RATE) for p, at in parts)
    out = np.zeros(n)
    for p, at in parts:
        s = int(at * RATE)
        out[s : s + len(p)] += p
    return out


def sweep(f0, f1, seconds):
    return np.geomspace(f0, f1, int(RATE * seconds))


def save(name, x, loudness):
    x = x - np.mean(x)
    rms = np.sqrt(np.mean(x**2)) + 1e-9
    x = x * (loudness / rms)
    peak = np.max(np.abs(x))
    if peak > PEAK:
        x = x * (PEAK / peak)
    fade = min(len(x), int(0.008 * RATE))
    x[-fade:] *= np.linspace(1, 0, fade)
    OUT.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def main():
    # Touch-down: a tiny soft tick, quieter than everything else.
    save("tap", lowpass(mix((tone(2400, 0.025, 160), 0), (noise(0.012, 300, 2) * 0.3, 0)), 6000), QUIET)
    # Tile rotation: a short airy swish.
    swish = mix((lowpass(noise(0.12, 26, 6), 4200) * 0.6, 0), (tone(sweep(700, 1150, 0.12), 0.12, 28) * 0.2, 0))
    save("rotate", swish, QUIET)
    # Magnetic snap: a tight click with a low body.
    save("snap", mix((noise(0.025, 170, 1), 0), (tone(1700, 0.05, 80, harmonics=(1, 0.3)), 0.002), (tone(240, 0.06, 60) * 0.6, 0)), MID)
    # Connection: a bright upward zap with a fifth on top.
    zap = tone(sweep(420, 1260, 0.18), 0.18, 9, harmonics=(1, 0.3, 0.12))
    save("connect", room(mix((zap, 0), (tone(1568, 0.22, 12) * 0.5, 0.06), (lowpass(noise(0.05, 60, 2), 5000) * 0.3, 0)), 0.2, 0.15), MID)
    # Disconnection: a short falling buzz, low-passed so it never rasps.
    save("disconnect", lowpass(tone(sweep(520, 170, 0.16), 0.16, 10, harmonics=(1, 0.45, 0.25, 0.15)), 2200), MID)
    # Junction: a tiny crackle.
    save("junction", mix((lowpass(noise(0.05, 70, 1), 7000) * 0.6, 0), (tone(2600, 0.05, 60) * 0.3, 0)), QUIET)
    # Device activation: a warm two-note ping in a small room.
    ping = mix((tone(880, 0.35, 7, harmonics=(1, 0.2)), 0), (tone(1320, 0.4, 6, harmonics=(1, 0.2)), 0.07))
    save("device_on", room(ping), MID)
    # Short circuit / wrong channel: a dull low buzz, filtered.
    save("wrong", lowpass(tone(150, 0.16, 12, harmonics=(1, 0.55, 0.35, 0.25)), 1400), MID)
    # Invalid tap (locked tile): a muted double knock, distinct from wrong.
    knock = tone(sweep(300, 220, 0.05), 0.05, 50, harmonics=(1, 0.4))
    save("invalid", lowpass(mix((knock, 0), (knock * 0.8, 0.07)), 2500), QUIET)
    # Booster selection: an upward shimmer.
    save("booster", room(mix(*[(tone(f, 0.25, 10) * 0.7, i * 0.035) for i, f in enumerate((784, 988, 1175, 1568))])), MID)
    # Level complete: a major arpeggio into a held chord, with room.
    notes = (523.25, 659.25, 783.99, 1046.5)
    arp = [(tone(f, 0.5, 5, harmonics=(1, 0.25, 0.1)), i * 0.09) for i, f in enumerate(notes)]
    chord = [(tone(f, 1.1, 2.6, harmonics=(1, 0.2)) * 0.5, 0.38) for f in notes]
    save("victory", room(mix(*arp, *chord), 0.5, 0.25), LOUD)
    # Out of moves: a gentle descending minor figure, never harsh.
    fall = [(tone(f, 0.45, 5, harmonics=(1, 0.2)), i * 0.16) for i, f in enumerate((587.33, 493.88, 392.0))]
    save("failure", room(lowpass(mix(*fall), 3000), 0.4, 0.2), MID)
    # Star: a bell chime.
    save("star", room(tone(1318.5, 0.5, 6, harmonics=(1, 0.0, 0.42, 0.0, 0.2)), 0.3, 0.18), MID)
    # Coin: a bright two-step energy ding.
    save("coin", mix((tone(1975, 0.08, 18), 0), (tone(2637, 0.28, 9), 0.06)), MID)
    # Heart loss: a low thump and a glassy crack.
    save("heart_loss", mix((tone(sweep(180, 70, 0.35), 0.35, 7), 0), (lowpass(noise(0.09, 45, 1), 6000) * 0.5, 0.12)), MID)
    # Retry: a rewind swoosh into a soft click.
    save("retry", mix((tone(sweep(1200, 400, 0.22), 0.22, 7) * 0.5, 0), (lowpass(noise(0.18, 14, 8), 4000) * 0.4, 0), (tone(1600, 0.05, 70), 0.2)), MID)
    # Interface button: a short rounded blip.
    save("ui", tone(sweep(900, 1250, 0.07), 0.07, 40, harmonics=(1, 0.15)), QUIET)


if __name__ == "__main__":
    main()
