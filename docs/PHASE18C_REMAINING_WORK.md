# Phase 18C — Remaining work

Ordered by the brief's priorities. Each item is honest about why it is
open.

## P1

- **Surge crate on device.** The emulator crate scene used a Charge crate;
  Surge (multi-stage, double ring, kick) is verified in host renders and
  tests only.
- **Physical phone review** of every P1 scene (frame timing, haptics,
  colour, text size). Needs owner authorisation (OPPO not touched).

## P2

- **Ohmi new pose art** (A1, A4 in the asset manifest). Ohmi's new acts
  are code-driven variations of the four approved poses.
- **Out of Moves Ohmi visibility.** The face is now "thinking", and "sad"
  after a life is spent, but the peek height is unchanged because a
  higher peek would cut into the board clearance fixed for L140 in 18B.
  A redesign of the failure panel is needed to show more of Ohmi.
- **Victory refinement** (L140, L268, L269, five-device and Super Hard at
  320/360/390/412): not changed in 18C; L269 recorded on the emulator only.
- **Power Events cards and headers:** not reworked in 18C.
- **Discovery Lab at 320×568:** the device name overlaps the platform base
  (legible, no overflow). A compact layout could shrink the stage.
- **Other milestones** (sector, world, landmark, event, campaign) still use
  the celebration card.

## P3

- **World islands at 768 px** (A2): blocked on reference-image generation.
- **Achievement medals and Home badges** with the new medal frames.
- **Audio §13:** no new cues, variation, pooling or ducking were added in
  18C; scenes reuse the 18B cues (wheel charge/tick/land, crate, reward
  reveal, purchase, collect). No audio was recorded.
- **Recordings:** 8 of the 32 requested clips exist (spin, crate, store
  purchase, device lab, journey, out of moves, home idle, victory Super
  Hard) plus the showcase. Missing: light theme, 320 dp devices,
  background/resume, interrupts, rapid taps, reduced motion on device.
- **Interrupt and lifecycle tests on device** (background/resume during a
  scene, rapid taps). Widget tests cover skip and single-close; device
  runs do not.
