# SNAP CIRCUIT — Brand Guidelines

_Status: **APPROVED** brand identity (owner, 2026-12-12). Source package:
`design-references/branding/` (read-only). Technical validation:
`docs/ASSET_INVENTORY.md`. Design tokens: `docs/DESIGN_SYSTEM.md`._

## 1. Official identity

| Item | Value |
|---|---|
| Game name | **SNAP CIRCUIT** (always uppercase in the logo; "SNAP CIRCUIT" in text) |
| Tagline | **ROTATE. CONNECT. IGNITE.** |
| Developer | **ElevateUrBox** |
| Developer website | **https://elevateurbox.com** |
| Mandatory attribution | **Created by elevateurbox.com** (exact text) |
| Android application id | `com.elevateurbox.snapcircuit` |
| iOS bundle id | `com.elevateurbox.snapcircuit` |
| Platforms | iOS, Android (portrait) |
| Genre / audience | Premium electrical circuit puzzle game, teens 13+ and adults |

In code these come from `AppConstants` (`lib/core/constants/app_constants.dart`). Never retype them.

## 2. Developer attribution — "Created by elevateurbox.com"

The attribution is **mandatory** and must look premium and deliberate, never like a watermark.

| Placement | Treatment | Status |
|---|---|---|
| Studio intro at launch (Flutter, right after the native launch screen) | Typographic: the exact text in Space Grotesk on Midnight Navy with one line of current drawn beneath, about 1 s, then a fade to the SNAP CIRCUIT logo beat. No studio logo exists, so none is invented. Never attached to the logo lockup | DONE (D-060) |
| Main menu / Home hub | **Not shown** (owner decision D-060). Returning from gameplay never replays the intro | DONE (D-060) |
| Settings → About | Attribution line plus a tappable link to `https://elevateurbox.com` (opens the external browser), version and build, licences button | PENDING (link needs `url_launcher`, see DECISIONS D-025) |
| Credits screen | Heading "Created by elevateurbox.com", then team/asset/font credits | PENDING |
| Game website, store listings, marketing graphics, promo videos | End card or footer, same exact text | PENDING (marketing stage) |
| Project documentation | README, this file, PRE_DEVELOPMENT_REPORT | DONE |

Rules:
- Use the exact string. Do not change case, abbreviate, or add "by ElevateUrBox ©" variants inside the attribution line. A separate © line is fine.
- **Never** attach the attribution to the logo lockup. It is always a separate element (brand README rule).
- **Never** show it on the gameplay screen over or near the board, boosters, counters or HUD.
- Minimum size 11 sp. It must meet WCAG AA contrast (4.5:1) against its background.

## 3. Approved logo variants

| # | Variant | Use on | Background |
|---|---|---|---|
| 01 | Primary stacked logo | Light or pale backgrounds (`#F3F4EF`, `#FFFFFF`) | Transparent |
| 02 | Standalone circuit-S symbol | Small branding on light backgrounds | Transparent |
| 03 | Mobile app icon 1024 | App icon, and the symbol on dark | Opaque Midnight Navy |
| 04 | Horizontal logo | Headers and banners on light backgrounds | Transparent |
| 05 | Dark-background logo | Marketing on Midnight Navy | Opaque `#080F1E` |
| 06 | Light-background logo | Marketing on white | Opaque `#FFFFFF` |
| 07 | Monochrome black | One-colour print, light backgrounds | Transparent |
| 08 | Monochrome white | One-colour on dark/photographic backgrounds | Transparent |
| 09 | Developer splash 1080 × 1920 | Splash reference composition | Opaque navy |

**Production derivatives** (`assets/branding/derivatives/`, D-020). Same
geometry, proportions and colours. Only the background or placement differs:

| Derivative | Why it exists |
|---|---|
| `logo-stacked-on-dark.svg` | 05 without its navy rectangle, for dark UI surfaces such as `#111923`, where an opaque navy box would show |
| `logo-horizontal-on-dark.svg` | 04 with navy → white, exactly the mapping approved in 05 vs 01 |
| `symbol-on-dark.svg` | Symbol in 03 colours (blue + white S), transparent |
| `android-adaptive-foreground.svg` | Symbol scaled into the Android adaptive-icon safe zone |
| `android-adaptive-monochrome.svg` | Single-colour layer for Android 13+ themed icons |

### Light vs dark usage in the app

| Theme | Full logo | Symbol only |
|---|---|---|
| Light | 01 (stacked) / 04 (horizontal) | 02 |
| Dark | `logo-stacked-on-dark` / `logo-horizontal-on-dark` | `symbol-on-dark` |

