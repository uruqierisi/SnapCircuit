# Phase 18F.1 — Sound 2.1 (§13, §12.3)

Measurements are offline: the shipped WAV assets mixed with the app's
real per-voice volume (0.8, plus the 18F.1 trims) on the real victory
timeline. They are **runtime-mix simulations, not device recordings**;
phone-speaker behaviour is on the owner checklist. Tool:
`build/phase18f1/tools/render_mix_clips.py`; clips, listening copies
(loudness-normalised to −16 LUFS, −1.5 dBTP) and `loudness.json` in
`build/evidence/phase18f1/audio/clips/`.

## 13.1 Interaction sounds

`tool/audio/generate_sfx_18f1.py` regenerates tap, rotate and snap (three
variants each) and junction at the same RMS families.

| Sound | Energy > 5 kHz before → after | Attack (10–90 %) before → after | Phone-speaker RMS (400 Hz HP) before → after |
|---|---|---|---|
| tap ×3 | 1.1–1.5 % → 0.0 % | 1.8–2.7 → 2.5–3.9 ms | −26.1 → −27.8 dB |
| rotate ×3 | 2.1–2.8 % → 0.1 % | 1.5–4.1 → 5.7–9.4 ms | −26.4…−26.8 → −28.4…−28.9 dB |
| snap ×3 | 8.4–9.5 % → 0.1–0.2 % | 1.0–5.0 → 3.5–3.7 ms | −22.5…−22.8 → −24.5…−24.8 dB |
| junction | 21.9 % → 3.7 % | 1.8 → 4.2 ms | −26.9 → −26.4 dB |

The frequent sounds are about 2 dB softer on a phone speaker, with the
fizz removed and a short ~300 Hz body (reproduced by phone speakers).

## 13.2 Victory and 12.3 multi-device layering

- The moment sting moved from 0.40 to 0.45 of the 2.4 s sequence, so it
  starts 101 ms after the third star chime instead of 19 ms before it
  (`SigMomentTimeline.momentStart`; test `victory_mix_test`).
- Per-voice trims at load (`AudioplayersVoice.trim`): completing chord
  0.7, fanfares 0.8, moment stings 0.7–0.8, stars 0.85, power surge 0.75,
  device activations 0.85. Every other sound is unchanged.
- The voice cap (6) and per-sound retrigger gaps are unchanged.

| Mix (simulated) | Integrated LUFS before → after | True peak before → after |
|---|---|---|
| Rotation (8 moves) | −27.9 → −28.7 | −6.7 → −8.0 dBTP |
| Connection | −22.5 → −22.7 | −6.9 → −8.5 dBTP |
| Multi-device | −15.3 → −17.5 | −1.4 → −3.4 dBTP |
| Victory (PERFECT) | −14.6 → −16.0 | −1.0 → −2.7 dBTP |
| Victory (OVERCHARGED) | −14.9 → −16.5 | −2.2 → −3.9 dBTP |

No clipped samples before or after. The runtime mix itself changed (asset
regeneration, timeline and trims), not only the showcase.

## 13.3 Music

Unchanged from Phase 18F (F-13): layers started together, re-synced on
resume, crossfaded only, never restarted between levels; victory ducks to
35 %. The mute and music settings persist (`preferences_controller_test`).
A Home → gameplay music clip was not re-rendered (no change).
