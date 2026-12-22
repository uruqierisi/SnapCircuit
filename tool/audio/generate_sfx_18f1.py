"""Phase 18F.1 softening of the sounds heard on every move (original work).

Brief section 13.1: the frequent interaction sounds should be less harsh,
with more physical body and controlled transients. This regenerates only
tap, rotate and snap (three variants each) and junction, from the
primitives of generate_sfx.py, at the same RMS families so the overall
mix balance does not move:

    python tool/audio/generate_sfx_18f1.py

Changes versus 18F: rounded attacks (5-8 ms instead of 1-3 ms), click
partials lowered (2.4 kHz -> 1.3-1.6 kHz), a short low-mid body (about
300 Hz, still reproduced by phone speakers) under each gesture, and gentler low-pass filters (about 3-4.5 kHz). Deterministic:
the noise comes from the seeded generator in generate_sfx.py.
"""
import numpy as np

from generate_sfx import MID, QUIET, RATE, lowpass, mix, noise, save, sweep, tone


def soft_start(x, ms):
    """Rounds the first [ms] of a sound (a raised-cosine fade-in)."""
    n = min(len(x), int(RATE * ms / 1000))
    x = x.copy()
    x[:n] *= 0.5 - 0.5 * np.cos(np.linspace(0, np.pi, n))
    return x


def tap(click, body, cutoff):
    # A fingertip on a ceramic tile: a short mid knock over a low thump.
    knock = tone(click, 0.03, 120, attack=0.004, harmonics=(1, 0.2))
    thump = tone(body, 0.045, 70, attack=0.005) * 0.5
    grain = lowpass(noise(0.012, 260, 3), 2500) * 0.15
    return soft_start(lowpass(mix((thump, 0), (knock, 0.001), (grain, 0)), cutoff), 5)


def rotate(f0, f1, cutoff):
    # A tile turning: a soft filtered swish with a small rising body.
    swish = lowpass(lowpass(noise(0.12, 24, 8), cutoff), cutoff) * 0.55
    whirr = tone(sweep(f0, f1, 0.12), 0.12, 26, attack=0.008) * 0.18
    body = tone(sweep(280, 340, 0.1), 0.1, 30, attack=0.008) * 0.25
    return soft_start(mix((swish, 0), (whirr, 0), (body, 0)), 8)


def snap(click, body):
    # The tile seating: a rounded click on a firm low body.
    x = mix(
        (lowpass(noise(0.022, 160, 2), 3000) * 0.6, 0),
        (tone(click, 0.045, 85, attack=0.003, harmonics=(1, 0.2)) * 0.8, 0.002),
        (tone(body, 0.07, 50, attack=0.004) * 0.7, 0),
    )
    return soft_start(lowpass(x, 4000), 4)


def junction():
    # Energy splitting at a branch: a short soft fizz with a mid ping.
    fizz = lowpass(lowpass(noise(0.05, 70, 2), 3500), 3500) * 0.6
    ping = tone(1800, 0.05, 60, attack=0.004) * 0.3
    return soft_start(mix((fizz, 0), (ping, 0)), 5)


def main():
    save("tap", tap(1450, 330, 4500), QUIET)
    save("tap_2", tap(1380, 315, 4200), QUIET)
    save("tap_3", tap(1560, 345, 4800), QUIET)
    save("rotate", rotate(600, 1000, 3200), QUIET)
    save("rotate_2", rotate(560, 940, 3000), QUIET)
    save("rotate_3", rotate(640, 1060, 3500), QUIET)
    save("snap", snap(1300, 300), MID)
    save("snap_2", snap(1240, 290), MID)
    save("snap_3", snap(1380, 310), MID)
    save("junction", junction(), QUIET)


if __name__ == "__main__":
    main()
