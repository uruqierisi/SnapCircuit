"""Synthesises the Phase 18D sounds (original work).

Built only from the primitives of generate_sfx.py (fixed seed,
deterministic), RMS-normalised with a peak limiter by save():

    python tool/audio/generate_sfx_18d.py

Chained device notes share device_on's warm timbre a step higher each, so
several devices in one move climb instead of stacking. The low-moves cues
are soft and low-passed (no sharp beeps). Sector and world completion are
the two largest milestone sounds after the victories.
"""
import wave

import numpy as np

from generate_sfx import LOUD, MID, OUT, QUIET, lowpass, mix, noise, room, save, sweep, tone


def _ping(low, high):
    return room(lowpass(mix((tone(low, 0.35, 7, harmonics=(1, 0.2)), 0), (tone(high, 0.4, 6, harmonics=(1, 0.2)), 0.07)), 5000))


def device_chain():
    # The second device of one move: device_on (880/1320) a major third up.
    return _ping(1108.73, 1661.22)


def device_chain_high():
    # Third and later devices: a fifth up, with a faint sparkle on top.
    return mix((_ping(1318.51, 1975.53), 0), (tone(2637.0, 0.25, 12) * 0.18, 0.1))


def moves_low():
    # 3 or 2 moves left: a soft wooden tock, low-passed and quiet.
    body = mix((tone(660, 0.12, 30, harmonics=(1, 0.35)), 0), (tone(330, 0.14, 26) * 0.6, 0))
    return lowpass(body, 2400)


def moves_last():
    # The last move: a gentle two-note fall, never an alarm.
    fall = mix((tone(783.99, 0.18, 14, harmonics=(1, 0.25)), 0), (tone(587.33, 0.3, 9, harmonics=(1, 0.25)), 0.12))
    return room(lowpass(fall, 3000), 0.2, 0.14)


def sector_complete():
    # 1.3 s: the module locks (a mechanical clunk), then a rising major
    # arpeggio settles on a held chord with a short shimmer.
    clunk = mix((tone(sweep(260, 110, 0.08), 0.08, 40, harmonics=(1, 0.5)), 0), (lowpass(noise(0.03, 120, 2), 4000) * 0.5, 0))
    notes = (392.0, 523.25, 659.25, 783.99)
    arp = [(tone(f, 0.5, 5, attack=0.008, harmonics=(1, 0.3, 0.12)) * 0.6, 0.1 + i * 0.075) for i, f in enumerate(notes)]
    chord = [(tone(f, 0.9, 3, harmonics=(1, 0.2)) * 0.32, 0.4) for f in notes]
    shimmer = tone(2093.0, 0.4, 8, harmonics=(1, 0.2)) * 0.18
    return room(lowpass(mix((clunk, 0), *arp, *chord, (shimmer, 0.42)), 6500), 0.45, 0.24)


def world_complete():
    # 2.2 s: a low reactor swell, a burst, then a wide major chord that
    # rings out with a slow sparkle.
    swell = tone(sweep(55, 110, 0.55), 0.55, 0.6, attack=0.4, harmonics=(1, 0.6, 0.3)) * 0.55
    burst = mix((tone(sweep(200, 70, 0.3), 0.3, 9, harmonics=(1, 0.5)), 0), (lowpass(noise(0.35, 9, 4), 5000) * 0.45, 0))
    notes = (261.63, 392.0, 523.25, 659.25, 783.99, 1046.5)
    arp = [(tone(f, 0.6, 4, attack=0.01, harmonics=(1, 0.35, 0.15)) * 0.5, 0.55 + i * 0.06) for i, f in enumerate(notes)]
    chord = [(tone(f, 1.4, 1.9, harmonics=(1, 0.2)) * 0.28, 0.9) for f in notes]
    sparkle = [(tone(f, 0.35, 9) * 0.16, 1.0 + i * 0.09) for i, f in enumerate((1568.0, 2093.0, 2637.0, 3136.0))]
    return room(lowpass(mix((swell, 0), (burst, 0.5), *arp, *chord, *sparkle), 7000), 0.6, 0.26)


def soften(name, cutoff, loudness):
    """Phase 18D mix pass: the snap and junction ticks play on almost
    every move; a gentler top end keeps them crisp without sharpness.
    Run generate_sfx.py first: this filters its snap and junction once."""
    with wave.open(str(OUT / f"{name}.wav")) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), dtype="<i2").astype(float) / 32767
    save(name, lowpass(x, cutoff), loudness)


def main():
    save("device_chain", device_chain(), MID)
    save("device_chain_high", device_chain_high(), MID)
    save("moves_low", moves_low(), QUIET)
    save("moves_last", moves_last(), QUIET)
    save("sector_complete", sector_complete(), LOUD)
    save("world_complete", world_complete(), LOUD)
    soften("snap", 5000, MID)
    soften("junction", 5000, QUIET)


if __name__ == "__main__":
    main()
