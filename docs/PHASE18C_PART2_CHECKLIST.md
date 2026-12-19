# Phase 18C Part 2 — Remaining-work checklist

_Started 2026-12-19 on `feature/phase-18-premium-quality` (after `3878636`).
Final status below; details in `PHASE18C_PART2_REPORT.md`._

## Findings before implementation

- **Device art discrepancy (§2):** production paints the illustrated
  device rasters (`deviceRasters`, loaded by the launch screen). The host
  Discovery Lab test never called `loadArtRasters()`, so `SigDeviceArt`
  drew its vector fallback (`_drawn`). The flat bulb, fan, robot head and
  battery in the 18C host renders are that fallback, not production.
  Second finding: the lab drew the 384 px device art from the 224 px board
  cache, upscaled about 1.7× on a phone.
- **Reference-image generation (§9, §10):** the available Figma
  `generate_image` takes a text prompt only (no image input). Ohmi poses
  and 768 px worlds stay blocked; no credits spent on them.

## Checklist

| # | Item | Brief § | Status |
|---|---|---|---|
| 1 | Device inventory (31 models) + production-rendered contact sheet; host tests load production art | 2 | Done (host) |
| 2 | Lab draws devices from full-resolution art; kind-specific motion | 2, 3 | Done |
| 3 | Lab responsive layout: reserved regions, 6 sizes, long names, text scale, both themes | 3 | Done (host, 6 sizes × 2 text scales) |
| 4 | Out of Moves: Ohmi inside the panel header; retry and extra-moves reactions | 4 | Done (runtime) |
| 5 | Journey ceremony: pylon platform as the source, charge, burst, settle | 5 | Done (runtime) |
| 6 | Store: Remove Ads full-width card, product strings, catalog difference explained | 6A | Done (runtime) |
| 7 | Confirmation polish; insufficient funds verified in the running app | 6B | Done; insufficient funds host-verified only |
| 8 | Delivery station on the workshop counter, per-item counters, no redundant snackbar; glyph check in release | 6C | Done (runtime); hold fix `21a68b2` |
| 9 | Victory variations audit and refinement | 7 | Done (runtime + audio) |
| 10 | Power Events and remaining milestones (checkpoint, sector, world, landmark, event) | 8 | Audited; no new systems; trophy/gate art not bundled |
| 11 | Ohmi expressions in code (surprised, sleeping, excited…) on approved poses | 9 | `surprised` added; sleeping not needed (no screen uses it) |
| 12 | World islands 768 px | 10 (blocked) | Blocked: no reference input |
| 13 | Audio audit + new original cues, wired with settings respected | 11 | Done (runtime audio, gain-labelled) |
| 14 | Animation/perf review; profile measurements vs baseline | 12 | Done (emulator only) |
| 15 | Visual QA both themes, sizes; full tests; release APK with label "Snap Circuit" | 13, 15 | Done; release label verified |
| 16 | Recordings (32 matrix), audio capture, showcase, docs | 14 | Done: 32 recordings, showcase, report |
