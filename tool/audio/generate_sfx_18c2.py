"""Synthesises the Phase 18C Part 2 sounds (original work).

Built only from the sine/noise primitives of generate_sfx.py (fixed seed,
deterministic). Loudness is RMS-normalised with a peak limiter by
generate_sfx.save, so nothing clips.

    python tool/audio/generate_sfx_18c2.py

Writes 16-bit mono 44.1 kHz WAV files to assets/audio/sfx/. Each sound is
timed to a visible beat (docs/PHASE18C_PART2_AUDIO.md).
"""
import numpy as np

from generate_sfx import LOUD, MID, QUIET, RATE, lowpass, mix, noise, room, save, sweep, tone


def victory_hard():
    # 0.95 s: a gold fanfare, a fourth higher and brassier than Normal.
    notes = (587.33, 739.99, 880.0, 1174.66)
    brass = mix(*[(tone(f, 0.55, 5, attack=0.012, harmonics=(1, 0.6, 0.35, 0.2)) * 0.6, i * 0.09) for i, f in enumerate(notes)])
    shimmer = tone(2349.3, 0.5, 6, harmonics=(1, 0.2)) * 0.25
    return room(lowpass(mix((brass, 0), (shimmer, 0.36)), 6000), 0.45, 0.24)


def victory_super_hard():
    # 1.2 s: a lightning crack, then a dark-to-bright violet arpeggio.
    crack = lowpass(noise(0.18, 25, 1), 7000) * 0.9
    rumble = lowpass(noise(0.9, 4, 8), 300) * 0.6
    notes = (440.0, 523.25, 659.25, 830.61, 1046.5)
    arp = mix(*[(tone(f, 0.6, 5, attack=0.01, harmonics=(1, 0.45, 0.25)) * 0.55, 0.12 + i * 0.08) for i, f in enumerate(notes)])
    return room(mix((crack, 0), (rumble, 0.02), (arp, 0)), 0.5, 0.26)


def moves_gain():
    # 0.55 s: energy zips up the gutter and charges the counter.
    zip_ = tone(sweep(300, 1600, 0.3), 0.3, 1.5, attack=0.01, harmonics=(1, 0.3))
    ping = mix((tone(1568.0, 0.25, 12), 0.3), (tone(2093.0, 0.25, 12) * 0.7, 0.34))
    return room(mix((zip_ * 0.7, 0), (ping, 0)), 0.2, 0.14)


def delivery_belt():
    # 0.9 s: the delivery machine's motor spins up and the belt clicks.
    n = int(0.9 * RATE)
    whir = tone(sweep(90, 180, 0.9), 0.9, 0.4, attack=0.08, harmonics=(1, 0.5, 0.3, 0.2)) * 0.5
    clicks = mix(*[(tone(1900, 0.02, 200, harmonics=(1, 0.3)) * 0.35, 0.12 + i * 0.11) for i in range(7)])
    body = mix((whir, 0), (clicks, 0))[:n]
    return lowpass(body, 4200)


def pylon_charge():
    # 1.0 s: energy climbing the pylon from base to top.
    rise = tone(sweep(110, 880, 1.0), 1.0, 0.3, attack=0.1, harmonics=(1, 0.4, 0.2))
    fizz = lowpass(noise(1.0, 1.2, 1), 6000) * 0.12 * np.linspace(0.2, 1, int(1.0 * RATE))
    return room(mix((rise, 0), (fizz, 0)), 0.2, 0.15)


def pylon_burst():
    # 0.8 s: the pylon releases the rewards.
    boom = tone(sweep(180, 60, 0.3), 0.3, 9, harmonics=(1, 0.5))
    sparkle = mix(*[(tone(f, 0.45, 8, harmonics=(1, 0.2)) * 0.45, 0.04 + i * 0.035) for i, f in enumerate((1318.5, 1760.0, 2217.5, 2637.0))])
    return room(mix((boom, 0), (lowpass(noise(0.3, 10, 4), 5000) * 0.4, 0), (sparkle, 0)), 0.45, 0.24)


def lab_switch():
    # 0.6 s: Ohmi throws the lab switch and power rushes in.
    thunk = mix((tone(sweep(300, 120, 0.06), 0.06, 50, harmonics=(1, 0.5)), 0), (noise(0.02, 150, 2) * 0.4, 0))
    surge = tone(sweep(200, 1200, 0.45), 0.45, 1.5, attack=0.03, harmonics=(1, 0.3, 0.15))
    return room(mix((thunk, 0), (surge * 0.6, 0.08)), 0.25, 0.16)


def lab_lamp():
    # 0.6 s: a warm filament buzz, then a soft glass ting.
    buzz = lowpass(tone(120, 0.5, 3, attack=0.05, harmonics=(1, 0.6, 0.4, 0.3)), 900) * 0.5
    return room(mix((buzz, 0), (tone(2637.0, 0.3, 10) * 0.4, 0.12)), 0.25, 0.16)


def lab_fan():
    # 1.1 s: blades spin up, the air rising in pitch.
    air = lowpass(noise(1.1, 0.8, 3), 2500)
    n = len(air)
    air = air * np.linspace(0.2, 1, n) * (1 + 0.35 * np.sin(2 * np.pi * np.cumsum(np.linspace(8, 30, n)) / RATE))
    hum = tone(sweep(80, 200, 1.1), 1.1, 0.5, attack=0.1, harmonics=(1, 0.4)) * 0.4
    return mix((air * 0.6, 0), (hum, 0))


def lab_generator():
    # 1.0 s: coils charge with a pulsing hum, then hold.
    n = int(1.0 * RATE)
    hum = tone(sweep(55, 110, 1.0), 1.0, 0.3, attack=0.1, harmonics=(1, 0.7, 0.5, 0.3))
    pulse = 0.65 + 0.35 * np.sin(2 * np.pi * 6 * np.arange(len(hum)) / RATE)
    zap = lowpass(noise(0.12, 30, 1), 7000) * 0.5
    return room(mix((hum * pulse, 0), (zap, 0.55))[:n + int(0.2 * RATE)], 0.2, 0.14)


def lab_robot():
    # 0.7 s: the robot wakes: servo whirr and two happy chirps.
    servo = tone(sweep(400, 700, 0.25), 0.25, 3, harmonics=(1, 0.5, 0.25)) * 0.4
    chirps = mix((tone(sweep(1200, 1800, 0.08), 0.08, 20), 0.3), (tone(sweep(1500, 2200, 0.1), 0.1, 18), 0.42))
    return room(mix((servo, 0), (chirps, 0)), 0.2, 0.14)


def main():
    save("victory_hard", victory_hard(), LOUD)
    save("victory_super_hard", victory_super_hard(), LOUD)
    save("moves_gain", moves_gain(), MID)
    save("delivery_belt", delivery_belt(), QUIET)
    save("pylon_charge", pylon_charge(), MID)
    save("pylon_burst", pylon_burst(), LOUD)
    save("lab_switch", lab_switch(), MID)
    save("lab_lamp", lab_lamp(), MID)
    save("lab_fan", lab_fan(), MID)
    save("lab_generator", lab_generator(), MID)
    save("lab_robot", lab_robot(), MID)


if __name__ == "__main__":
    main()
