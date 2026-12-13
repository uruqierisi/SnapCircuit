# Phase 5.2 — Art direction concepts: comparison

Status: **three concepts implemented and captured. Awaiting the owner's selection.**
No concept has been chosen and nothing has been merged into production gameplay
(D-052). Phase 6 has not been started.

## 1. How the concepts were built

- **Real game, isolated.** The concepts live in a design lab on the branch
  `design/phase-5.2-concepts`:
  - lab code in `lib/design_lab/`;
  - palettes and chrome tokens in `lib/app/theme/concepts/`.

  The lab renders **real campaign levels**:
  - **Engine:** `CircuitAnalyzer` decides what is powered, shorted and wrong-channel;
    the lab never computes connectivity itself.
  - **Solutions:** `WitnessPlanner` supplies the verified solution taps used to build
    the powered, victory and failure states.
  - **Geometry:** the production `BoardLayout`, so all 3×3–7×7 sizes and terminal
    placements are the real ones.
  - **Tutorial:** the production `TutorialFocus` and captions.
  - **Rendering:** boards render in a Flame `FlameGame` every frame (energy waves,
    sparks, spinning fans, the magnetic-snap rotation curve).
- **Playable.** `flutter run -t lib/design_lab/main.dart` opens a playable lab:
  - the ⚙ button (bottom right) switches concept, theme, level (1–100) and the
    device sheet;
  - tapping tiles rotates them with the real rules;
  - victory and failure cards appear on the real outcome.
- **Shared silhouettes, different materials.** All three concepts share one set of
  original silhouettes:
  - eleven devices: power source plus the ten GDD §13 collection devices (Basic
    Lamp, Mini Robot, Cooling Fan, Energy Battery, Neon Lamp, Industrial Fan, Power
    Cell, Advanced Robot, Energy Generator, Circuit Core);
  - five booster icons and the HUD icons.

  Each concept renders them in its own material language, so a future selection
  keeps one coherent icon system.
- **Booster toolbar** (Hammer, Hint, Free Turn, Undo, Shuffle):
  - it appears only in these preview screens;
  - each screen carries a "CONCEPT X · … · DESIGN PREVIEW" tag;
  - the toolbar is wrapped in `IgnorePointer`, which a widget test checks;
  - its counts are sample values, not the economy.
- **Preserved.** The official logo, Space Grotesk and Barlow Condensed fonts, and
  brand blue/navy anchors are unchanged. The attribution is untouched (it is not
  shown over gameplay, per the brand rules).

## 2. Evidence

All files are under `build/evidence/phase5_2/` (local, gitignored). They are device
screenshots from the Android emulator (Pixel 10 image, API 37) at 1080 × 2424.

| Folder | Contents |
|---|---|
| `concept_a/`, `concept_b/`, `concept_c/` | 19 screenshots each (list below) |
| `comparison/` | 19 high-resolution side-by-side sheets `<shot>_A_B_C.png` (3 × 1080 px wide) |
| `concepts_performance_emulator.json` | rendering-cost run (§5) |

Screenshot list, identical for every concept:

| # | Shot | # | Shot |
|---|---|---|---|
| 01 | Level 1 light, tutorial guide | 11 | Victory, light |
| 02 | Level 1 dark | 12 | Victory, dark |
| 03 | Level 20 light | 13 | Out of moves, light |
| 04 | Level 20 dark | 14 | Out of moves, dark |
| 05 | Level 50 light | 15 | Heart-loss state, light |
| 06 | Level 50 dark | 16 | Full composition + toolbar (L16 locked-tiles tutorial, Free Turn armed), light |
| 07 | Level 100 light | 17 | Full composition + toolbar (L36 crosses, Hint armed), dark |
| 08 | Level 100 dark | 18 | Device system sheet, light |
| 09 | Powered multi-channel circuit (L64), light | 19 | Device system sheet, dark |
| 10 | Powered circuit (L20), dark | | |

## 3. The three directions

### Concept A — Industrial Precision

- **Tiles:**
  - matte anodised-aluminium plates in deep saturated colours, with an 8 % radius;
  - an engraved dark track carrying a **copper conductor** with a highlight line;
  - brass **contact pads** at every port and a **hex nut** at tee and cross
    junctions;
  - **chamfered (PCB-style) corners**, which read as electrical, not plumbing.
- **Powered:** the copper turns white-hot, with a channel-coloured halo whose
  brightness wave travels outward from the source.
