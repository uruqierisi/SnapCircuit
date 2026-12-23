# SNAP CIRCUIT — Asset Inventory

_Last verified: 2026-12-12. Every value below was measured (Pillow, XML parser,
headless Chrome render diff, on-device check), not taken from file names._

Status legend: **VERIFIED** = technically checked · **APPROVED** = owner
approved · **PENDING** = not yet produced · **REQUIRES APPROVAL** = owner decision needed.

## 1. Approved branding package (read-only originals)

Location: `design-references/branding/`. Git: tracked (small, under 0.6 MiB in total).

### 1.1 SVG

| File | Canvas (= viewBox) | Content | Raster / text / external refs | Status |
|---|---|---|---|---|
| `SVG/01-primary-logo.svg` | 1200 × 900 | 14 paths, 4 circles, 1 mask, transparent | none / none / none | VERIFIED vector |
| `SVG/02-standalone-symbol.svg` | 1024 × 1024 | 3 paths, 4 circles, 1 mask, transparent | none | VERIFIED vector |
| `SVG/03-app-icon-1024.svg` | 1024 × 1024 | navy rect + symbol (white S) | none | VERIFIED vector |
| `SVG/04-horizontal-logo.svg` | 1600 × 480 | 14 paths, transparent | none | VERIFIED vector |
| `SVG/05-dark-background-logo.svg` | 1200 × 900 | navy rect + logo (white) | none | VERIFIED vector |
| `SVG/06-light-background-logo.svg` | 1200 × 900 | white rect + logo | none | VERIFIED vector |
| `SVG/07-monochrome-black.svg` | 1200 × 900 | all `#000000`, transparent | none | VERIFIED vector |
| `SVG/08-monochrome-white.svg` | 1200 × 900 | all `#FFFFFF`, transparent | none | VERIFIED vector |
| `SVG/09-developer-splash.svg` | 1080 × 1920 | navy rect + logo + **outlined** "Created by elevateurbox.com" (25 glyph paths) | none | VERIFIED vector |

Findings:
- All 9 are well-formed XML, `width/height == viewBox` (no distortion), and **genuine vector geometry**: no `<image>`, no base64, no `<text>`, no fonts, no external links. The wordmark is custom path geometry.
- Fills are only `#0066FF`, `#080F1E`, `#FFFFFF`, `#000000`, the approved palette. (`#000`/`#FFF` appear inside the `<mask>` stencil only.)
- **Mask dependency:** the terminal holes are cut with an SVG `<mask>`. Browsers and Chrome render it correctly. Any in-app SVG renderer must support masks, or the derivative must be converted to an even-odd path (DECISIONS D-029).

### 1.2 PNG

| File | Pixels | Mode | Alpha | Matches SVG? (mean Δ / 255) | Status |
|---|---|---|---|---|---|
| `PNG/01-primary-logo.png` | 2048 × 1536 (4:3) | RGBA | transparent bg (85.7 %) | yes, 0.026 | VERIFIED |
| `PNG/02-standalone-symbol.png` | 2048 × 2048 | RGBA | transparent (70.1 %) | yes, 0.032 | VERIFIED |
| `PNG/03-app-icon-1024.png` | 1024 × 1024 | **RGB** | none (opaque, App Store-compliant) | yes, 0.289 | VERIFIED |
| `PNG/04-horizontal-logo.png` | 2048 × 614 (3.336:1 vs SVG 3.333:1, rounding) | RGBA | transparent (83.1 %) | yes, 0.035 | VERIFIED |
| `PNG/05-dark-background-logo.png` | 2048 × 1536 | RGB | opaque navy | yes, 0.046 | VERIFIED |
| `PNG/06-light-background-logo.png` | 2048 × 1536 | RGB | opaque white | yes, 0.049 | VERIFIED |
| `PNG/07-monochrome-black.png` | 2048 × 1536 | RGBA | transparent | yes, 0.000 | VERIFIED |
| `PNG/08-monochrome-white.png` | 2048 × 1536 | RGBA | transparent | yes, 0.048 | VERIFIED |
| `PNG/09-developer-splash.png` | 1080 × 1920 | RGB | opaque navy | yes, 0.103 | VERIFIED |
| `Brand-Preview.png` | 1800 × 1770 | RGB | — | presentation sheet only | reference only |

- **Integrity:** every PNG passes `PIL.Image.verify()` (structure and CRC).
- **Sharpness:** every PNG was compared against a headless-Chrome render of its own SVG at the identical resolution. Mean difference ≤ 0.29/255, with ≤ 0.11 % of pixels differing by more than 64. These are faithful, sharp exports with no blur or resampling artefacts.
- **Transparency:** matches the brand README (01, 02, 04, 07, 08 transparent; 03, 05, 06, 09 opaque). Semi-transparent pixels are anti-aliased edges only (0.3–0.9 %).
- **Colour consistency:** dominant colours are exactly `#0066FF`, `#080F1E`, `#FFFFFF` and `#000000`. Other values are anti-aliasing blends (under 0.1 %).

