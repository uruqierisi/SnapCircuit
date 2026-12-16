# SNAP CIRCUIT — Phase 18 Final Quality Review

_2026-12-14. A factual comparison of Phase 17 (`e3c6c4f`) and Phase 18 for
the owner's acceptance. No scores are self-awarded; the owner decides._

## 1. Side by side

Images: `build/evidence/phase18/before_after/` (Home, map, devices; left
Phase 17, right Phase 18, both from the emulator) and the preview sheets
in `build/evidence/phase18/{home,devices,store,rewards,worlds,celebrations,gameplay}/`.

| Area | Phase 17 | Phase 18 |
|---|---|---|
| Home | Code-drawn lab, flat blue panels, robot built from shapes | Illustrated floating island in a sky, buildings grow with progress, Ohmi with expressive code-drawn eyes |
| Devices | Vector icons | 31 illustrated devices; power states still drawn in code |
| Boosters, crates, rewards | Vector icons | Illustrated tools, crates, lives refill, daily gift |
| Map and worlds | Map without world identity | World island in the header and picker |
| Celebrations | One code-drawn reveal style | Per-kind illustration; Ohmi reacts to win and loss |
| Sound | SFX and device voices | Plus an optional music loop |
| Large text | Overflows on small screens | Fits at 1.6× on 320 × 640 |

## 2. Against the brief

| Brief requirement | Met? | Evidence / note |
|---|---|---|
| Less robotic, less procedural, less dashboard-like | Owner to judge | before/after images |
| PLAY stays the obvious action | Yes | Home captures |
| No fake timers, discounts or scarcity | Yes | no such UI added |
| Prices, odds, rewards, economy unchanged | Yes | no economy or config diffs |
| Levels 1–100 and campaign data unchanged | Yes | `campaign_v1.json` untouched |
| Three-minute lives kept | Yes | config untouched |
| No attribution on Home | Yes | Home captures |
| Reduced motion honoured | Yes | island and mascot still when reduced |
| Music, SFX, haptics independent | Yes | separate settings, tests |
| Rewards saved before presentation, exactly once | Yes, unchanged | Phase 11.5 tests still pass |
| 60 FPS | Not claimed | frame timings not yet measured on hardware |
| OPPO A72 QA | Partial (2026-12-15) | startup, memory, stability: `docs/PHASE18_PERFORMANCE_REPORT.md` §3 |
| Hardware recordings 1–15 | 2, 3, 4, 5, 6, 15 done | `build/evidence/phase18/hardware/video/`; the phone disconnected before 1 and 7–14 |

## 3. Known weaknesses

- Illustrations are AI-generated (approved). A few still read slightly
  generic at small sizes; the asset brief lists replacements.
- The world islands and celebration art reuse one style; distinct world
  biomes beyond the island art are not yet in gameplay backdrops.
- On the OPPO A72 the app ran about 14 minutes of recorded scenes with
  no crash; the emulator's raster crash did not occur on hardware. Frame
  timing is still unmeasured.
- A lifecycle crash during app teardown was found on the phone and fixed.
- The release APK is debug-key signed.

## 4. Decision for the owner

The owner provisionally approved the art direction on the OPPO A72.
Review the hardware recordings, then reconnect the phone to finish 18.9
(recordings 1 and 7–14, frame timing).
