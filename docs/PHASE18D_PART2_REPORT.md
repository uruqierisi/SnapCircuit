# Phase 18D Part 2 — Report (closeout)

_2026-12-20. Physical OPPO validation, performance and gap closure.
Closed by the owner's decision: the remaining physical-device work is
**DEFERRED BY OWNER** to a dedicated device session; Phase 18E continues
from here. Details: `PHASE18D_PART2_PERFORMANCE.md`,
`PHASE18D_PART2_DEVICE_VALIDATION.md`, `PHASE18D_PART2_GAP_AUDIT.md`._

| # | Item | Status |
|---|---|---|
| 1 | Device | OPPO A72 CPH2067, Android 11, Adreno 610, 1080×2400@60 Hz, serial `97dc1f89` |
| 2 | Installation | 18C2 → 18D by Claude after an apksigner certificate match; 18D → Part 2 `02f9c95` by the owner (**owner-reported** "Success") |
| 3 | Progress preserved | Verified after the 18D install (level 870, coins 14425); the Part 2 install used `install -r` (owner-reported) |
| 4 | Performance | Home Dark 52 → **60 fps**; resting Super Hard victory 28.3 → **48.3 fps**; gameplay 43.6 → **47.4 fps**, long stalls 9.3 % → **3.6 %** (builds and runs in the performance doc) |
| 5 | Before/after | Measured per build tag (18D, part2 … part2e); pixel comparisons for each cache: worst 3/255 (board), 2/255 (`SigStill`), 1/255 (backdrop) |
| 6 | Bottlenecks and optimisations | GPU-bound on Impeller (no raster cache): night grade, board tiles, HUD/tray/panel, backdrop. Four kept optimisations, failed attempts listed |
| 7 | Extended session | **DEFERRED BY OWNER** (test and host script ready) |
| 8 | Sound and haptics | Haptics requests seen reaching the vibrator service for the QA app during measurement; no audio verdict. Physical evidence **DEFERRED BY OWNER**; manual checklist provided |
| 9 | Manual owner checks | Checklist in the device validation doc |
| 10 | Gap audit | 12 requirements: 11 A, 1 B fixed (loop pulses meet, `9820755`); none C/D |
| 11 | Victory | Star impacts and Super Hard overcharge (`07c53e1`); resting victory 28 → 48 fps |
| 12 | Tests | 1,574 passing at `02f9c95`, analyze and format clean, campaign `--check` reproducible |
| 13 | Release APK | `build/evidence/phase18d_part2/final/snap_circuit_phase18d_part2_02f9c95_release.apk` (id, label, icon, certificate verified) |
| 14 | Showcase | Not recorded on the OPPO (**DEFERRED BY OWNER**); Phase 18E records a new emulator showcase |
| 15 | Art ZIP | `build/evidence/phase18d_part2/SnapCircuit_18D_Art_References.zip` |
| 16 | Commits | `be8af10` dusk transition · `c1e5d58` Home grade bake · `07c53e1` star impacts · `9820755` loop pulses · `97b22dd` board raster cache · `f9c6f13` still rasters · `36c510d` backdrop raster · `02f9c95` device tests |
| 17 | Limitations | 60 fps not reached on victory and gameplay; matrix, Light Mode, cold start, session, recordings and audio evidence deferred |
| 18 | Readiness | Code and host-verified; physical acceptance pending the deferred session |
