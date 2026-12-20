"""Synthesises the Phase 18E sounds (original work).

Built only from the primitives of generate_sfx.py (fixed seed,
deterministic), RMS-normalised with a peak limiter by save():

    python tool/audio/generate_sfx_18e.py

Energy identities: eight subtle variants of the connection zap, at the
same loudness family as `connect` (MID), so the mix does not change; only
the colour of the sound does. POWER CHARGE: the chamber filling, the
milestone light and the fully charged generator.
"""
import numpy as np

from generate_sfx import LOUD, MID, lowpass, mix, noise, room, save, sweep, tone


def _zap(f0, f1, seconds=0.18, decay=9, harmonics=(1, 0.3, 0.12)):
    return tone(sweep(f0, f1, seconds), seconds, decay, harmonics=harmonics)


def connect_blue():
    # Crisp: the classic zap with a short bright click on top.
    click = lowpass(noise(0.02, 200, 1), 9000) * 0.35
    return room(mix((_zap(440, 1320, 0.15, 11), 0), (tone(1760, 0.14, 18) * 0.45, 0.05), (click, 0)), 0.18, 0.12)


def connect_orange():
    # Warm: a lower sweep, rounder top, a little more room.
    return room(lowpass(mix((_zap(330, 990, 0.2, 8, (1, 0.45, 0.2)), 0), (tone(1174.66, 0.25, 10) * 0.4, 0.07)), 3400), 0.25, 0.18)


def connect_green():
    # Smooth: pure sines, softer attack, no noise.
    return room(mix((tone(sweep(392, 1176, 0.2), 0.2, 7, attack=0.012), 0), (tone(1568, 0.25, 9, attack=0.01) * 0.35, 0.08)), 0.2, 0.14)


def connect_purple():
    # Resonance: the zap rings into a held fifth.
    ring = mix((tone(1046.5, 0.4, 5, harmonics=(1, 0.15)) * 0.35, 0), (tone(1567.98, 0.4, 5) * 0.25, 0.02))
    return room(mix((_zap(400, 1200), 0), (ring, 0.08)), 0.3, 0.2)


def connect_red():
    # Deeper: a low sweep with a sub body (never a buzz: no error timbre).
    sub = tone(sweep(110, 165, 0.22), 0.22, 9) * 0.55
    return room(lowpass(mix((_zap(220, 660, 0.2, 8, (1, 0.4, 0.15)), 0), (sub, 0), (tone(880, 0.2, 12) * 0.3, 0.07)), 3000), 0.2, 0.14)


def connect_cyan():
    # Shimmer: the zap with a fast tremolo glint above it.
    glint = tone(3135.96, 0.3, 8) * 0.22
    t = np.arange(len(glint)) / 44100
    glint = glint * (0.6 + 0.4 * np.sin(2 * np.pi * 22 * t))
    return room(mix((_zap(480, 1440, 0.16, 10), 0), (glint, 0.05)), 0.22, 0.16)


def connect_gold():
    # Harmonic chime: bell partials over a soft zap (no coin jingle).
    bell = tone(1318.51, 0.5, 6, harmonics=(1, 0.5, 0.25, 0.12)) * 0.4
    return room(mix((_zap(440, 1100, 0.14, 12), 0), (bell, 0.05), (tone(3640, 0.3, 10) * 0.08, 0.05)), 0.28, 0.18)


def connect_pink():
    # Sweep: a quick rise that bends up again at the top.
    up = tone(np.concatenate([sweep(600, 1500, 0.12), sweep(1500, 1900, 0.08)]), 0.2, 8, harmonics=(1, 0.3))
    return room(mix((up, 0), (tone(2349.32, 0.2, 12) * 0.3, 0.1)), 0.2, 0.15)


def charge_fill():
    # 1.1 s: a rising electric hum as a chamber fills, with bubbles.
    hum = tone(sweep(150, 450, 1.1), 1.1, 1.5, attack=0.15, harmonics=(1, 0.5, 0.25)) * 0.6
    fizz = lowpass(noise(1.1, 2.5, 3), 6000) * 0.18
    return room(lowpass(mix((hum, 0), (fizz, 0)), 4000), 0.3, 0.18)


def charge_milestone():
    # A milestone lights: a bright three-note chime.
    notes = (1046.5, 1318.51, 1567.98)
    return room(mix(*[(tone(f, 0.45, 6, harmonics=(1, 0.25)) * 0.6, i * 0.06) for i, f in enumerate(notes)]), 0.35, 0.2)


def charge_complete():
    # 1.6 s: the generator fully charged: a swell, a burst, a held chord.
    swell = tone(sweep(110, 220, 0.4), 0.4, 0.8, attack=0.3, harmonics=(1, 0.5)) * 0.5
    burst = lowpass(noise(0.3, 10, 4), 5000) * 0.4
    notes = (523.25, 659.25, 783.99, 1046.5)
    chord = [(tone(f, 1.1, 2.4, harmonics=(1, 0.2)) * 0.3, 0.38 + i * 0.04) for i, f in enumerate(notes)]
    return room(lowpass(mix((swell, 0), (burst, 0.35), *chord), 7000), 0.5, 0.24)


def main():
    for name in ("blue", "orange", "green", "purple", "red", "cyan", "gold", "pink"):
        save(f"connect_{name}", globals()[f"connect_{name}"](), MID)
    save("charge_fill", charge_fill(), MID)
    save("charge_milestone", charge_milestone(), MID)
    save("charge_complete", charge_complete(), LOUD)


if __name__ == "__main__":
    main()