- **Locked:** a yellow/black hazard band plus four rivets, so it reads instantly
  as fixed.
- **Board:** a graphite tray with a machined chamfer and four hex machine screws.
- **Devices:** machined round bezels with four screws, metal-gradient housings,
  smoked glass that lights in the channel colour, and a channel-symbol badge.
- **HUD:** machined plates; the moves counter is an amber digital **readout
  window**. Safety-orange primary actions, and a headline band styled like a stamped
  plate.
- **Light vs dark:** warm concrete with fine machining lines vs brushed graphite.

| | |
|---|---|
| **Strengths** | The most distinctive and "hardware" of the three, and the most original identity. The electrical reading is very strong (copper, pads, nuts, chamfers). It suits teens and adults, and its locked state is the clearest. |
| **Weaknesses** | The busiest: decorative tile colours by position plus pads and nuts make 7×7 boards dense. The black tray makes empty cells heavy in light mode. It could feel "serious" for broad casual reach. |
| **Accessibility** | Idle copper on the groove is 5.6:1 (light) and 5.0:1 (dark). Power is shown by brightness (white-hot core) plus halo colour plus a symbol on multi-channel levels, so it does not depend on hue. Decorative body colours carry no meaning, which is good for colour-blind players, but they add visual noise. |
| **Rendering cost** | Medium-high: gradients, a blurred halo per powered tile, pads and nuts every frame. Static plates and tracks are ideal for caching into rasters. |

### Concept B — Electric Neon

- **Tiles:** midnight **glass** with a top sheen and a lit rim; light mode uses
  frosted white glass.
- **Conductors:** gas-discharge **tubes**.
  - Idle: a hollow dim tube with node rings at the ports.
  - Powered: a saturated tube with a white-hot core, a soft bloom, a **travelling
    spark** and the rim glowing in the channel colour.
- **Locked:** diagonal scan hatching, an inset rim and a lock glyph.
- **Empty cells:** almost invisible, a "+" mark only.
- **Board:** a glass tray with **HUD corner brackets** in the brand accent, over a
  dot-grid backdrop with an energy glow.
- **Devices:** line-art outlines that fill and glow when powered.
- **HUD:** glass chips; a cyan readout with glowing digits.

| | |
|---|---|
| **Strengths** | The strongest powered/unpowered separation: the solved path "switches on" spectacularly. The most futuristic, with the most satisfying "ignite" moment. Empty cells are perfectly subordinate. Dark mode is the hero. |
| **Weaknesses** | Unpowered boards are low-energy: a field of dim outlines until power arrives. Light mode is less natural for neon (the bloom is weaker on white). It is closest to familiar sci-fi/neon puzzle aesthetics, so harder to own as unique. |
| **Accessibility** | Idle tubes were 1.8:1 at first. They were raised to **3.2:1 (light)** and **3.5:1 (dark)**, and a test now enforces at least 3:1. Glow plus white core plus symbol on multi-channel levels give non-hue cues. The bloom and moving sparks need reduced-motion handling in production. |
| **Rendering cost** | **Highest**: several blurred strokes per powered tile and per-frame spark path extraction. Production would need cached glow layers and a batched spark pass. |

### Concept C — Premium Modern Casual

- **Tiles:**
  - large soft-white slabs (slate in dark mode), 12 % radius;
  - a short **depth lip** that always faces the bottom of the screen, because only
    the conductor rotates;
  - thick rounded conductors.
- **Powered:** the **whole slab floods with its saturated channel colour** and the
  conductor turns pure white with a soft glow. Unpowered is calm neutral.
- **Locked:** a grey slab plus a round lock badge.
- **Empty cells:** small flat recessed slots.
- **Board and devices:** a soft tray with no ornament; devices are round badges
  that flood with the channel colour.
- **HUD:** white cards, a solid brand-blue moves pill, sentence-case buttons and a
  blue band on the victory card.

| | |
|---|---|
| **Strengths** | The most readable at every board size, including 7×7, and the broadest commercial appeal. Progress is literally visible: colour spreads as you connect. It stays calm until the payoff. It is closest to proven top-grossing casual puzzle conventions, but fully original and not pastel. |
| **Weaknesses** | The least "electrical" in character (no metal, no tubes); identity relies on the flood mechanic and the brand blue. An unpowered board is mostly white/grey and saturation arrives only with progress. It risks feeling generic without further signature details. |
| **Accessibility** | Idle conductor 3.6:1 (light and dark), and white on every flooded channel colour is at least 3.0:1; both are test-enforced. Power state is shown by a large area change, the clearest for low vision. |
| **Rendering cost** | **Lowest**: flat fills, one soft glow per powered tile. |