SHA-256 prefixes (to detect accidental modification): 01 svg `98fa0253…`, 02 svg
`43eb1661…`, 03 svg `9470d2ca…`, 04 svg `e6e4c7a4…`, 05 svg `b7d1c86b…`, 06 svg
`cdea5f73…`, 07 svg `bcc3f844…`, 08 svg `ce3c6a91…`, 09 svg `493228fe…`; 01 png
`34b04959…`, 02 png `952bcc91…`, 03 png `1550a0a9…`, 04 png `830de016…`, 05 png
`1e35cdb2…`, 06 png `828e810a…`, 07 png `28147404…`, 08 png `fb36def0…`, 09 png
`f350691b…`, preview `0b1849ec…`.

## 2. Production suitability

| Asset | Verdict | Notes |
|---|---|---|
| 01 / 04 on light UI | **Suitable** | Transparent, vector |
| 01 / 02 / 04 on dark UI | **Not suitable** | Navy ink vanishes on `#111923`. Use the on-dark derivatives |
| 05 / 06 in UI | **Marketing only** | Opaque boxes show on non-matching backgrounds |
| 03 → iOS app icon | **Suitable** | 1024 RGB square, no alpha, no rounding; symbol clears the iOS corner mask |
| 03 → Android adaptive icon | **Not suitable as-is** | Content radius 45.5 dp vs 33 dp safe zone: circular masks would clip the terminals. Derivative created |
| 09 → native launch screen | **Not directly usable** | Android 12+ splash shows only a centred icon on a colour. A full-screen 9:16 bitmap would distort on 19.5:9 phones. The Flutter splash must re-compose 09 from vector parts (D-024) |
| 07 / 08 | Suitable | One-colour contexts |

## 3. Small-size readability (down-sampling test, light and dark backgrounds)

| Variant | 192 | 96 | 48 | 32 | 24 | 16 px |
|---|---|---|---|---|---|---|
| Symbol 02 / 03 | ✓ | ✓ | ✓ | ✓ | ✓ (terminal holes soften) | shape only |
| Horizontal 04 (width) | ✓ | wordmark marginal | ✗ | ✗ | ✗ | ✗ |
| Stacked 01 (width) | ✓ | wordmark marginal | ✗ | ✗ | ✗ | ✗ |

The resulting minimum sizes are in BRAND_GUIDELINES §4.

## 4. Production derivatives (created)

Location: `assets/branding/derivatives/` (tracked; not yet declared as Flutter
assets because no screen uses them yet). Each file contains the approved markup
copied character for character. Only the outer transform, the background
rectangle or a documented colour mapping differs.

| File | Derived from | Change | Status |
|---|---|---|---|
| `android-adaptive-foreground.svg` | 03 | scale 2.95 → 2.0, centred: radius 30.8 dp inside the 33 dp safe zone; transparent | VERIFIED (device) |
| `android-adaptive-monochrome.svg` | 03 | as above, all `#FFFFFF` (alpha-only layer) | VERIFIED (render) |
| `logo-stacked-on-dark.svg` | 05 | background rect removed | VERIFIED XML |
| `logo-horizontal-on-dark.svg` | 04 | navy → white (same mapping as 01 → 05) | VERIFIED XML |
| `symbol-on-dark.svg` | 03 + 02 placement | no background | VERIFIED XML |

## 5. Generated platform assets

