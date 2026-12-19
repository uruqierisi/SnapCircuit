# Phase 18C Part 2 — Remaining-work checklist

_Started 2026-12-19 on `feature/phase-18-premium-quality` (after `3878636`).
Status is updated at the end of the part (see `PHASE18C_PART2_REPORT.md`)._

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

| # | Item | Brief § |
|---|---|---|
| 1 | Device inventory (31 models) + production-rendered contact sheet; host tests load production art | 2 |
| 2 | Lab draws devices from full-resolution art; kind-specific motion | 2, 3 |
| 3 | Lab responsive layout: reserved regions, 6 sizes, long names, text scale, both themes | 3 |
| 4 | Out of Moves: Ohmi inside the panel header; retry and extra-moves reactions | 4 |
| 5 | Journey ceremony: pylon platform as the source, charge, burst, settle | 5 |
| 6 | Store: Remove Ads full-width card, product strings, catalog difference explained | 6A |
| 7 | Confirmation polish; insufficient funds verified in the running app | 6B |
| 8 | Delivery station on the workshop counter, per-item counters, no redundant snackbar; glyph check in release | 6C |
| 9 | Victory variations audit and refinement | 7 |
| 10 | Power Events and remaining milestones (checkpoint, sector, world, landmark, event) | 8 |
| 11 | Ohmi expressions in code (surprised, sleeping, excited…) on approved poses | 9 |
| 12 | World islands 768 px | 10 (blocked) |
| 13 | Audio audit + new original cues, wired with settings respected | 11 |
| 14 | Animation/perf review; profile measurements vs baseline | 12 |
| 15 | Visual QA both themes, sizes; full tests; release APK with label "Snap Circuit" | 13, 15 |
| 16 | Recordings (32 matrix), audio capture, showcase, docs | 14 |
