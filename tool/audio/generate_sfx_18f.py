"""Synthesises the Phase 18F sounds (original work, deterministic).

Built only from the primitives of generate_sfx.py, RMS-normalised with a
peak limiter by save():

    python tool/audio/generate_sfx_18f.py

Connection tiers (brief section 7.3): a long run arriving at its end, a
multi-device power surge (an ascending major arpeggio with a soft burst)
and the completing move (a resolved chord with a low body). Intervals are
musical (C major family) so they sit with the identity voices.
"""
import numpy as np

from generate_sfx import LOUD, MID, lowpass, mix, noise, room, save, sweep, tone


def connect_long():
    # The far end of a long run lights: a soft second zap a fifth above
    # the classic connection, with a warm tail.
    zap = tone(sweep(587.33, 1174.66, 0.16), 0.16, 10, harmonics=(1, 0.3, 0.1))
    bell = tone(1567.98, 0.35, 7, harmonics=(1, 0.2)) * 0.35
    return room(lowpass(mix((zap, 0), (bell, 0.05)), 6000), 0.25, 0.16)


def power_surge():
    # Several devices at once: an ascending arpeggio (C E G C) over a
    # short filtered burst, never harsh.
    notes = (523.25, 659.25, 783.99, 1046.5)
    arp = [(tone(f, 0.5, 6, harmonics=(1, 0.3, 0.1)) * 0.45, i * 0.055) for i, f in enumerate(notes)]
    burst = lowpass(noise(0.18, 14, 3), 4200) * 0.25
    body = tone(sweep(130.81, 196, 0.3), 0.3, 6) * 0.35
    return room(mix((burst, 0), (body, 0), *arp), 0.4, 0.2)


def circuit_complete():
    # The completing move: a quick rising sweep resolving on a C major
    # chord with a low C body (the victory fanfare follows it).
    rise = tone(sweep(392, 1046.5, 0.14), 0.14, 6, harmonics=(1, 0.3)) * 0.5
    chord = [(tone(f, 0.9, 3.2, harmonics=(1, 0.25, 0.1)) * 0.3, 0.12 + i * 0.02) for i, f in enumerate((523.25, 659.25, 783.99, 1046.5))]
    low = tone(130.81, 0.8, 3.5, harmonics=(1, 0.4)) * 0.45
    return room(lowpass(mix((rise, 0), (low, 0.12), *chord), 7000), 0.5, 0.22)


def moment_perfect():
    # PERFECT CIRCUIT!: the gold signature, a bell fifth over a soft
    # shimmer, resolving up an octave.
    bell = [(tone(f, 1.0, 3.0, harmonics=(1, 0.5, 0.25, 0.12)) * 0.32, at) for f, at in ((783.99, 0), (1174.66, 0.07), (1567.98, 0.16))]
    shimmer = tone(3135.96, 0.8, 5) * 0.1
    return room(lowpass(mix(*bell, (shimmer, 0.1)), 8000), 0.6, 0.25)


def moment_overcharged():
    # OVERCHARGED!: an electric rising zap into a bright held major chord
    # with a crackle (filtered noise, never harsh).
    zap = tone(sweep(220, 1320, 0.3), 0.3, 3, harmonics=(1, 0.4, 0.2)) * 0.5
    crackle = lowpass(noise(0.4, 6, 2), 5000) * 0.22
    chord = [(tone(f, 1.0, 2.4, harmonics=(1, 0.3, 0.1)) * 0.28, 0.28 + i * 0.025) for i, f in enumerate((587.33, 739.99, 880.0, 1174.66))]
    return room(lowpass(mix((zap, 0), (crackle, 0.05), *chord), 7500), 0.6, 0.25)


def moment_accent():
    # Other moments: a quick bright two-note lift.
    return room(mix((tone(880, 0.35, 8, harmonics=(1, 0.3)) * 0.5, 0), (tone(1318.51, 0.45, 6, harmonics=(1, 0.25)) * 0.5, 0.07)), 0.35, 0.18)


def main():
    save("connect_long", connect_long(), MID)
    save("power_surge", power_surge(), LOUD)
    save("circuit_complete", circuit_complete(), LOUD)
    save("moment_perfect", moment_perfect(), LOUD)
    save("moment_overcharged", moment_overcharged(), LOUD)
    save("moment_accent", moment_accent(), MID)


if __name__ == "__main__":
    main()
