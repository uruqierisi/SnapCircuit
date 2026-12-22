# Phase 18F.1 — Known issues

Open limitations found or confirmed during Phase 18F.1. Phase 18F issues
(`docs/PHASE18F_KNOWN_ISSUES.md`) stay open unless marked resolved here.

| # | Issue | Impact | Status |
|---|---|---|---|
| K1-01 | Five Phase 18F recordings are corrupted (validator FAIL): `fresh_session_dark` (659 s black, 61 s noise), `after_final/cmp_home_11_dark`, `before/cmp_prestige_dark`, `performance/ab/r1_final/cmp_rotation_dark`, `showcase/video/sc_discovery_dark`. The 18F report presented the fresh session as valid evidence. | 18F REC-002/REC-007 verification claims were wrong (corrected in the 18F.1 matrix and report §B). | Superseded by validated 18F.1 recordings. |
| K1-02 | Emulator screen capture corrupts intermittently: both scrcpy (guest `c2.android.avc.encoder` on a virtual display) and the host `emu screenrecord` showed black, torn and frozen stretches in the same 9-minute run on the host-GPU (gfxstream/Vulkan, Intel UHD) renderer, and the guest's own display (`screencap`) was corrupted afterwards. The app itself kept rendering (logcat, frame timings). | Recordings need a validation gate and retakes; see `PHASE18F1_RECORDING_VALIDATION.md`. | Workaround in progress. |
| K1-03 | The validator can classify smeared or tiled-background corruption as "ok" (e.g. `cmp_home_11_dark` at 22.0 s, 23.4 s). | A REVIEW or PASS verdict still requires the contact sheet and checkpoints to be checked by eye. | Documented; manual review mandatory. |
| K1-04 | After a failed save, the "Could not save progress" snackbar covers the RETRY button for about 4 s. | Minor; the button works once the snackbar leaves. | Open (pre-existing UX). |
| K1-05 | On 320 × 568 the victory moment plate (and, on wins with a moment, the band) cannot be reserved: the panel already overlaps the board's last row there, so the plate sits over the middle of the solved board. No device is covered. | Smallest supported size only; 360 × 740 and up keep the board clear (tested). | Accepted compromise. |
