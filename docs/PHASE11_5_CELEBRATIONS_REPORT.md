# Phase 11.5: Milestone Celebrations (owner request, D-065)

_2026-12-13 · branch `feature/post-5.5-commercial-development`_

## 1. What was built

| Area | Delivered |
|---|---|
| Device unlock | NEW DEVICE UNLOCKED overlay. The real device artwork stands dark, energy arcs charge it, it ignites (flash, sparks, rotating rays, glow), then shows its name, flavour text and collection progress (c / 10) with CONTINUE and VIEW COLLECTION (opens Home → Devices). |
| Sector unlock | SECTOR UNLOCKED overlay. The real sector name, level range, and a power network of all sectors: earlier sectors lit, current flowing into the new node that shows its milestone device. Segmented sector progress, ENTER SECTOR. |
| Event / campaign | The same system: EVENT COMPLETE (event title) and NETWORK RESTORED / CAMPAIGN COMPLETE (levels and stars). |
| Queue | Simultaneous unlocks play in order (device → sector → event → campaign) with "1 OF n". |
| Triggers | After the victory sequence finishes or is skipped, at NEXT before the interstitial break, and on Home when something is still pending. Never during play. |
| Sound, haptics | `connect` while charging, `deviceOn` at ignition (`victory` for the campaign), `star` as details land; all through the settings-aware feedback, so muted sound and disabled haptics are honoured. |
| Accessibility | A tap skips to the complete card; reduced motion shows the complete card with a single sound. Light and Dark themes; layout fits 320×640 to 412×915. |
| Home / Level Map | Both already derive from the saved progress (collected devices, lit sector windows, unlocked nodes), so they update with the same save write. |

## 2. Rules and guarantees

- **Source:** `Milestones.achieved` (pure Dart) derives milestones from the
  persisted progress and events only.
- **Exactly once:** the keys (`device:<name>`, `sector:<n>`, `event:<id>`,
  `campaign`) are written to `PlayerState.celebrated` and saved **before**
  the overlay opens. A crash, kill or interruption mid-animation never
  replays one; replays of earlier levels cannot add new keys.
- **Upgrades:** save v7. The v6 → v7 migration sets `celebrated` to null and
  the codec back-fills every milestone already reached, so updating players
  see no flood of old celebrations.
- **No economy change:** celebrations grant nothing; Victory rewards are
  unchanged and already saved before any celebration appears.

## 3. Verification

| Check | Result |
|---|---|
| `dart format` / `flutter analyze` | 0 changed / No issues found |
| `flutter test` | **860 passed** (6 milestone rule tests, 9 celebration widget tests, save v7 migration, back-fill and invalid-input tests) |
| Emulator (Pixel 10 API 37, test id, `--keep-app-running`) | `integration_test/phase11_5_celebrations_test.dart` passed in Light and Dark: real board taps win level 10 → BASIC LAMP device card → RELAY YARD sector card → back to Victory, and `celebrated == {device:lamp, sector:1}` |

Widget tests cover eligibility, duplicate prevention, persistence before
display, skip (animation interruption), simultaneous unlocks (queue order),
reduced motion and no popups for already-celebrated saves.

## 4. Evidence (`build/evidence/phase11_5/`, gitignored)

- `screens/p115_0[1-6]_*_{light,dark}.png`: integration-test captures of the
  win → device card → sector card → victory flow in both themes, and
  `p115_contact.png` (contact sheet). The capture API freezes the surface,
  so these show finished cards.
- `video/p115_celebration_light.mp4`: an 18 s screen recording of the live
  reveal on the emulator (win, charge, ignition, details, actions).
- `p115_reveal_frames.png`: four full-resolution frames from that
  recording: dark device with charge arcs, ignition, details, actions.

## 5. Known limits and pending items

- The OPPO A72 is disconnected; this phase was verified on the emulator
  only. Added to the hardware queue.
- The recording-mode run (`--dart-define=P115_RECORD=true`) was stopped
  during the Dark pass; the Dark flow itself passed in the screenshot run.
