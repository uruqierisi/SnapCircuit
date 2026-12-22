# Phase 18F — Audio audit and changes (brief §14)

All audio is original, synthesised by `tool/audio/*.py` from sine and noise
primitives (no samples, no third-party or AI audio, no commercial music).
Every file is listed in `docs/ASSET_INVENTORY.md`. Measurements below are
taken from the shipped files (`build/phase18f/work/audio_levels.txt`,
ffmpeg `ebur128`), not estimated.

## 1. Audit of the existing audio (AUDIO-001)

| Finding (before 18F) | Change |
|---|---|
| Tap, rotate and snap, heard on every move, were single files: identical repetition over hundreds of moves | Three timbral versions each, played in a fixed rotation (§3) |
| One music loop for everything; Home and a Super Hard last move sounded the same | Adaptive layers (§4) |
| No sound for a growing streak or a world object switching on | `streak_step`, `world_light` |
| Level loudness tiers already consistent: quiet tier (tap, rotate, junction, low moves) RMS −26 dBFS; mid tier (snap, connect, device, booster, coin) −20.9; loud tier (victories, surge, moments, sector/world) −17.7…−18.4 | Kept; the new files follow the tiers |
| Peaks ≤ −1.0 dBFS on every file (limiter in `save()`), effects player volume 0.8 | Kept: no clipping |
| Engineering: one preloaded voice per sound, retrigger gaps (45 ms on move sounds), a 6-voice cap, coalescing of a sound still starting, sound/haptics switches | Kept; variants are preloaded at warm-up like the rest |

## 2. Inventory of key cues (AUDIO-002/003)

| Moment | File(s) | Length | Peak / RMS (dBFS) |
|---|---|---|---|
| Tile press | `tap`, `tap_2`, `tap_3` | 0.02 s | −14.0…−15.0 / −26.0 |
| Rotation | `rotate`, `rotate_2`, `rotate_3` | 0.12 s | −10.2…−12.0 / −26.0 |
| Snap | `snap`, `snap_2`, `snap_3` | 0.06 s | −5.0…−5.6 / −20.9 |
| Connection (8 identity voices, 18E) | `connect`, `connect_<colour>` | 0.48 s | −6.7 / −20.9 |
| Long connection | `connect_long` | 0.65 s | −6.8 / −20.9 |
| Junction | `junction` | 0.05 s | −11.0 / −26.0 |
| Device activation | `device_on`, `device_chain(_high)` | 0.82 s | −5.7 / −20.9 |
| Multi-device surge | `power_surge` | 1.06 s | −2.3 / −17.7 |
| Discharge / disconnect | `disconnect` | 0.16 s | −11.5 / −20.9 |
| Low moves / last move | `moves_low`, `moves_last` | 0.14 / 0.62 s | −12.5 / −26.0 |
| Booster | `booster` | 0.70 s | −5.3 / −20.9 |
| Star impact / coin | `star`, `coin` | 0.80 / 0.34 s | −8.9 / −9.4, −20.9 |
| Completing move | `circuit_complete` | 1.58 s | −1.0 / −18.2 |
| Victory (normal / Hard / Super Hard) | `victory`, `victory_hard`, `victory_super_hard` | 1.3–2.0 s | −2.0…−2.5 / −17.7 |
| PERFECT / OVERCHARGED / other moments | `moment_perfect`, `moment_overcharged`, `moment_accent` | 0.9–2.0 s | −1.0…−5.4 |
| Streak cell fills (new) | `streak_step` | 0.72 s | −6.7 / −20.9 |
| World object switches on (new) | `world_light` | 1.53 s | −5.3 / −20.9 |
| Heart loss / failure | `heart_loss`, `failure` | 0.35 / 1.17 s | −9.3 / −8.2, −20.9 |
| Sector / world restored | `sector_complete`, `world_complete` | 1.75 / 2.90 s | −2.9 / −1.0 |

CLUTCH uses `moment_accent`; the level-21 energy discovery uses
`moment_accent` too.

## 3. Variation without randomness (AUDIO-005)

`SigSound.variants` (3 for tap, rotate and snap); `SigFeedbackLive` plays
`file`, `file_2`, `file_3`, `file`, … per sound. The versions differ in click
frequency (±5 %), body and filter, not in pitch transposition, at identical
RMS (measured). No random pitch is used anywhere. Tests:
`sig_feedback_live_test` (rotation order, one load per file),
`signature_sound_test` (every version on disk).

## 4. Adaptive music (AUDIO-006/007/008)

Four loops of exactly 45.714 s (32 bars at 84 BPM), started together:

| Layer | Content | Integrated loudness | Peak |
|---|---|---|---|
| `lab_loop` (base) | Lab Loop bed (18.8) | −18.8 LUFS | −6.0 dBFS |
| `layer_home` | warm slow lead melody with echo | −15.1 LUFS | −8.9 dBFS |
| `layer_tension` | low root-and-fifth drone, slow tremolo, quiet shimmer | −19.7 LUFS | −10.3 dBFS |
| `layer_pulse` | restrained heartbeat and off-beat ticks | −22.1 LUFS | −10.2 dBFS |

Scenes (`MusicScene.gainOf`): Home = base + home × 0.55; play = base;
Hard/Super Hard + tension × 0.75; Ohmi worried about moves + pulse × 0.7;
victory ducks everything to 0.35. Measured mixes: play −18.8 LUFS, Home
−16.7, Hard with low moves −16.4 — about 2 dB apart, so changes are felt,
not heard as jumps. The home gain was lowered from 0.9 after measurement
(it made Home 4.6 dB louder than play).

Engineering (`LayeredMusic`):

- one `AudioPlayer` per layer, created once (no duplicate instances, no
  allocation per level); the music never restarts between levels;
- volumes move in 0.9 s linear ramps on a 50 ms timer that stops when
  settled (no abrupt cuts);
- loops are sample-identical in length and seam-checked (largest seam step
  within the normal sample step of each file), so they stay in step;
- on resume every layer is sought to the base position (background/resume
  keeps them in sync); pause/resume follow the app lifecycle and the music
  preference (`music_test`);
- master 0.32, mixes with other audio, never requests focus (D-057);
- worst-case sum (base + tension + pulse) peaks at 0.95 before the 0.32
  master: no clipping.

`MusicScope` sets a scene only from the route on top, so a screen under
another never pulls the music back. Tests: `music_scene_test`,
`music_test` (Home then play, play requested once).

## 5. Recordings (AUDIO-010)

The emulator recordings carry the device audio as captured by scrcpy
(original). Normalised listening copies are produced separately and
labelled `*_listening_copy.mp4` (−16 LUFS); see
`build/evidence/phase18f/MANIFEST.md`.

Measured with ffmpeg `ebur128`:

| File (`build/evidence/phase18f/`) | Integrated | Peak |
|---|---|---|
| `audio/showcase_ORIGINAL_game_audio.wav` (as captured) | −18.4 LUFS | −0.4 dBFS |
| `audio/showcase_NORMALIZED_listening_copy_-16LUFS.wav` | −16.3 LUFS | −0.6 dBFS true peak |

The MP4 pair is `showcase/SnapCircuit_18F_showcase.mp4` and
`…_listening_copy.mp4`. Every value comes from the emulator's audio path.
None was checked on a phone speaker.

## 6. Limits

- Emulator audio is the emulator's mixer; phone speakers are untested in
  this phase (owner checklist).
- The tension layer follows level prestige (Hard/Super Hard), not live
  puzzle difficulty.
