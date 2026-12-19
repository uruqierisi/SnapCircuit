# Phase 18C — Visual audit

_2026-12-19, branch `feature/phase-18-premium-quality`, baseline `d559b98`._

## 1. Before (baseline d559b98)

| Scene | Finding at baseline | Severity |
|---|---|---|
| Power Spin | Bottom sheet over Home; flat backdrop; balance in the HUD rose before the wheel landed (spoiler); lives fallback read "YOU WON: FULL LIVES (OR 40 COINS)" | P1 |
| Energy Crates | Crate on a plain dark sheet; no place, no Ohmi, rewards appear in a generic reveal | P1 |
| Store | List of rows with small vector icons; plain "ENERGY STORE" title; same coin icon for every pack | P1 |
| Purchase | Plain white/navy confirmation sheet; generic "PURCHASE COMPLETE" ribbon reveal | P1 |
| Device unlock | White celebration card (light theme) over a scrim | P1 |
| Journey Claim All | Generic reveal (rays + ribbon), small Ohmi | P2 |
| Out of Moves | Ohmi peeks with the generic worried face | P2 |
| Home | Devices tab "11 NEW" pill covers the tab icon at 320 dp | P3 |

## 2. Review passes (host renders, 3× DPR, real fonts)

Renders: `build/evidence/phase18c/host/` (copied to `screenshots/`).
Material icons render as boxes in host tests only (icon font not loaded);
they render in the app (see emulator frames).

| Scene | Pass 1 | Pass 2 |
|---|---|---|
| Spin | Strong; added motion streaks at speed, enlarged Ohmi | Plate clamps above the buttons on 320×568; balance held at 1500 until COLLECT |
| Crates | Ohmi small, bottom third empty floor, fan high near the title | Bay shown top-anchored ×1.16 (floor cropped), larger crate and Ohmi, fan just above the crate |
| Store | 2 columns at 360 too sparse; red tag low contrast on dark stage; Ohmi missing in delivery (test decode) | 3 columns ≥ 300 dp; dark-palette red on a pill; delivery counters moved clear of Ohmi; card details shortened with ellipsis |
| Discovery Lab | Device small; tag unbacked over the lamp | Device ×1.2 and higher; gold-edged tag pill; 320×568 name overlaps the platform base but stays legible (accepted, see remaining work) |
| Journey | Overflow 60 px at 320×568 | Source/Ohmi scale to 60 px on short screens; COLLECT fits at 320/360/412 |

## 3. Emulator confirmation

Pixel 10 API 37 emulator, profile build, isolated test id. Frames in
`build/evidence/phase18c/emulator/frames/` match the host renders: spin
meter 1500 with "+40 COINS" revealed; Charge crate on the bay; Workshop
confirmation stage; Basic Lamp in the lab; Journey "26 REWARDS CLAIMED"
with +360 / ×1 Hammer / ×2 Hint / ×1 Undo / ×1 Free Turn; Out of Moves.
Not reviewed on a physical phone.
