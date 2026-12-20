# Phase 18D — Ohmi pose artwork package

Prepared for the owner (Phase 18D §7.3). **No new Ohmi body art was
generated in Phase 18D.** The image tool available to this project
(Figma AI image generation) cannot take the approved Ohmi art as a
reference image. Text-only generation was tried in Phase 18C and drifted
off-model (`REJECTED_text_only_attempts.jpg`: different head shapes, a
side view, longer bodies, wrong panels), so it is not used.

Until real poses exist, every requested state is played on the **four
approved poses** with drawn faces and body motion
(`lib/shared/signature/sig_ohmi_actor.dart`, `sig_mascot_eyes.dart`). These
are expressions and motion, not new illustrations.

## Files

| File | What |
|---|---|
| `approved_poses/idle.webp`, `point.webp`, `cheer.webp`, `worried.webp` | The approved production poses, unchanged copies of `assets/art/mascot/` (640×640, alpha, blank visor; the face is drawn at runtime) |
| `contact_sheet_approved.jpg` | The four poses side by side |
| `expressions_on_approved_poses.png` | Every runtime act (13) rendered on the approved poses: idle, operate, watch, cheer, celebrate, present, think, sad, worried, discover, proud, sleepy, encourage |
| `REJECTED_text_only_attempts.jpg` | What *not* to accept: off-model text-only results |

## Identity to preserve (measured on `idle.webp`, 640 px canvas)

- Total height 614 px (y 13–627). Antenna and tip about 11 % of the
  height; **head (with ear pods) about 34 %**, 316 px wide at its widest;
  short neck; torso and arms about 34 %; hover base about 16 %.
- Head : total height ≈ 1 : 2.9. Head width ≈ 1.6 × torso width at the
  chest.
- **White ceramic shell**, **blue panels** (deep royal blue, glossy),
  **gold/orange trim lines** on the arms and torso, **gold rings** on the
  ear pods and wrists.
- **Dark navy visor** filling most of the face, glossy, with **no eyes
  painted in** (the runtime draws cyan eyes, brows and mouth on it; visor
  rectangles per pose are in `mascotVisor`).
- Thin **antenna** with a **glowing cyan ball** tip, slightly left of the
  head's centre.
- Cyan **chest light** (round, gold-rimmed).
- **Hover base**: no legs; a rounded lower body over a gold-rimmed blue
  disc with a cyan glow underneath.
- Rendering: polished stylised 3D, soft studio light from the upper left,
  gentle rim light, no outline.

## Requested poses

Each needs its own illustration. "Runtime today" is what plays until then.
"Visor" is the face region the runtime draws on, as fractions of the
canvas; give it for each new pose.

