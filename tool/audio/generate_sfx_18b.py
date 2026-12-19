"""Synthesises the Phase 18B reward-machine sounds (original work).

Built only from the sine/noise primitives of generate_sfx.py, with a fixed
seed, so the output is deterministic and owned by the project.

    python tool/audio/generate_sfx_18b.py

Writes 16-bit mono 44.1 kHz WAV files to assets/audio/sfx/. Each sound is
timed to a visible beat of the Power Spin, the crate opening, the store
purchase or the reward reveal (docs/PHASE18B_REPORT.md, audio manifest).
"""
import numpy as np

from generate_sfx import LOUD, MID, QUIET, lowpass, mix, noise, room, save, sweep, tone


def wheel_charge():
    # 0.45 s: the reactor winds up before the wheel moves (anticipation).
    rise = tone(sweep(160, 640, 0.45), 0.45, 1.2, attack=0.05, harmonics=(1, 0.35, 0.15))
    hum = lowpass(noise(0.45, 2.5, 4), 1800) * 0.25
    return room(lowpass(mix((rise, 0), (hum, 0)), 3200), 0.15, 0.12)


def wheel_tick():
    # 35 ms: the pointer clamp hits one spoke; quiet so fast runs stay soft.
    click = mix((tone(2100, 0.03, 140, harmonics=(1, 0.3)), 0), (noise(0.012, 280, 1) * 0.35, 0))
    return lowpass(mix((click, 0), (tone(420, 0.035, 90) * 0.4, 0)), 6500)


def wheel_land():
    # 0.6 s: the clamp settles, then the winning segment lights.
    clunk = mix((tone(sweep(260, 150, 0.08), 0.08, 40, harmonics=(1, 0.5)), 0), (lowpass(noise(0.04, 90, 2), 3000) * 0.4, 0))
    shine = mix(*[(tone(f, 0.4, 7, harmonics=(1, 0.2)) * 0.55, 0.09 + i * 0.05) for i, f in enumerate((1046.5, 1318.5, 1568.0))])
    return room(mix((clunk, 0), (shine, 0)), 0.3, 0.18)


def crate_land():
    # 0.25 s: a weighted crate touching down.
    thud = tone(sweep(120, 55, 0.22), 0.22, 14, harmonics=(1, 0.4))
    return lowpass(mix((thud, 0), (lowpass(noise(0.06, 60, 3), 1500) * 0.5, 0)), 1800)


def crate_charge():
    # 0.7 s: electricity runs through the seams, rising to the unlock.
    rise = tone(sweep(220, 880, 0.7), 0.7, 0.6, attack=0.08, harmonics=(1, 0.3, 0.2))
    crackle = lowpass(noise(0.7, 1.5, 1), 5000) * 0.18 * np.linspace(0.3, 1, int(0.7 * 44100))
    return room(mix((rise, 0), (crackle, 0)), 0.15, 0.12)


def lock_release():
    # 0.2 s: two mechanical latches snap open.
    latch = mix((noise(0.02, 200, 1), 0), (tone(1500, 0.04, 90, harmonics=(1, 0.4)), 0.003), (tone(300, 0.06, 50) * 0.5, 0))
    return mix((latch, 0), (latch * 0.85, 0.09))


def crate_open():
    # 0.9 s: the lid lifts and a controlled burst of energy escapes.
    whoosh = lowpass(noise(0.5, 6, 6), 4500) * 0.5
    burst = mix(*[(tone(f, 0.7, 4.5, harmonics=(1, 0.25, 0.1)) * 0.6, 0.06 + i * 0.04) for i, f in enumerate((523.25, 783.99, 1046.5, 1568.0))])
    return room(mix((whoosh, 0), (burst, 0)), 0.4, 0.22)


def reward_reveal():
    # 0.5 s: one item rises out of the machine.
    lift = tone(sweep(660, 1320, 0.16), 0.16, 10, harmonics=(1, 0.2))
    bell = tone(1760, 0.4, 7, harmonics=(1, 0.0, 0.35))
    return room(mix((lift, 0), (bell * 0.6, 0.1)), 0.25, 0.16)


def purchase():
    # 0.45 s: confirmation thunk and a bright register chime.
    thunk = mix((tone(sweep(340, 200, 0.07), 0.07, 40, harmonics=(1, 0.4)), 0), (noise(0.02, 160, 2) * 0.3, 0))
    chime = mix((tone(1318.5, 0.3, 9), 0.06), (tone(1975.5, 0.32, 8) * 0.7, 0.11))
    return room(mix((thunk, 0), (chime, 0)), 0.2, 0.14)


def collect():
    # 0.35 s: items arrive at their counters.
    return room(mix(*[(tone(f, 0.12, 22) * 0.7, i * 0.045) for i, f in enumerate((1568.0, 2093.0, 2637.0))]), 0.2, 0.12)


def main():
    save("wheel_charge", wheel_charge(), MID)
    save("wheel_tick", wheel_tick(), QUIET)
    save("wheel_land", wheel_land(), LOUD)
    save("crate_land", crate_land(), MID)
    save("crate_charge", crate_charge(), MID)
    save("lock_release", lock_release(), MID)
    save("crate_open", crate_open(), LOUD)
    save("reward_reveal", reward_reveal(), MID)
    save("purchase", purchase(), MID)
    save("collect", collect(), MID)


if __name__ == "__main__":
    main()