Never put 01/02/04 on dark surfaces: the navy inner S and wordmark disappear (verified, ASSET_INVENTORY §3).

## 4. Construction, clear space and minimum size

- The symbol is built on a 240-unit grid. The title lettering is custom vector geometry, not a font. **Never retype "SNAP CIRCUIT" in a font to imitate the logo.**
- **Protect the negative spaces:** the two circuit-terminal holes and the gap between the outer bracket and the inner S.
- **Clear space:** at least **x** on every side, where x = the terminal ring diameter (= ¼ of the symbol height). The approved exports use more. Keep that generous spacing.
- **Minimum sizes** (validated by down-sampling, ASSET_INVENTORY §3):

| Variant | Digital minimum | Notes |
|---|---|---|
| Symbol (02 / 03 / on-dark) | 24 px tall | 16 px only for favicons. Terminals merge below 20 px |
| Horizontal logo (04) | 160 px wide | Wordmark unreadable below ~120 px |
| Stacked logo (01/05/06) | 120 px wide | Wordmark unreadable below ~96 px |

## 5. App icon

- **Source (since D-060):** the owner-selected Concept A "Circuit Snap" artwork, `design-references/app-icon-v2/snap_circuit_icon.png` (1254 px, opaque, square, no pre-rounded corners): cobalt, white and orange circuit tiles, cyan conductors, a rotating tile and a central spark. The OS applies its own mask. The artwork is only resized and padded with its own edge colour, never redrawn or recoloured. The earlier icon from brand asset 03 is retired as the launcher icon; 03 stays part of the brand package.
- **iOS:** all AppIcon sizes resized from a 1024 master. No alpha (App Store requirement).
- **Android:** adaptive icon: background `#000821` (the artwork's own edge colour) and a foreground carrying the artwork at 76 of 108 dp, so it always fills the visible mask. Round masks trim the outer tile corners, as with any square design. No monochrome themed layer: none is approved for this artwork, so Android 13+ shows the full-colour icon. Legacy square PNGs (API < 26) are the full artwork.
- **Store:** `store_assets/icon/app-icon-1024.png` (square master) and `play-store-icon-512.png` (Google Play listing).
- **Regenerate** with `python scripts/branding/generate_app_icons.py`. Never edit icon PNGs by hand.
- Store listings need extra exports: Google Play 512 × 512 icon and 1024 × 500 feature graphic, App Store screenshots. Produce them from the approved SVGs when the store stage starts.

## 6. Colour

| Name | Hex | Role |
|---|---|---|
| Electric Blue | `#0066FF` | Brand primary, logo bracket, primary buttons |
| Midnight Navy | `#080F1E` | Logo ink, app icon, splash and launch screens |
| White | `#FFFFFF` | Logo on dark, text on blue |
| Black | `#000000` | Monochrome logo only |

UI palette and semantic roles (gold, orange, green, red, violet, V5 neutrals) are in DESIGN_SYSTEM §2.

## 7. Typography

- **Logo:** custom outlined geometry. Never substitute a font.
- **Space Grotesk** (400/700): UI text, descriptions, settings, and the splash attribution (as in 09).
- **Barlow Condensed** (700): headings, level numbers, scores, counters.
- Both use SIL OFL 1.1, are bundled locally, and their licences are registered in-app (D-021).

## 8. Incorrect usage — do not

1. Stretch, squash, skew or rotate the logo or symbol.
2. Redraw, re-letter or "improve" the geometry, or swap the S for a lightning bolt.
3. Add gradients, drop shadows, glows, bevels or outlines (brand README rule). In-game electrical glow effects apply to gameplay elements, **never to the logo**.
4. Recolour outside the approved schemes (blue + navy, blue + white, all black, all white).
5. Place 01/02/04 (navy ink) on dark backgrounds, or 05/06 (opaque boxes) on mismatched backgrounds.
6. Fill the terminal holes or close the gap between the bracket and the inner S.
7. Attach "Created by elevateurbox.com" to the lockup.
8. Use the logo as a gameplay watermark or put it on top of the board.
9. Use a raster export when a vector or higher-resolution export is available.
10. Use the V5 Unity screenshot "S" mark. It is superseded by this package.

## 9. Marketing

- Store, website and promo material use the approved logos and the exact attribution.
- Promo video end card: logo (05 on navy), tagline, "Created by elevateurbox.com".
- **Trademark:** the brand README recommends a trademark clearance search before commercial registration. Owner action, not yet done.