| # | Pose | Description and angle | Runtime today | Consumed by |
|---|---|---|---|---|
| 1 | Thinking | Three-quarter view facing right, one hand under the visor's chin, the other arm across the torso; head tilted 8° left | idle pose + thinking face, slow tilt (`OhmiAct.think`) | Power Spin after the daily spin is used; Out of Moves (future) |
| 2 | Excited | Front view, both arms up and spread, body leaning back slightly, base glowing brighter | cheer pose + star eyes, hop (`OhmiAct.celebrate`) | Power Spin big prizes, Energy Crate surge, World Complete |
| 3 | Shocked | Front view, both hands raised at shoulder height, palms out, body pulled back 5° | idle/point + surprised face (`OhmiAct.discover`) | Discovery Lab ignition; Home wake-up |
| 4 | Sad | Front view, shoulders dropped, arms hanging, head bowed 10° | worried pose + sad face, sink (`OhmiAct.sad`) | Out of Moves after a heart is spent; level lost |
| 5 | Encouraging | Three-quarter view facing left, one fist raised (thumbs-up shape allowed), the other hand on the hip | idle + wink, small nod (`OhmiAct.encourage`) | Out of Moves before a heart is spent; Retry |
| 6 | Sleeping | Front view, head bowed onto the chest, arms folded, base glow dimmed, slightly lower hover | idle + sleepy face and "z"s, sway (`OhmiAct.sleepy`) | Home after 45 s without a tap |
| 7 | Dancing | Front view, one arm up, one arm out to the side, body leaning 10° right; must loop with its mirror | cheer + hop | Victory (future alternate), Store celebration |
| 8 | Holding coins | Front view, both hands cupped in front of the chest holding a small pile of the game's gold bolt coins | cheer + present (`OhmiAct.present`) | Journey Claim All, store coin packs, victory coin flight |
| 9 | Repairing a circuit | Three-quarter view facing right, leaning forward, one hand holding a small screwdriver or spanner toward a floating circuit tile | point + focused face, shake (`OhmiAct.operate`) | Booster use (Hammer), Discovery Lab switch, delivery machine |
| 10 | Flying forward | Side-three-quarter view facing right, body tilted 25° forward, arms swept back, base glow stretched into a short trail | idle + motion | Screen transitions, World Complete next-island reveal |
| 11 | Proud | Front view, chest out, hands on hips, head raised 5° | cheer + proud face, twinkles (`OhmiAct.proud`) | Sector Complete, Discovery Lab collection, achievements |
| 12 | Celebrating with a trophy | Front view, holding the game's gold lightning trophy (`assets/art/rewards/trophy.webp`) above the head with both hands | cheer + star eyes | World Complete, Campaign Complete, landmarks |

## Generation prompt (one per pose)

Use only a generator that takes **`approved_poses/idle.webp` (and the
closest approved pose) as reference images**. Template:

> The same character as the reference image, exactly: white ceramic robot
> with glossy royal-blue panels, thin gold trim lines, gold rings on the
> ear pods and wrists, a large dark navy glossy visor with **no face drawn
> on it**, a thin antenna with a glowing cyan ball, a round cyan chest
> light, no legs, a rounded lower body hovering over a gold-rimmed blue disc
> with a soft cyan glow. Keep the head-to-body ratio (head about one third
> of the height) and every colour. Pose: **{description from the table}**.
> Polished stylised 3D, soft studio lighting from the upper left, gentle
> rim light, no outline. Full body in frame, centred, 4 % margin.
> Transparent background, no shadow, no text.

Reject a result if the head shape, visor, panels, antenna, base or
proportions differ from the reference, or if a face is painted on the
visor.

## Source and export

- Source: **1024×1024 or larger**, PNG with true alpha (no baked
  background, no halo), one pose per image.
- Runtime: `assets/art/mascot/<pose>.webp`, **640×640**, WebP q 90 with
  alpha, the body fitted to the same 614 px height and baseline as
  `idle.webp` (y 13–627) so poses swap without a jump.
- Measure the visor and add it to `mascotVisor` in
  `lib/shared/signature/sig_mascot_eyes.dart`; add the pose to
  `MascotPose` and map the act in `SigOhmiActor.poseOf`. Precache it in
  `ArtAssets.precacheHome` only if Home uses it.
- Record each file in `docs/ASSET_INVENTORY.md` with its generator, the
  reference images used and the prompt.

## Integration manifest

| Act (`OhmiAct`) | Pose to add | Replace in `poseOf` |
|---|---|---|
| think | thinking | `MascotPose.idle` → `MascotPose.thinking` |
| celebrate | excited | `cheer` → `excited` |
| discover | shocked | `point` → `shocked` |
| sad | sad | `worried` → `sad` |
| encourage | encouraging | `idle` → `encouraging` |
| sleepy | sleeping | `idle` → `sleeping` |
| present | holding coins | `cheer` → `holdingCoins` |
| operate | repairing | `point` → `repairing` |
| proud | proud | `cheer` → `proud` |
| (new) dance, fly, trophy | dancing, flying, trophy | new acts, wired where the table above says |

Faces stay runtime-drawn, so each new pose needs only its visor
rectangle; no face art.
