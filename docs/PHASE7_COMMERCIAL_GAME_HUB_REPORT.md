# Phase 7 — Commercial Game Hub

_2026-12-13 · branch `feature/post-5.5-commercial-development` · decision D-058_

## 1. Summary

| Item | Status |
|---|---|
| Hub shell with bottom navigation (Home · Levels · Devices) | **Fully implemented, verified** (widget tests, emulator journey and screens) |
| Home Hub with the original animated power field | **Fully implemented, verified** (painter and reduced-motion tests, emulator light and dark captures) |
| Live next-life countdown on Home | **Fully implemented, verified** (widget test with a moving clock) |
| Level Map: preview sheet, locked explanation, back to my level | **Fully implemented, verified** |
| Shop and Events tabs | **Not started**: they arrive with Phases 8 and 10 (no placeholder tabs) |
| Physical-device review | **Hardware verification pending** (OPPO not connected) |

## 2. What the player sees

**Home.**
- **Top row.**
  - Lives with `FULL` or the real `mm:ss` to the next life.
  - Coins.
  - Settings.
- **Centre.** The logo, then the substation environment around the hero
  board:
  - conduits in three energy colours route in from every edge and tuck under
    the board;
  - pulses run toward the core;
  - junctions brighten as a pulse passes.
- **Below the hero.**
  - Sector progress (10 segments).
  - The next device and the collection count (n/10).
  - `PLAY · LEVEL n`.
  - The attribution footer.

**Levels.**
- **Map.** The Phase 5.5 power-network map.
- **Unlocked level.** Opens a preview sheet with its real facts and one action.
- **Locked level.** It explains how to unlock it.
- **Back to my level.** A `LEVEL n` chip brings the current level back into
  view.

**Devices.** The collection, unchanged, now a tab.

**Bottom bar.**
- **Contacts.** Each destination is a contact on a recessed busbar; the
  selected one is raised with a lit rim.
- **Accessibility.** Every tab is a button with its selected state exposed to
  screen readers.
- **Back.** System back returns Home from the other tabs.

## 3. Evidence (emulator-5554, test app id)

| Run | Result | Files |
|---|---|---|
| `phase5_5_screens_test` (updated for the hub) | ✅ 3/3, 30 captures in light and dark | `build/evidence/phase7/screens/` |
| `phase5_5_journey_test` (updated) | ✅ 18 steps | `build/evidence/phase7/journey/` |

Key captures:
- `02_menu_{light,dark}` (Home Hub);
- `03_map_*`;
- `03b_level_sheet_*`;
- `04_devices_*`.

## 4. Tests and gates

| Check | Result |
|---|---|
| Format / analyze | ✅ / No issues found |
| `flutter test --coverage` | ✅ 698 tests; `lib/` 95.7 %; `features/menu` 97.5 %; `sig_power_field` 100 % |

New tests:
- `test/features/menu/sig_hub_test.dart`: countdown, next device, back to my
  level, field determinism and bounds, painting, reduced motion.
- Rewritten `test/app/navigation_test.dart`: tabs, preview, locked explanation,
  continue-first, back behaviour, tab survives a level.

## 5. Limitations

- Shop and Events tabs are deliberately absent until their features exist.
- The power field repaints every frame while Home is visible. It is light (12
  paths), but its frame cost is unmeasured on hardware.
- Tablet layouts (≥ 600 dp, U-3) are not specifically adapted beyond the
  existing maximum width.