| Asset | Path | Source | Status |
|---|---|---|---|
| Approved app icon source (owner-provided Concept A "Circuit Snap", D-060) | `design-references/app-icon-v2/snap_circuit_icon.png` | owner | 1254 × 1254 RGB, opaque. Original artwork commissioned for SNAP CIRCUIT; not from any other game |
| Android legacy icon 48–192 px (5 densities) | `android/app/src/main/res/mipmap-*/ic_launcher.png` | app-icon-v2 | generated (D-060) |
| Android adaptive foreground 108–432 px | `mipmap-*/ic_launcher_foreground.png` | app-icon-v2 at 76/108 dp | generated (D-060) |
| Android monochrome | removed (no approved monochrome form of the new artwork) | — | — |
| Adaptive icon XML | `mipmap-anydpi-v26/ic_launcher.xml` | — | generated |
| Adaptive background | `values/ic_launcher_background.xml` (`#000821`, the artwork's edge) | app-icon-v2 | generated |
| Splash colour | `values/colors.xml` (`#080F1E`) | brand | VERIFIED |
| iOS AppIcon (all sizes) | `ios/Runner/Assets.xcassets/AppIcon.appiconset/` | app-icon-v2 | generated; iOS build not verifiable on Windows |
| Store icons | `store_assets/icon/app-icon-1024.png`, `play-store-icon-512.png` | app-icon-v2 | generated |
| Android 12+ splash | `values-v31`, `values-night-v31/styles.xml` | — | VERIFIED on emulator (navy + icon) |
| Pre-12 launch background | `drawable*/launch_background.xml` | navy | VERIFIED build |
| iOS AppIcon (15 files, 20–1024) | `ios/Runner/Assets.xcassets/AppIcon.appiconset/` | 03 PNG (1024 byte-identical) | VERIFIED files (RGB, exact sizes); **iOS runtime PENDING (Mac)** |
| iOS launch background | `LaunchScreen.storyboard` (navy) | — | file edited; **runtime PENDING (Mac)** |
| Web favicon + 4 icons | `web/` | 03 / derivative | VERIFIED files |

Regenerate everything with `python scripts/branding/generate_app_icons.py`. It needs Pillow and Chrome.

Evidence images: `docs/images/branding/`. They show the adaptive-icon masks, the
on-device launcher icon, the Android 12 splash, and the app with tokens and fonts.

## 6. Fonts (bundled)

| File | Family / weight | Source | Licence | fsType | Status |
|---|---|---|---|---|---|
| `assets/fonts/space_grotesk/SpaceGrotesk-Regular.ttf` (114 KB) | Space Grotesk 400 | github.com/floriankarsten/space-grotesk (upstream of Google Fonts) | SIL OFL 1.1 | 0 (installable) | VERIFIED |
| `assets/fonts/space_grotesk/SpaceGrotesk-Bold.ttf` (116 KB) | Space Grotesk 700 | same | SIL OFL 1.1 | 0 | VERIFIED |
| `assets/fonts/barlow_condensed/BarlowCondensed-Bold.ttf` (110 KB) | Barlow Condensed 700 | github.com/google/fonts | SIL OFL 1.1 | 0 | VERIFIED |
| `assets/fonts/*/OFL.txt` | licence texts | same repos | — | — | bundled and registered in `LicenseRegistry` |

The OFL permits commercial bundling and distribution. Conditions: ship the
licence (done) and don't sell the fonts on their own. Reserved Font Names apply
only to modified versions. We don't modify them.

## 6a. Game data (generated, original)

| File | Content | Origin | Licence | Status |
|---|---|---|---|---|
| `assets/levels/campaign_v1.json` (≈ 200 KB) | Campaign `main` v1: 100 levels, schema 1 | Original. Levels 1–10 handcrafted, 11–100 generated by `tool/generate_campaign.dart` (deterministic; `--check` reproduces it byte for byte) | Project-owned | VERIFIED by `tool/validate_campaign.dart` (`docs/CAMPAIGN_VALIDATION_REPORT.md`) |

Never hand-edit the campaign file. Change `tool/campaign/campaign_spec.dart`,
bump `campaignVersion`, regenerate, then re-validate.

## 7. Missing production artwork — PENDING (original work required)

| Group | Items | Notes |
|---|---|---|
| Tiles | straight, corner, T, cross; empty/blocked; locked overlay; light + dark; idle + powered | **Done procedurally** (Phase 5.1, D-048) |
| Board | board well, edge sockets, source/receiver mounts | |
| Power sources | battery/bolt source per circuit colour | V5 shows a bolt badge |
| Receiver devices | lamp, robot, fan, battery cell: **done procedurally** (Phase 5.1, inactive/active/wrong/completed × light/dark). Later kinds (V5 also shows orb, drone, rocket, satellite) still pending | **Original** illustrations, DESIGN_SYSTEM §8 |
| Booster icons | hammer, hint, free turn, undo, shuffle (+ disabled) | Original SVG |
| HUD icons | heart (full/empty/breaking), coin, star (empty/filled), padlock, settings | Original SVG |
| Level map | path, nodes (locked/current/complete + stars), sector labels, world art | Style TBD with GDD |
| Main menu illustration | V5 shows circuit + robot hero | Original |
| Effects | spark, glow, energy pulse, coin fly: **done procedurally** (Phase 5.1). Confetti/particles for later celebrations pending | Flame particles + small sprites |
| Store / marketing | Play 512 icon, 1024 × 500 feature graphic, screenshots, promo video | Marketing stage |
| Flutter developer splash | Composed from approved vectors + attribution | Next stage |

## 8. Missing audio — PENDING (original or commercially licensed)

| Category | Items |
|---|---|
| Tile | rotate, magnetic snap, locked-tile refusal |
| Circuit | connection made, power flow loop, device activation (per device family), all devices powered |
| Boosters | hammer strike/release, hint reveal, undo, shuffle, free turn |
| Economy | coin collect (single/stream), star 1/2/3 |
| Outcomes | victory jingle, failure (out of moves), heart loss, retry |
| UI | button tap, toggle, panel open/close, navigation |
| Music | menu/map loop, gameplay loop(s), victory sting |

Specs: OGG (Android) / M4A or AAC (iOS) or one cross-platform format chosen at
integration. Music −16 LUFS integrated, SFX peak-normalised to −3 dBFS, no
clicks at loop points. **The V5 video's audio is a creative reference only and
must not be extracted or shipped** (D-027).

## 8a. Signature assets (production since Phase 5.5, D-055; created in Phases 5.3–5.4)

Moved by `git mv` from `assets/design_lab/branding/` and `assets/audio/design_lab/`
in Phase 5.5, byte-identical. The production app and the design lab both load them.

| Asset | Dimensions / format | Use | Theme | Origin / licence |
|---|---|---|---|---|
| `assets/branding/logo/01-primary-logo.png` | 2048×1536 PNG | Splash and main menu | light | Byte-identical copy of `design-references/branding/` primary logo (approved brand file, verified with `cmp`). Not modified. |
| `assets/branding/logo/05-dark-background-logo.png` | 2048×1536 PNG | Splash and main menu | dark | Byte-identical copy of the approved dark-background logo. Not modified. |
| `assets/audio/sfx/{tap,rotate,snap,connect,junction,disconnect,device_on,wrong,invalid,booster,victory,failure,star,coin,heart_loss,retry,ui}.wav` | 17 files, 44.1 kHz mono 16-bit PCM WAV, 2–175 KB (about 0.03–2.0 s) | Game sound effects | both | **Original**. Synthesised by `tool/audio/generate_sfx.py` (numpy, fixed seed 54, reproducible). Phase 5.4 (D-054) added tap, invalid, failure and ui, balanced loudness by RMS, low-passed the buzzes and added a short synthetic room tail. No samples or third-party audio. Kept as the shipping sounds by owner decision (D-055: no sound designer). |
| `assets/audio/sfx/dev_*.wav` (charging_station, capacitor_bank, satellite, fusion_reactor, infinity_core, electric_motor, mining_drill, wind_turbine, maglev_gyro, plasma_turbine, helper_drone, robot_arm, solar_rover, maintenance_mech, star_shuttle, holo_sign, tesla_coil, plasma_globe, quantum_computer, laser_emitter) | 20 files, 44.1 kHz mono 16-bit PCM WAV, 22–116 KB (about 0.25–0.65 s), about 1 MB in all | Expansion device voices (Phase 17, D-072): played when the device is collected and when its album card opens | both | **Original**. Synthesised by `device_voices()` in `tool/audio/generate_sfx.py` (same primitives and seed; `--devices-only` regenerates them without touching the other sounds). No samples or third-party audio. |

Signature tiles, devices, map, boosters, icons and effects are procedural Canvas
drawing in `lib/game/board/` and `lib/shared/signature/`: original code with no
image files, kept as the shipping art by owner decision (D-055).

## 9. Temporary assets in the app

| Asset | Where | Replace with |
|---|---|---|
None. The Phase 0 smoke screen and probe square were deleted in Phase 5 (D-045).

Board, tiles, terminals, devices (lamp, fan, robot, battery), the power source and
HUD icons are original procedural Canvas drawings from design tokens.

Phase 5.5 retired the Phase 5.1 drawings below in favour of the Signature
art (§8a). Phase 5.1 had introduced:
- Precision Plate tiles (D-048);
- `DevicePainter` and `DeviceParts`, with integrated channel plates and
  active/wrong/celebrate states;
- the lock badge;
- the effects: snap, port flash, sparks, short zap, beads, tutorial guide, coin
  flight and heart loss.

These are code, not files. No image or audio files were added.

No placeholder images or audio files are in the repository.

## 10. Licensing status

| Asset group | Status |
|---|---|
| Brand package (logo, icon, splash) | Owned/approved by ElevateUrBox. Trademark search recommended (REQUIRES APPROVAL, owner action) |
| Fonts | SIL OFL 1.1, verified |
| V5 screenshots and video | Internal creative reference, not shipped |
| Future art and audio | Must be original or carry a commercial licence recorded here before merge |

## Phase 17 additions (D-072)

- **Expansion device artwork (20 devices):** code-drawn painters in
  `lib/game/board/sig_device_expansion_{a,b,c,d}.dart`, original, no files.
- **Device voices:** the 20 `dev_*.wav` files above, original synthesis.
- **Journey, Power Spin and CIRCUIT COMPLETE art:** code-drawn
  (`lib/features/journey/`, `lib/features/spin/`,
  `lib/shared/signature/sig_circuit_complete.dart`), no files.

## Phase 17 continuation (D-073)

No asset files were added. Everything below is original code-drawn art.

- **Looks (48 cosmetics):** materials and colours in
  `lib/app/theme/cosmetic_looks.dart`, previews in
  `lib/features/cosmetics/`, frame rings in
  `lib/shared/signature/sig_frame_ring.dart`, victory effects in
  `sig_victory_burst.dart`.
- **Achievement medals:** `lib/features/profile/sig_achievements.dart`,
  metals in `lib/app/theme/medal_colors.dart`.
- **Board feel, backdrop and reward motion:**
  `lib/game/board/sig_feel.dart`,
  `lib/shared/signature/sig_play_backdrop.dart`,
  `sig_reward_flight.dart`, `sig_shine.dart` and
  `lib/features/events/sig_crate_opening.dart`.
- **Commissioned illustration:** none. The production specification for
  the owner is in `docs/PHASE17_ART_DIRECTION.md` §5.

## Phase 18 illustrated art (D-074)

AI-assisted original artwork, approved by the owner (D-074): generated
with Figma AI image generation (model `gpt-image-2.5-flare`) in the
project's Figma file `UIgPoCtGFusyCksEfN26Cw` within the plan's included
credits, on 2026-12-14. No paid assets, no stock, no third-party
characters, no copied game art. Every source generation (Figma node,
date, prompt) is recorded in `tool/art/phase18_manifest.json`; raw
downloads are kept locally in `build/art18/raw/` (ignored). Files are
cut out and split with `tool/art/cutout.py` / `split_sheet.py` and
shipped as lossy WebP (quality 88, alpha).

| Folder | Files | Size | Pixels | Source generations (manifest name) | Used by |
|---|---|---|---|---|---|
| `assets/art/home/` | `island`, `sky_day`, `sky_night`, `prop_{solar,turbine,lab,dish,fusion,spire}` | 343 KB | 1024², 720×1080, 384² | `home_island_base`, `home_sky_day`, `home_sky_night`, `home_props_sheet` | Home island, sky backdrops |
| `assets/art/mascot/` | `idle`, `cheer`, `worried`, `point` | 136 KB | 640² | `mascot_idle_blank`, `mascot_poses_sheet` | Ohmi (eyes drawn in code) |
| `assets/art/devices/` | 31 files, one per `DeviceModel` name | 819 KB | 384² | `devices_sheet_1`…`5`, `rewards_sheet_1` (infinity core) | board receivers and source, album, detail, HUD |
| `assets/art/rewards/` | 5 boosters, coin, coin pile, coin pouch, coin vault, heart, 3 crates + open crate, star, trophy, ribbon, booster bundle, lives refill, deal box, spin rim, daily gift, calendar | 462 KB | 256², 384² | `boosters_sheet`, `rewards_sheet_1`, `celebrate_sheet`, `store_sheet` | store, rewards, celebrations (18.5–18.6) |
| `assets/art/worlds/` | `world_01`…`world_20`, `world_locked`, `world_gate`, `beacon`, `signpost` | 761 KB | 384² | `worlds_sheet_1`…`4` | world picker, map header, distant island on Home; level map scenery, milestone gate and landmarks (Phase 18.11) |

Concept studies (`mascot_wave_concept`, `study_a_ceramic_lab`,
`study_b_midnight_workshop`, `study_c_diorama_island`) are not shipped;
they are kept as evidence in `build/evidence/phase18/art_direction/`.

### Phase 18.11 derived art (D-077)

| File | Pixels | Size | Provenance | Used by |
|---|---|---|---|---|
| `assets/art/rewards/ribbon.webp` | 512² | 19 KB | Same approved `celebrate_sheet` ribbon (D-074), re-cut at 512 px instead of 384 px with `tool/art/split_sheet.py --size 512` for a sharper title ribbon Phase 18D: left tail restored by `tool/art/repair_ribbon_tail.py` (the sheet cut it at the edge; rebuilt from the ribbon's own right tail, mirrored, canvas widened and scaled back; 24 KB). | Normal victory (blue) |
| `assets/art/rewards/ribbon_hard.webp` | 512² | 18 KB | **Derived** from `ribbon.webp` by `tool/art/recolour_ribbon.py`: only the blue cloth is re-hued to burnt orange and darkened (value × 0.8) so the white title keeps 5.2:1 contrast; trim, shading and alpha unchanged. Deterministic Phase 18D: left tail restored by `tool/art/repair_ribbon_tail.py` (the sheet cut it at the edge; rebuilt from the ribbon's own right tail, mirrored, canvas widened and scaled back; 24 KB). | Hard victory |
| `assets/art/rewards/ribbon_super.webp` | 512² | 19 KB | **Derived** the same way: cloth re-hued to violet (white title 4.8:1 on average) Phase 18D: left tail restored by `tool/art/repair_ribbon_tail.py` (the sheet cut it at the edge; rebuilt from the ribbon's own right tail, mirrored, canvas widened and scaled back; 24 KB). | Super Hard victory |

| `assets/art/home/prop_turbine_tower.webp` | 384² | 14 KB | **Derived** from the approved `prop_turbine.webp` (D-074) by `tool/art/split_turbine.py`: the blades are removed in the rotor's own plane and the few covered tower and nacelle pixels are filled from their nearest painted neighbours. Deterministic | Home island (static layer) |
| `assets/art/home/prop_turbine_rotor.webp` | 384² | 6 KB | **Derived** the same way: the blades and nose cone only, turned by `IslandRotorMath` | Home island (live layer) |

No new generations and no Figma credits were used for these files.

### Phase 18.8 music (D-075)

| File | Format | Use | Provenance |
|---|---|---|---|
| `assets/audio/music/lab_loop.ogg` | Ogg Vorbis q4, stereo 44.1 kHz, 45.7 s seamless loop, 345 KB, peak −6 dBFS, about −20 dBFS RMS | Optional background music (Settings → Music) | **Original.** Synthesised from sine primitives by `tool/audio/generate_music.py` (deterministic; no samples, no third-party audio, no AI audio). 84 BPM, D major with Lydian colour: pads, sub bass, plucked arpeggio, glass bell, synthetic ping-pong echo. |
| `assets/audio/music/layer_home.ogg` | Ogg Vorbis q3, stereo 44.1 kHz, 45.7 s seamless loop locked to `lab_loop.ogg`, 254 KB | Adaptive music layer for Home: warm slow lead melody over the Lab Loop chords (Phase 18F) | **Original.** Synthesised from sine and noise primitives by `tool/audio/generate_music_18f.py` (deterministic; no samples, no third-party or AI audio). Same 84 BPM, bars and chords as Lab Loop. |
| `assets/audio/music/layer_tension.ogg` | Ogg Vorbis q3, stereo 44.1 kHz, 45.7 s seamless loop locked to `lab_loop.ogg`, 169 KB | Adaptive music layer for Hard/Super Hard puzzles: low root-and-fifth drone with slow tremolo and a quiet shimmer (Phase 18F) | **Original.** Synthesised from sine and noise primitives by `tool/audio/generate_music_18f.py` (deterministic; no samples, no third-party or AI audio). Same 84 BPM, bars and chords as Lab Loop. |
| `assets/audio/music/layer_pulse.ogg` | Ogg Vorbis q3, stereo 44.1 kHz, 45.7 s seamless loop locked to `lab_loop.ogg`, 213 KB | Adaptive music layer for the last few moves: restrained heartbeat with soft off-beat ticks (Phase 18F) | **Original.** Synthesised from sine and noise primitives by `tool/audio/generate_music_18f.py` (deterministic; no samples, no third-party or AI audio). Same 84 BPM, bars and chords as Lab Loop. |
| `assets/audio/music_ios/{lab_loop,layer_home,layer_tension,layer_pulse}.m4a` | AAC 160 kbps, stereo 44.1 kHz, 45.7 s, about 928 KB each | The same four loops for iOS only (D-100); not bundled on Android | **Original.** Encoded from the Ogg files above by `tool/audio/convert_music_ios.sh`; same length to the sample. |

## Phase 18B reward machines (D-079)

Generated within the owner's included Figma AI credits (memory/D-074
approval: no purchased credits), file `UIgPoCtGFusyCksEfN26Cw`, model
`gpt-image-2.5-flare`; prompts and node ids in `tool/art/phase18_manifest.json`.
Raw generations stay in `build/art18/raw/` (gitignored). Every file is
original; no reference game asset was supplied to or copied by the model.

| Folder / files | Pixels | Size | Source generation (manifest name) | Processing | Used by |
|---|---|---|---|---|---|
| `assets/art/spin/{rotor,reactor,pointer,pedestal}.webp` | 768², 512² | 164 KB | `spin_rotor`, `spin_parts` | `tool/art/split_gaps.py` (split at empty columns), `tool/art/dehalo.py` (colour-to-alpha from white + pale fringe) | Power Spin machine (`SigSpinMachine`): rotor turns, prizes drawn on its faces in code |
| `assets/art/rewards/crate_{spark,charge,surge}_{base,lid}.webp` | 512 wide | 284 KB | `crate_spark_layers`, `crate_charge_layers`, `crate_surge_layers` | `tool/art/crate_layers.py` (base/lid split at one scale, seat geometry, generated interior haze removed); Spark base also `tool/art/darken_shadow.py` (the generated floor shadow was lit white; it becomes a dark soft shadow, alpha kept) | Crate opening: the lid is a separate layer that lifts; the base never warps |
| `assets/art/achievements/{circuit_runner,perfectionist,star_collector,device_collector,world_powerer,spark_veteran,lucky_spinner,style_maker}.webp` | 384² | 204 KB | `achievement_sheet` | `split_gaps.py --share 0.12`, `dehalo.py --no-fringe` (keeps the white ceramic), then `darken_shadow.py --solid --margin 3 --keep-main` (white floor shadows become dark soft shadows; Circuit Runner also `--cut-below 0.845` for a stray drip) | Profile achievement emblems |

| File | Format | Use | Provenance |
|---|---|---|---|
| `assets/audio/sfx/{wheel_charge,wheel_tick,wheel_land,crate_land,crate_charge,lock_release,crate_open,reward_reveal,purchase,collect}.wav` | 10 files, 44.1 kHz mono 16-bit PCM WAV, 3–113 KB (0.035–1.3 s), 520 KB in all | Power Spin charge/spoke tick/landing; crate landing, charge, latch release, lid burst; reward item reveal; store purchase; collection | **Original.** Synthesised by `tool/audio/generate_sfx_18b.py` from the primitives of `generate_sfx.py` (same fixed seed; loudness families QUIET/MID/LOUD). No samples, no third-party or AI audio. |

## Phase 18C scenes, workshop and badges (D-083)

Generated within the owner's included Figma AI credits (no purchased
credits), file `UIgPoCtGFusyCksEfN26Cw`, model `gpt-image-2.5-flare`;
prompts and node ids in `tool/art/phase18_manifest.json`. Raw generations
stay in `build/art18/raw/` (gitignored). Every file is original; no
reference game asset was supplied to or copied by the model. Two Ohmi pose
sheets were generated and **rejected** (identity drift); they are not in
the app.

| File | Pixels | Size | Manifest name | Processing | Used by |
|---|---|---|---|---|---|
| `assets/art/scenes/spin_chamber.webp` | 1024×1536 | 128 KB | `spin_chamber` | resized, WebP q84 | Power Spin Generator backdrop |
| `assets/art/scenes/crate_bay.webp` | 1024×1536 | 97 KB | `crate_bay` | resized, WebP q84 | Energy Crate charging bay |
| `assets/art/scenes/discovery_lab.webp` | 1024×1536 | 74 KB | `discovery_lab` | resized, WebP q84 | Device Discovery Lab |
| `assets/art/scenes/store_workshop.webp` | 1200×800 | 109 KB | `store_workshop` | resized, WebP q84 | Workshop header, confirmation stage |
| `assets/art/scenes/power_charge_lab.webp` | 1024×1536 | 123 KB | `power_charge_lab` (Phase 18E, Figma node 7:2, same file and model, 2026-12-20) | WebP q84 | POWER CHARGE generator lab: three empty charge chambers and a dim core; fills, currents and lights are drawn in code |
| `assets/art/store/{coin_canister,coin_chest}.webp` | 384² | 57 KB | `store_products` | `tool/art/split_sheet.py` | Coin packs (1200, 3000) |
| `assets/art/store/surge_bundle.webp` | 384² | 27 KB | `store_products` | same | Surge Bundle banner |
| `assets/art/store/delivery_machine.webp` | 384² | 23 KB | `store_products` | same | Purchase delivery |
| `assets/art/store/{coin_reactor,booster_toolkit}.webp` | 384² | 57 KB | `store_products` | same | **Bundled, not yet used** (no product of that size; booster toolkit header not built) |
| `assets/art/badges/journey_pylon.webp` | 384² | 17 KB | `badges_18c` | same | Journey Claim All source |
| `assets/art/badges/{badge_discovery,badge_collection,medal_bronze,medal_silver,medal_gold}.webp` | 384² | 91 KB | `badges_18c` | same | **Bundled, not yet used** (achievement medals and Home badges are remaining work) |

### Phase 18C Part 2 additions (D-088)

One more generation within the included credits (node `6:2`, manifest
`milestone_store_18c2`), split with `tool/art/split_sheet.py --cols 2
--rows 2 --size 384`. Raw sheet: `build/art18/part2/` (gitignored).

| File | Pixels | Size | Manifest name | Processing | Used by |
|---|---|---|---|---|---|
| `assets/art/store/remove_ads.webp` | 384² | 20 KB | `milestone_store_18c2` | `tool/art/split_sheet.py` | Remove Ads card |
| `assets/art/badges/crest_super_hard.webp` | 384² | 29 KB | same | same | Super Hard CIRCUIT COMPLETE plate |

The sheet's world trophy and sector gate are **not bundled**: the world
and sector cards already show the next island and the sector network
(the owner's concept), so they stay in `build/art18/part2/out/` only.

### Phase 18C Part 2 sounds (D-089)

Original, synthesised from the project's own sine/noise primitives with a
fixed seed (`python tool/audio/generate_sfx_18c2.py`); 16-bit mono
44.1 kHz, RMS-normalised with a 0.89 peak limit. Played only through
`SigFeedback`, so the Sound setting silences them.

| File | Length | Size | Source | Cue |
|---|---|---|---|---|
| `assets/audio/sfx/victory_hard.wav` | 1.31 s | 112 KB | `tool/audio/generate_sfx_18c2.py` | Hard level fanfare (victory start) |
| `assets/audio/sfx/victory_super_hard.wav` | 1.54 s | 132 KB | `tool/audio/generate_sfx_18c2.py` | Super Hard fanfare: lightning crack and violet arpeggio |
| `assets/audio/sfx/moves_gain.wav` | 0.79 s | 68 KB | `tool/audio/generate_sfx_18c2.py` | Out of Moves recovered: bolt reaches the counter |
| `assets/audio/sfx/delivery_belt.wav` | 0.90 s | 77 KB | `tool/audio/generate_sfx_18c2.py` | Delivery machine motor and belt (start of delivery) |
| `assets/audio/sfx/pylon_charge.wav` | 1.20 s | 103 KB | `tool/audio/generate_sfx_18c2.py` | Journey pylon charging (Claim All) |
| `assets/audio/sfx/pylon_burst.wav` | 1.04 s | 90 KB | `tool/audio/generate_sfx_18c2.py` | Journey pylon burst as rewards appear |
| `assets/audio/sfx/lab_switch.wav` | 0.78 s | 67 KB | `tool/audio/generate_sfx_18c2.py` | Discovery Lab: Ohmi throws the switch |
| `assets/audio/sfx/lab_lamp.wav` | 0.75 s | 64 KB | `tool/audio/generate_sfx_18c2.py` | Lab: lamps light (original lamps) |
| `assets/audio/sfx/lab_fan.wav` | 1.10 s | 94 KB | `tool/audio/generate_sfx_18c2.py` | Lab: fans spin up |
| `assets/audio/sfx/lab_generator.wav` | 1.20 s | 103 KB | `tool/audio/generate_sfx_18c2.py` | Lab: generators and cells charge |
| `assets/audio/sfx/lab_robot.wav` | 0.72 s | 62 KB | `tool/audio/generate_sfx_18c2.py` | Lab: robots wake |

### Phase 18D sounds (D-090)

Original, synthesised from the same primitives (`python
tool/audio/generate_sfx_18d.py`); 16-bit mono 44.1 kHz, RMS-normalised
with a 0.89 peak limit, low-passed so none is sharp. Played only through
`SigFeedback`.

| File | Length | Size | Source | Cue |
|---|---|---|---|---|
| `assets/audio/sfx/device_chain.wav` | 0.82 s | 71 KB | `tool/audio/generate_sfx_18d.py` | Second device lit by one move (device_on a major third up) |
| `assets/audio/sfx/device_chain_high.wav` | 0.82 s | 71 KB | `tool/audio/generate_sfx_18d.py` | Third and later devices of one move (a fifth up, faint sparkle) |
| `assets/audio/sfx/moves_low.wav` | 0.14 s | 12 KB | `tool/audio/generate_sfx_18d.py` | Three or two moves left: soft low-passed tock |
| `assets/audio/sfx/moves_last.wav` | 0.62 s | 53 KB | `tool/audio/generate_sfx_18d.py` | Last move: gentle two-note fall |
| `assets/audio/sfx/sector_complete.wav` | 1.75 s | 151 KB | `tool/audio/generate_sfx_18d.py` | Sector Complete: module locks, rising arpeggio |
| `assets/audio/sfx/world_complete.wav` | 2.90 s | 250 KB | `tool/audio/generate_sfx_18d.py` | World Complete and campaign finale: reactor swell, burst, wide chord |
| `assets/audio/sfx/connect_blue.wav` | 0.37 s | 32 KB | `tool/audio/generate_sfx_18e.py` | Electric Blue connection: crisp zap with a bright click |
| `assets/audio/sfx/connect_orange.wav` | 0.57 s | 49 KB | `tool/audio/generate_sfx_18e.py` | Solar Orange connection: warm, lower, rounder |
| `assets/audio/sfx/connect_green.wav` | 0.53 s | 46 KB | `tool/audio/generate_sfx_18e.py` | Plasma Green connection: smooth sine sweep |
| `assets/audio/sfx/connect_purple.wav` | 0.80 s | 69 KB | `tool/audio/generate_sfx_18e.py` | Quantum Purple connection: zap ringing into a fifth |
| `assets/audio/sfx/connect_red.wav` | 0.47 s | 41 KB | `tool/audio/generate_sfx_18e.py` | Reactor Red connection: deeper sweep with a sub body (no error buzz) |
| `assets/audio/sfx/connect_cyan.wav` | 0.57 s | 49 KB | `tool/audio/generate_sfx_18e.py` | Cryo Cyan connection: zap with a shimmering glint |
| `assets/audio/sfx/connect_gold.wav` | 0.83 s | 72 KB | `tool/audio/generate_sfx_18e.py` | Golden Energy connection: harmonic bell chime (no coin jingle) |
| `assets/audio/sfx/connect_pink.wav` | 0.50 s | 43 KB | `tool/audio/generate_sfx_18e.py` | Fusion Pink connection: rising sweep that bends up |
| `assets/audio/sfx/charge_fill.wav` | 1.40 s | 121 KB | `tool/audio/generate_sfx_18e.py` | POWER CHARGE chamber filling: rising hum with bubbles |
| `assets/audio/sfx/charge_milestone.wav` | 0.92 s | 79 KB | `tool/audio/generate_sfx_18e.py` | POWER CHARGE milestone light: three-note chime |
| `assets/audio/sfx/charge_complete.wav` | 2.10 s | 181 KB | `tool/audio/generate_sfx_18e.py` | POWER CHARGE fully charged: swell, burst, held chord |
| `assets/audio/sfx/connect_long.wav` | 0.65 s | 56 KB | `tool/audio/generate_sfx_18f.py` | Tier 2: a long run reaching its end; a zap a fifth up with a soft bell |
| `assets/audio/sfx/power_surge.wav` | 1.06 s | 91 KB | `tool/audio/generate_sfx_18f.py` | Tier 3 / POWER SURGE: ascending C-E-G-C arpeggio over a filtered burst |
| `assets/audio/sfx/circuit_complete.wav` | 1.58 s | 136 KB | `tool/audio/generate_sfx_18f.py` | Tier 4: the completing move; rising sweep resolving on a C major chord |
| `assets/audio/sfx/moment_perfect.wav` | 1.76 s | 151 KB | `tool/audio/generate_sfx_18f.py` | PERFECT CIRCUIT! signature: gold bell fifth resolving up an octave |
| `assets/audio/sfx/moment_overcharged.wav` | 1.95 s | 168 KB | `tool/audio/generate_sfx_18f.py` | OVERCHARGED! signature: electric rising zap into a held D major chord |
| `assets/audio/sfx/moment_accent.wav` | 0.87 s | 74 KB | `tool/audio/generate_sfx_18f.py` | Other victory achievements: quick two-note lift |
| `assets/audio/sfx/tap_2.wav` | 0.02 s | 2 KB | `tool/audio/generate_sfx_18f.py` | Touch-down tick, version 2 (rotation) |
| `assets/audio/sfx/tap_3.wav` | 0.02 s | 2 KB | `tool/audio/generate_sfx_18f.py` | Touch-down tick, version 3 (rotation) |
| `assets/audio/sfx/rotate_2.wav` | 0.12 s | 10 KB | `tool/audio/generate_sfx_18f.py` | Tile rotation swish, version 2 |
| `assets/audio/sfx/rotate_3.wav` | 0.12 s | 10 KB | `tool/audio/generate_sfx_18f.py` | Tile rotation swish, version 3 |
| `assets/audio/sfx/snap_2.wav` | 0.06 s | 5 KB | `tool/audio/generate_sfx_18f.py` | Magnetic snap, version 2 |
| `assets/audio/sfx/snap_3.wav` | 0.06 s | 5 KB | `tool/audio/generate_sfx_18f.py` | Magnetic snap, version 3 |
| `assets/audio/sfx/streak_step.wav` | 0.72 s | 62 KB | `tool/audio/generate_sfx_18f.py` | An OVERCHARGE cell fills: rising fourth on a soft bell |
| `assets/audio/sfx/world_light.wav` | 1.53 s | 131 KB | `tool/audio/generate_sfx_18f.py` | A Living World object comes on: low hum into a warm major sixth |

Mix pass (Phase 18D): `snap.wav` and `junction.wav`, heard on almost every move, are low-passed at 5 kHz at the same loudness by `soften()` in the same script (energy above 4 kHz 30 % → 9 % and 54 % → 30 %).

Softening pass (Phase 18F.1 §13.1): `tap`, `tap_2`, `tap_3`, `rotate`,
`rotate_2`, `rotate_3`, `snap`, `snap_2`, `snap_3` and `junction` are
regenerated by `tool/audio/generate_sfx_18f1.py` (run it **after**
`generate_sfx.py`, `generate_sfx_18d.py` and `generate_sfx_18f.py`, which
write earlier versions of the same files). Original, synthesised, same RMS
families: rounded 4–8 ms attacks, click partials lowered to 1.2–1.6 kHz, a
short ~300 Hz body, gentler low-pass filters; energy above 5 kHz 1–22 % →
0–4 %. Sizes and durations unchanged within 1 KB.
