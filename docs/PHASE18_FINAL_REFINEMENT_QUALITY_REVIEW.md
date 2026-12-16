# Phase 18.11: Quality review

_2026-12-16. Self-review against the 18.11 brief. Technical completion
and visual acceptance are separate; acceptance is the owner's. No
category score is claimed: the brief asks for evidence, and the device
evidence (recordings, frame timing) is missing (report §6)._

## 1. By area

| Area | Evidence | Assessment |
|---|---|---|
| Victory distinction | `screenshots/victory_*`, 6 full screens from real play; direction approved by the owner | Three treatments are clearly different at a glance: colour, ribbon, title, effects, Ohmi's face. Not yet seen in motion on a device. |
| Failure | `screenshots/failure_*`, full screens; flow tests | Clear and honest: what is missing, what Retry costs, lives left. The crack-after-deduction order is tested. |
| Booster tray at victory | test | Fixed and tested. |
| Living Home | `home/` two moments | Rotor, lights, falls and clouds read well in both themes in stills. Motion quality is unverified on a device. |
| Journey preview | test at 240 dp | The level is never cut. |
| Map | `map/` + before | Far richer than before: landmarks, world island, milestone tiers, powered route. The world-gate tier is strong; the checkpoint landmark repeats every checkpoint (alternating two designs), which may feel repetitive over long sessions. |
| HUD readability | `gameplay/` 24 renders | No overlap at 360 dp on 7×7. Edge devices on 7×7 at 360 dp are small (about 22 dp) but distinct by shape and colour. |
| Ohmi | `rewards/` renders | Present at every celebration and at the crate. Absent from the board during play, by choice. |
| Celebrations art | `rewards/devices_contact_sheet.png`, sector and world cards | All 30 device unlocks use the illustrated powered art; the world unlock is now the grandest card. Fixed a reduced-motion case that could keep the code icon. |
| Store / rewards | copy audit | No misleading wording. No visual change this phase. |

## 2. Known weaknesses

1. No real-time evidence of any 18.11 animation (recordings missing).
2. No frame timing or memory data for the new Home and map layers.
3. The checkpoint landmark set is small (beacon, star pedestal); a wider
   set would need new art.
4. Ohmi does not react during play (level start, connections).

## 3. For the owner

- Review the renders in `build/evidence/phase18_final_refinement/`.
- When memory allows (or on the OPPO A72), run the scenes listed in the
  report §6 to get the eight recordings and frame timing.
- Production readiness is **not** claimed: hardware checks and owner
  acceptance are still outstanding.
