# Phase 18F — Electricity 2.0 and living devices (brief §7–§8)

Commits: `25820a6` (connection tiers, travelling front, larger devices;
does not compile on its own, see KNOWN_ISSUES), `bc699e6` (living devices).
Runtime: `build/evidence/phase18f/after*/video/cmp_rotation_dark.mp4`,
`cmp_multi_dark.mp4`, `cmp_networks_dark.mp4`; sheets
`contact_sheets/ba_cmp_{rotation,multi,networks}_dark.png`.

## Principles kept

- **Truth from the engine.** Every light, spark, sound and device reaction
  comes from `CircuitAnalysis` before and after an accepted move
  (`ConnectionChange.between`, pure Dart, `lib/game/feel/`). Feedback cannot
  claim power the circuit does not have. No uniform whole-board flash; a
  disconnected tile stays visibly dark.
- **Identities unchanged.** The eight 18E identities, colours, shapes and
  motions are untouched (`lib/game/energy`, `lib/app/theme/energy`: only
  `EnergyKind.discoveredAt` was added for the discovery moment).

## Rotation (§7.1)

| | Before | 18F |
|---|---|---|
| Quarter turn | 190 ms | 150 ms (`SigMotion.rotate`) |
| Press | 90 ms sink | immediate 7 % compression |
| Landing | 160 ms flash | 2 % magnetic seat, no elastic wobble |
| Rapid taps | remaining angle carried | unchanged (drawing always lands on engine state) |

## Connection tiers (§7.3)

`ConnectionTier` from the analysis diff:

| Tier | Rule | Feedback |
|---|---|---|
| none | nothing newly powered | rotation sound only |
| small | short new run | snap + small pulse |
| long | ≥ 4 new tiles or one device | travelling front (62 ms per tile of flow depth, was 55; F-04), `connect_long` |
| multi | ≥ 2 devices in one move | coordinated wave, `power_surge`, Ohmi delighted |
| complete | the move completes the circuit | `circuit_complete` before the victory |

POWER SURGE! (the moment) needs ≥ 3 devices (`ConnectionChange.surgeDevices`).
Breaking the path before the front arrives cancels its device reactions.
Small moves show no text (ELEC-016): words appear only in the victory.

## Disconnection (§7.4)

Power fades from the disconnected part in 0.22 s with at most a few
discharge sparks a beat apart (`sig_energy_discharge_test`), the devices
run their shutdown personality, and the sound is the soft `disconnect`
(−11.5 dBFS peak). No screen shake.

## Devices (§8)

- Size: 0.8 × tile, 40–72 dp (was 0.6, 32–54), with pitch and edge caps;
  ≥ 25 % larger on every campaign level without clipping or tap
  interference (`signature_layout_test`).
- Personality: 31 models × 10 part types (`SigDeviceLife`): rotors spin up
  and coast down, lamps warm and cool, screens boot, arms move. Layered
  parts, no whole-raster squash. Idle loops are subtle and cheap; reduced
  motion shows the end states (`sig_device_life_test`).

## Junctions (ELEC-007)

The travelling front leaves a short spark where it passes a junction or a
device contact (`SigCue.junction`, `junction.wav` at the quiet tier);
straight runs get none, so junctions read as the important points.

## Limits

- Feel tuned on the emulator (≈ 25 fps there); phone confirmation is on the
  owner checklist (`docs/PHASE18F_DEVICE_CHECKLIST.md`).
