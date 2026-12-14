"""Synthesises the design-lab sound effects (original; D-053, refined D-054).

Every sound is generated from sine/noise primitives in this file, so the
output is original work owned by the project. Deterministic (fixed seed).

    python tool/audio/generate_sfx.py

Writes 16-bit mono 44.1 kHz WAV files to assets/audio/sfx/.

Phase 5.4 refinements: loudness is balanced by RMS per sound family (not
peak), harsh buzzes are low-passed, rewards get a short synthetic room
tail, and four sounds were added (tap, invalid, failure, ui).
"""
import pathlib
import wave

import numpy as np

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets" / "audio" / "sfx"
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


def device_voices():
    """Phase 17 (D-072): one short original voice per expansion device,
    played when it is collected and when its album card opens. Grouped by
    receiver family so each still sounds like its kind."""
    def servo(f0, f1, n, gap):
        whirr = lowpass(tone(sweep(f0, f1, 0.09), 0.09, 14, harmonics=(1, 0.5, 0.3)), 3200)
        return mix(*[(whirr, i * gap) for i in range(n)])

    def charge(f0, f1, secs, top):
        hum = tone(sweep(f0, f1, secs), secs, 2.5, attack=0.05, harmonics=(1, 0.35, 0.15))
        return room(mix((hum, 0), (tone(top, 0.3, 9, harmonics=(1, 0.2)) * 0.6, secs - 0.05)), 0.3, 0.18)

    def spin(f0, f1, secs, grit):
        body = tone(sweep(f0, f1, secs), secs, 3, attack=0.04, harmonics=(1, 0.6, 0.4, 0.2))
        air = lowpass(noise(secs, 4, 4), 2500) * grit
        return lowpass(mix((body, 0), (air, 0)), 3500)

    def glow(freqs, secs, zap):
        bells = [(tone(f, secs, 5, harmonics=(1, 0, 0.3)) * 0.6, i * 0.05) for i, f in enumerate(freqs)]
        crack = lowpass(noise(0.08, 40, 1), 7000) * zap
        return room(mix(*bells, (crack, 0)), 0.35, 0.2)

    voices = {
        # Battery family: charge-ups.
        "charging_station": charge(180, 520, 0.35, 1046.5),
        "capacitor_bank": mix(*[(tone(400 + 160 * i, 0.08, 30, harmonics=(1, 0.3)), i * 0.06) for i in range(5)]),
        "satellite": room(mix((tone(1760, 0.12, 20), 0), (tone(1760, 0.12, 20) * 0.6, 0.18), (tone(2349, 0.2, 12) * 0.5, 0.36)), 0.4, 0.25),
        "fusion_reactor": charge(70, 300, 0.5, 784),
        "infinity_core": room(mix(*[(tone(f, 0.6, 3.5, harmonics=(1, 0.25)) * 0.5, i * 0.07) for i, f in enumerate((523.25, 783.99, 1046.5, 1567.98))]), 0.5, 0.25),
        # Fan family: spin-ups.
        "electric_motor": spin(90, 360, 0.45, 0.3),
        "mining_drill": spin(60, 180, 0.4, 0.9),
        "wind_turbine": lowpass(mix((noise(0.6, 3, 12) * 0.8, 0), (tone(sweep(110, 160, 0.6), 0.6, 3) * 0.4, 0)), 1800),
        "maglev_gyro": tone(sweep(300, 1400, 0.5), 0.5, 3, attack=0.05, harmonics=(1, 0.1)),
        "plasma_turbine": mix((spin(120, 480, 0.4, 0.5), 0), (lowpass(noise(0.1, 30, 1), 6000) * 0.4, 0.35)),
        # Robot family: servo chirps.
        "helper_drone": mix((servo(900, 1300, 2, 0.11), 0), (tone(sweep(1400, 2000, 0.1), 0.1, 20) * 0.5, 0.25)),
        "robot_arm": servo(320, 520, 3, 0.12),
        "solar_rover": mix((servo(260, 340, 2, 0.14), 0), (tone(1318.5, 0.25, 9) * 0.5, 0.3)),
        "maintenance_mech": mix((tone(sweep(150, 90, 0.12), 0.12, 20) * 0.9, 0), (servo(220, 300, 2, 0.1), 0.12)),
        "star_shuttle": mix((lowpass(noise(0.55, 3.5, 6), 1600), 0), (tone(sweep(200, 900, 0.5), 0.5, 4) * 0.4, 0.05)),
        # Lamp family: glows and sparks.
        "holo_sign": mix(*[(tone(1200, 0.04, 60) * 0.7, i * 0.07) for i in range(3)], (glow((880, 1318.5), 0.35, 0.0), 0.2)),
        "tesla_coil": mix((lowpass(noise(0.3, 9, 1), 5000), 0), (tone(sweep(800, 2000, 0.3), 0.3, 8) * 0.25, 0)),
        "plasma_globe": glow((659.25, 987.77, 1318.5), 0.5, 0.3),
        "quantum_computer": mix(*[(tone(f, 0.05, 50), i * 0.045) for i, f in enumerate((1568, 2093, 1760, 2349, 1976, 2637))]),
        "laser_emitter": tone(sweep(2600, 700, 0.25), 0.25, 9, harmonics=(1, 0.2)),
    }
    for name, x in voices.items():
        save(f"dev_{name}", x, MID)


if __name__ == "__main__":
    import sys

    if "--devices-only" in sys.argv:
        device_voices()
    else:
        main()
        device_voices()