## 4. Side-by-side summary

| Criterion | A Industrial | B Neon | C Modern |
|---|---|---|---|
| Distinctiveness / ownable identity | ●●●●● | ●●●○○ | ●●●○○ |
| Reads as *electrical* | ●●●●● | ●●●●○ | ●●○○○ |
| Readability on 7×7 | ●●●○○ | ●●●●○ | ●●●●● |
| Powered vs unpowered separation | ●●●●○ | ●●●●● | ●●●●● |
| Light mode quality | ●●●●○ | ●●●○○ | ●●●●● |
| Dark mode quality | ●●●●○ | ●●●●● | ●●●●○ |
| Broad commercial appeal | ●●●○○ | ●●●●○ | ●●●●● |
| Rendering cost (more dots = cheaper) | ●●●○○ | ●●○○○ | ●●●●● |

These ratings are the author's design judgement, not measurements, offered to
help the owner's review. They are not a selection.

## 5. Rendering cost (emulator, profile build)

`integration_test/phase5_2_concepts_perf_test.dart` ran on emulator-5554 in profile
mode, with 3 s of idle animation per case. Raw data is in
`build/evidence/phase5_2/concepts_performance_emulator.json`.

| Case | Raster p50 / p90 ms | Frames > 16.7 ms | Build p50 ms |
|---|---|---|---|
| Baseline (one spinner, no game) | 14.7 / 17.5 | 20.2 % | 1.0 |
| A · L100 idle, light / dark | 17.9 / 25.7 · 16.3 / 22.9 | 63.6 % · 44.7 % | 3.2 |
| A · L64 powered, light / dark | 22.1 / 31.5 · 22.7 / 32.3 | 100 % · 100 % | 2.2 |
| B · L100 idle, light / dark | 22.0 / 28.1 · 23.4 / 29.5 | 97 % · 100 % | 2.6 |
| B · L64 powered, light / dark | 53.4 / 61.1 · 55.4 / 65.1 | 100 % · 100 % | 2.0 |
| C · L100 idle, light / dark | 15.4 / 17.7 · 15.2 / 17.4 | 19.2 % · 18.2 % | 2.0 |
| C · L64 powered, light / dark | 17.4 / 27.5 · 17.9 / 25.6 | 57.9 % · 60.5 % | 1.7 |

**Reading:**
- The emulator's own floor in this run was about 15 ms, so only the **relative**
  order is meaningful: C ≈ baseline < A < B.
- The lab renderers are deliberately **uncached prototypes**: every tile, blur and
  gradient is redrawn every frame. Production (Phase 5.1) already caches tile
  rasters. Any chosen concept would be ported the same way: static layers cached,
  live effects limited to powered tiles.
- B's cost comes from its blur mask filters and per-frame spark extraction. It is
  the one concept whose look depends most on expensive effects.
- **No physical-device figures exist. 60 FPS is not claimed for any concept.**

## 6. Regressions and gates

| Check | Result |
|---|---|
| `dart format --output=none --set-exit-if-changed .` | ✅ |
| `flutter analyze` | ✅ No issues found |
| `flutter test` | ✅ **414 passed** (392 existing + 22 lab tests), 0 skipped |
| Production code changed | None. The only `lib/` changes are the new `lib/design_lab/` and `lib/app/theme/concepts/`. `lib/main.dart` is unchanged and does not import the lab. |
| `phase5_2_concepts_test` (57 screenshots) | ✅ on emulator |
| `phase5_2_concepts_perf_test` (profile) | ✅ on emulator |
| Files under 400 lines, no hex outside `lib/app/theme/` | ✅ |

**Known limitations:**
- On a 20:9 phone the board is width-bound (square tiles), so even with the
  assembly centred between HUD and toolbar some vertical space remains. The
  toolbar and objective were enlarged to use it.
- Further reduction needs a layout decision, such as a larger HUD or the tutorial
  and hint area living in that space. It is listed for the selected concept's
  iteration.
- iOS has not been verified.

## 7. What happens next

The owner picks a direction, or a combination, with notes. The selected concept is
then iterated on its own until explicitly approved, ported into production
rendering with caching, and only then does Phase 6 begin.
