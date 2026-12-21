\# SNAP CIRCUIT — PHASE 18F

\# GAME FEEL, PLAYER SATISFACTION, LIVING WORLD \& PREMIUM POLISH



You are continuing development of SNAP CIRCUIT by ElevateUrBox.



Project directory:

C:\\Users\\codex\\Desktop\\ElevateUrBox\\SnapCircuit



You are acting as a senior mobile puzzle game director, senior Flutter/Flame engineer, technical artist, motion designer, audio designer, game economy designer and QA engineer.



This is a substantial production implementation phase.



Do not stop after planning, auditing, writing documentation, generating mockups or describing what should be implemented.



Implement, integrate, test, visually inspect, refine, record and deliver the working game.



Read the entire brief before beginning.



============================================================

1\. CURRENT PROJECT STATE

============================================================



Phase 18E has been implemented.



The latest maintenance and normal release builds include the private campaign reset work associated with b03d404.



Inspect the actual repository HEAD, working tree and project documentation before making changes.



Read the relevant existing documentation, especially:



\- Phase 18C documentation

\- Phase 18D documentation

\- Phase 18D Part 2 documentation

\- docs/PHASE18E\_REPORT.md

\- Existing visual design guidelines

\- Existing game design documentation

\- Existing economy specifications

\- Existing campaign generation documentation

\- Existing save format and migration documentation

\- Existing performance documentation

\- Existing maintenance/reset documentation

\- Existing QA tools and recording scripts



Inspect the existing evidence under:



build/evidence/phase18e/showcase/



Including:



\- phase18e\_showcase.mp4

\- phase18e\_showcase\_listening\_copy.mp4

\- MANIFEST.md

\- contact\_sheets/

\- captioned/



Use the existing artwork, brand identity, visual language and established game systems as the foundation.



The current baseline includes approximately:



\- 10,000 campaign levels

\- 20 worlds

\- 5 sectors per world

\- Eight electrical energy identities

\- World-specific palettes

\- Light and Dark themes

\- Five boosters

\- Lives and coin economy

\- Journey Rewards

\- Power Spin

\- Energy Crates

\- Discovery Lab

\- Store

\- POWER CHARGE

\- Sector Complete

\- World Complete

\- Campaign Complete

\- Ohmi mascot

\- Save format v11

\- Approximately 1,688 passing tests



Verify these assumptions against the repository.



============================================================

2\. OWNER FEEDBACK — THE MAIN REASON FOR THIS PHASE

============================================================



The owner has played the latest build on a physical OPPO A72.



The game is good and functional, but something still feels missing.



There is insufficient emotional satisfaction during ordinary gameplay.



The game needs stronger physical feedback, personality, anticipation, progression and memorable moments.



The owner wants players to naturally think:



"Just one more level."



The current game already has substantial functionality.



Adding more generic menus, currencies, shops and disconnected features is not the objective.



The objective is to substantially improve the experience of:



\- Rotating a tile.

\- Making a correct connection.

\- Activating a device.

\- Completing several connections simultaneously.

\- Solving a difficult puzzle.

\- Winning consecutive levels.

\- Seeing the world become powered.

\- Discovering something new.

\- Returning to play another session.



Every ordinary level should feel satisfying.



The game should feel handcrafted, responsive, expressive and alive.



Avoid generic AI-generated visual styling, cheap mobile effects, excessive particles, flat placeholders, robotic transitions and unnecessary visual noise.



Maintain a premium modern mobile puzzle game aesthetic.



============================================================

3\. EXECUTION RULES — IMPORTANT

============================================================



Complete this phase autonomously using the development computer, Android emulator, host tests, integration tests, deterministic replays and desktop rendering where appropriate.



DO NOT require the physical OPPO.



DO NOT wait for the OPPO.



DO NOT connect to or operate the owner's physical phone.



DO NOT install anything on the owner's phone.



DO NOT modify the owner's personal app, inventory or save.



DO NOT spend hours waiting for physical-device availability, charging, thermal cooldown or USB connectivity.



Physical testing will be performed separately by the owner after delivery.



Use explicit emulator serial numbers for every ADB operation.



Never accidentally target an attached physical device.



Memory and resource pressure must be handled independently.



High memory usage alone is not a reason to stop the entire phase or ask the owner for instructions.



If memory usage reaches 90%, 95% or 99%:



\- Check actual available memory and system responsiveness.

\- Reduce simultaneous builds.

\- Serialize heavy tests.

\- Reduce Gradle worker count where appropriate.

\- Use smaller emulator configurations when necessary.

\- Run video processing sequentially.

\- Close only your own unnecessary development processes.

\- Release your own unused caches and temporary resources safely.

\- Restart your own emulator or development processes if necessary.

\- Split the workload into smaller batches.

\- Resume from saved checkpoints.

\- Continue independent implementation while other operations recover.



Do not deliberately cause out-of-memory crashes.



Do not terminate unrelated user applications.



Do not disable operating system protections.



Do not change global Windows configuration unnecessarily.



If a particular tool fails, investigate and use an appropriate alternative.



If your context becomes compacted, continue from the project files and checkpoint documentation.



Maintain an updated:



docs/PHASE18F\_PROGRESS.md



Record:



\- Completed work

\- Active work

\- Remaining work

\- Relevant files

\- Test status

\- Evidence locations

\- Decisions and assumptions

\- Outstanding limitations



Do not restart completed work after context compaction.



Do not repeatedly ask the owner whether to continue.



Continue until all feasible work in this brief has been completed and verified.



Do not stop because a single optional external dependency is unavailable.



Never fabricate evidence, measurements, screenshots, test results or completed functionality.



============================================================

4\. NON-NEGOTIABLE PRESERVATION RULES

============================================================



Preserve:



\- Existing application ID

\- Existing application label

\- Existing application icon

\- Existing signing compatibility

\- Existing Flutter and Flame architecture where appropriate

\- Existing campaign IDs

\- Existing campaign progression

\- Existing level solutions

\- Existing player saves

\- Existing purchases

\- Existing coins

\- Existing booster inventory

\- Existing lives and regeneration timers

\- Existing Journey claims

\- Existing event progress

\- Existing daily reward state

\- Existing Power Spin state

\- Existing POWER CHARGE state

\- Existing cosmetics and settings

\- Existing accessibility preferences

\- Existing reduced-motion support

\- Existing sound and haptic preferences

\- Existing Dark and Light modes

\- Existing private campaign-reset protections



The owner's campaign has already been reset privately.



The owner has continued playing after that reset.



Do not reset it again.



Do not introduce a public campaign-reset button.



Do not include maintenance tools in the normal release APK.



The release must continue supporting v11 saves.



If a new save schema is necessary, implement a tested forward migration from v11 and all supported prior formats.



Never silently initialize a new player because of a failed migration.



Do not remove anti-duplicate reward protections from the private reset.



Do not introduce unintended double rewards.



Do not change unrelated files or overwrite existing owner changes.



Inspect git status before beginning.



Do not push, merge or start Phase 19.



Create focused local commits for completed implementation groups.



Do not commit large generated videos, APKs or temporary build artifacts.



============================================================

5\. FIRST TASK — HONEST GAME FEEL AUDIT

============================================================



Before changing the game, inspect actual runtime footage and code.



Review representative scenes covering:



\- Home

\- Map

\- Early gameplay

\- Levels 1–20

\- Level 52

\- Level 72

\- Multi-device connections

\- All eight energy identities

\- Hard and Super Hard levels

\- Normal Victory

\- Hard Victory

\- Super Hard Victory

\- Out of Moves

\- Booster usage

\- Journey Rewards

\- Power Spin

\- Energy Crates

\- POWER CHARGE

\- Sector Complete

\- World Complete

\- Campaign Complete



Identify the most repetitive, visually weak, mechanically unclear and emotionally unsatisfying parts.



Inspect:



\- Input latency

\- Tile rotation timing

\- Connection feedback

\- Electrical flow

\- Device visibility

\- Device animation

\- Board readability

\- Dead time

\- Victory transitions

\- Sound repetition

\- Reward timing

\- Visual hierarchy

\- Repetitive screen composition

\- Missing anticipation

\- Missing short-term goals

\- Missing personality

\- First-session progression



Write:



docs/PHASE18F\_GAME\_FEEL\_AUDIT.md



Keep this audit concise and actionable.



Immediately proceed into implementation after the audit.



============================================================

6\. P0 BUG — VICTORY COIN COUNTER

============================================================



A concrete visual inconsistency was identified in the Phase 18E showcase.



Inspect level 52 around:



08:10 — 1540 coins

08:11.57 — 1580 coins

08:12.40 — 1540 coins

08:15 — 1580 coins



Investigate whether the underlying economy commits the reward before the presentation animation and whether the displayed balance temporarily rolls back.



Determine the exact root cause.



Implement a consistent presentation model.



Desired behavior:



1\. The player finishes a level with 1540 coins.

2\. The reward is committed safely exactly once.

3\. The visible balance remains at 1540 until the reward presentation begins.

4\. Flying coins travel toward the balance.

5\. The counter increases naturally toward 1580.

6\. The final displayed balance is 1580.

7\. It never visually decreases during the reward sequence.



Handle:



\- Normal victory

\- Hard victory

\- Super Hard victory

\- Zero-reward replay

\- Partial star improvement

\- Fast NEXT taps

\- Skipped animation

\- Background and resume

\- App termination

\- Interrupted animation

\- Reduced motion

\- Screen disposal

\- Multiple pending reward presentations



Underlying economic correctness must remain independent from animation timing.



Add automated regression tests and before/after runtime evidence.



Audit other reward screens for equivalent balance rollback problems.



============================================================

7\. ELECTRICITY 2.0 — SIGNATURE GAMEPLAY FEEL

============================================================



This is one of the most important tasks of the phase.



Make electricity feel alive, directional and physically satisfying.



Preserve the approved saturated energy identities:



\- Electric Blue

\- Solar Orange

\- Plasma Green

\- Quantum Purple

\- Reactor Red

\- Cryo Cyan

\- Golden Energy

\- Fusion Pink



Retain their accessibility shapes and visual distinctions.



7.1 TILE ROTATION



Improve rotation so it feels mechanically precise.



Suggested timing direction:



\- Immediate pressed feedback

\- Very small depth compression

\- Responsive 90-degree rotation

\- Controlled magnetic snap

\- Tiny settling motion

\- Stable final alignment



Target approximately 120–180 ms, adjusted after runtime review.



Avoid exaggerated elastic wobbling.



Do not make rapid play feel slow.



Support quick consecutive inputs without missed moves, duplicate charges or corrupted board state.



Every accepted move must be processed exactly once.



7.2 DIRECTIONAL ELECTRICAL FLOW



When a connection is established:



\- Identify newly powered portions of the network.

\- Propagate energy from the source through the actual connected paths.

\- Respect straight paths, corners, junctions, crossings and loops.

\- Illuminate branches according to the real network.

\- Animate newly powered segments with a travelling energy front.

\- Carry the light naturally around corners.

\- Add restrained electrical detail at important junctions.

\- Allow the device activation to follow the arriving energy.



Avoid uniformly flashing the entire board.



Do not introduce incorrect electrical paths.



Disconnected tiles must remain visually clear.



Prevent repeated pulse duplication on cycles.



Ensure rapid rotations invalidate outdated visual events correctly.



Keep the authoritative puzzle state responsive.



Animations must never block ordinary player input.



7.3 CONNECTION SATISFACTION



Introduce distinct feedback tiers.



Tier 1 — Small connection



\- Precise snap

\- Small directional pulse

\- Subtle highlight

\- Short connection sound



Tier 2 — Longer connection



\- Visible travelling energy

\- Slightly richer sound

\- Controlled junction glow

\- Device-specific reaction when applicable



Tier 3 — Multiple devices activated



\- Coordinated electrical wave

\- Ascending musical notes

\- Individual device reactions

\- Brief localized energy burst

\- Stronger optional haptic



Tier 4 — Final circuit completion



\- A coherent board-wide surge following the actual completed circuit

\- A short readable solved-board moment

\- Transition into victory



Tune these tiers through actual runtime observation.



Do not add distracting text to every small action.



7.4 DISCONNECTION



When a powered path is broken:



\- Fade power away from the disconnected portion.

\- Use a small electrical discharge.

\- Give affected devices an appropriate power-down reaction.

\- Preserve the existing responsive input model.

\- Keep the feedback informative and brief.



Do not punish normal puzzle experimentation with excessive negative sounds or screen shaking.



7.5 IDENTITY-SPECIFIC CHARACTER



Make each energy identity recognizable through motion as well as color.



Electric Blue:

Crisp electrical arcs.



Solar Orange:

Warm flowing sparks.



Plasma Green:

Smooth energized flow.



Quantum Purple:

Controlled double pulses.



Reactor Red:

Rhythmic power waves.



Cryo Cyan:

Travelling shimmer.



Golden Energy:

Small luminous motes.



Fusion Pink:

Alternating energetic sweeps.



All effects must remain readable on small devices, both themes and dense boards.



============================================================

8\. LIVING DEVICES — MAKE DESTINATIONS MATTER

============================================================



The existing destination devices are visually too small in several gameplay compositions.



Audit every board size and device placement.



Prototype an increase of approximately 25–35% in visible device size where space allows.



Prioritize readability and recognizable silhouettes.



Do not reduce the board excessively.



Do not allow device overlap, clipping or interference with tile taps.



Use responsive sizing based on available space, board density and edge placement.



Support devices on all four sides.



Implement individual power-up and power-down personalities for every existing device type.



Examples:



ROBOT



\- Eyes illuminate.

\- Head lifts slightly.

\- Small joyful movement.

\- Settles into a powered idle state.



LAMP



\- Filament or core warms up.

\- Light blooms naturally.

\- Small localized illumination.

\- Gentle stable powered glow.



FAN



\- Blades start slowly.

\- Accelerate into rotation.

\- Decelerate when disconnected.



BATTERY



\- Charge indicators fill progressively.

\- Final charge confirmation.

\- Stable charged appearance.



MOTOR



\- Small mechanical startup movement.

\- Controlled rotating motion.

\- Distinct shutdown behavior.



OTHER DEVICES



Inspect their existing art and mechanical purpose.



Give each a suitable activation behavior.



Prefer layered animation, articulated parts, animated highlights and purpose-built sprites.



Avoid stretching and squashing entire raster images as the primary animation technique.



Avoid generic bouncing for every device.



Every device should communicate its function through motion.



Powered idle animations must be inexpensive and subtle.



Respect reduced motion.



============================================================

9\. SIGNATURE MOMENTS — SPECIAL PLAYER FEEDBACK

============================================================



Implement a restrained system for recognizing meaningful gameplay achievements.



Possible moments:



CLEAN CIRCUIT

Complete a level without using boosters.



CLUTCH!

Complete a level with the final available move.



POWER SURGE!

Activate at least three previously unpowered destination devices in one accepted move.



PERFECT CIRCUIT!

Solve a level using its verified minimum legal number of moves.



BRILLIANT!

Complete a qualifying difficult puzzle with exceptional efficiency.



ON FIRE!

Reach three consecutive qualifying wins.



OVERCHARGED!

Reach five consecutive qualifying wins.



Do not display every eligible message simultaneously.



Create a clear priority system.



Show one primary achievement at the appropriate moment.



Secondary achievements can appear as small supporting details where appropriate.



Keep text short and animation elegant.



Do not obstruct the board during active decision-making.



Avoid repetitive praise for trivial actions.



Do not claim PERFECT CIRCUIT unless optimality is actually verified.



If an exact minimum is unavailable, use an accurate alternative such as an efficiency achievement.



Do not silently redefine optimality.



Integrate localization architecture.



============================================================

10\. VICTORY 2.0

============================================================



Preserve the existing approved victory identity, ribbons, stars, colors and reward language.



Improve composition, pacing, personality and reward presentation.



The victory experience should reflect how the player solved the level.



10.1 CELEBRATION SEQUENCE



Implement a coherent sequence:



1\. Final rotation lands.

2\. Electricity completes its real path.

3\. Final devices react.

4\. The solved puzzle receives a brief readable moment.

5\. Victory composition enters naturally.

6\. Earned stars land with individual impacts.

7\. A suitable achievement appears when earned.

8\. Rewards travel to their actual destinations.

9\. Relevant world or streak progress updates.

10\. NEXT LEVEL becomes immediately usable at the appropriate point.



Avoid unnecessarily long forced animations.



Allow the player to accelerate or skip presentation safely.



Keep monetary rewards correct when skipping.



10.2 VICTORY VARIANTS



Normal Victory:

Clean, quick and satisfying.



Hard Victory:

Stronger electrical framing and a richer musical response.



Super Hard Victory:

Distinctive high-energy celebration using controlled lightning and premium effects.



Perfect Victory:

A memorable gold-and-electric accent with a signature sound.



Clutch Victory:

Brief relief followed by a strong reward moment.



Overcharge Victory:

A temporary energized board composition and expressive Ohmi response.



Milestone Victory:

Connect the win visually to the world being powered.



Avoid stacking all effects at once.



10.3 OHMI IN VICTORY



Improve his visibility, staging and relationship with the reward.



He should react to the result.



Avoid showing only an awkwardly cropped head when a better composition is possible.



Keep him out of the interaction path.



10.4 REPLAY EXPERIENCE



The private campaign reset preserves historical paid rewards.



When a replay earns zero coins:



\- Do not simulate a fake coin reward.

\- Do not show meaningless +0 coin celebrations.

\- Emphasize completion, efficiency, achieved stars and progression.

\- If appropriate, show a discreet personal-best improvement.

\- Avoid making a successful replay feel like an error.



Do not weaken duplicate-reward protections.



============================================================

11\. WIN STREAK — OVERCHARGE

============================================================



Implement an original electrical win streak system called:



OVERCHARGE



This system should provide a short-term goal between larger campaign milestones.



Use a compact five-stage electrical energy indicator.



Integrate it naturally into existing Home and Victory UI.



Include a minimal gameplay indicator only if it does not compromise the existing HUD.



Avoid adding another large permanent panel.



11.1 PROGRESSION



Suggested stages:



1 win — Charging

2 wins — Building Power

3 wins — Energized

4 wins — High Voltage

5 wins — Overcharged



Each stage should have a recognizable visual development.



At five wins:



\- Activate a polished electrical celebration.

\- Give Ohmi a distinctive reaction.

\- Briefly energize the frame or board.

\- Play a signature audio response.

\- Clearly communicate the earned benefit.



11.2 REWARD DIRECTION



Prototype:



3 consecutive wins:

1 Free Turn.



5 consecutive wins:

1 Hint and the Overcharge celebration.



These are proposed values requiring an economy evaluation.



Before enabling economic rewards in the normal release:



\- Model booster supply over realistic sessions.

\- Compare with existing booster prices.

\- Compare with existing Journey and daily rewards.

\- Test inexperienced, average and expert players.

\- Check whether unlimited farming is possible.

\- Establish reasonable daily economic reward caps.

\- Prevent replay farming.

\- Preserve historical reward protections.



If the proposed rewards materially damage the existing economy, keep the visual streak system active and place economic grants behind a disabled configurable flag pending owner approval.



Do not silently change unrelated economy values.



11.3 STREAK RULES



Define explicit and tested behavior for:



\- First-time campaign wins

\- Historical replays

\- Private-reset replays

\- Failed attempts

\- Using boosters

\- Buying five extra moves

\- Undo

\- Closing the application

\- Backgrounding and resuming

\- Restarting an unfinished level

\- Interrupted rewards

\- Daily boundaries

\- Reaching five wins

\- Winning beyond five



A completed loss should reset the current streak.



A legitimate continuation before final loss should follow consistent rules.



Do not penalize players for an ordinary background/resume.



Do not offer paid streak protection in this phase.



Do not introduce forced advertising.



Do not introduce manipulative countdowns.



Prevent rewards from being issued twice.



============================================================

12\. LIVING WORLD — POWER THE WORLD THROUGH GAMEPLAY

============================================================



This is a major creative objective of Phase 18F.



The player is restoring electrical power to an evolving world.



Make campaign progression visible and emotionally meaningful.



Reuse the existing 20 worlds, islands, sectors, devices and progression systems.



Do not create an unrelated city-building game.



Do not introduce construction timers.



Do not introduce a new currency.



12.1 WORLD EVOLUTION



Each world should visually evolve as the player progresses.



Use a combination of:



\- Powered windows

\- Activated structures

\- Illuminated roads

\- Electrical paths

\- Working machinery

\- Animated signs

\- Energy flowing through buildings

\- Newly activated devices

\- Small environmental details

\- Sector-specific illumination



Use existing world art as the visual foundation.



Implement registered overlays, carefully positioned lighting masks, authored animation layers and meaningful world states.



Do not simply increase global brightness.



Do not place random particles over the entire island and call it world progression.



The changes must correspond to visible objects and locations.



12.2 FIRST SECTOR EXAMPLE



Adapt these milestones to the actual existing world artwork.



Level 1:

The first electrical component receives power.



Level 3:

Another small structure becomes active.



Level 5:

A visible power station or transformer activates.



Level 10:

A small section of the district lights up.



Level 15:

Additional machinery comes online.



Level 20:

A recognizable part of the world is restored.



Level 30:

A major building becomes active.



Level 50:

Half of the sector is visibly powered.



Level 75:

The district is approaching full energy.



Level 100:

The complete sector is restored.



Use meaningful early milestones.



Do not make the player wait 100 levels before seeing an important visual change.



12.3 VICTORY CONNECTION



For meaningful milestones, show a small integrated world progression preview.



Example:



Energy leaves the completed circuit.

A small representation of the world becomes energized.

A building lights up.

The next objective is briefly communicated.



Possible copy:



DISTRICT ONLINE!

POWER RESTORED!

NEW DEVICE ACTIVATED!

3 LEVELS TO THE NEXT UPGRADE



Use accurate copy based on real progression.



Avoid interrupting every single level.



Do not force the player through the Home screen after ordinary victories.



12.4 HOME



Make the current world feel alive.



Improve the relationship between the player's current level and visible environmental progress.



The world should communicate:



\- What has already been restored.

\- What is currently being powered.

\- What the next visible milestone is.

\- How close the player is to reaching it.



Keep the existing Home architecture recognizable.



Reduce visual clutter where necessary.



12.5 ALL WORLDS



Create a reusable world progression architecture.



Implement meaningful authored progression across all 20 worlds using their existing assets and themes wherever possible.



Prioritize a highly polished first world.



Avoid copying identical overlay coordinates across incompatible island artwork.



If a world genuinely requires unavailable new artwork, implement the best truthful compatible version and document the exact outstanding art requirement.



Do not claim that upscaled images are newly generated high-resolution illustrations.



Do not claim generic lighting overlays are fully authored environments.



World progression should recover correctly after reopening the game.



Where possible derive visual progression from existing campaign data instead of storing unnecessary duplicate state.



============================================================

13\. OHMI 2.0 — PERSONALITY AND EMOTIONAL CONNECTION

============================================================



Ohmi should feel like an expressive companion.



Preserve his existing approved character design.



Implement a coherent emotional state system.



Desired behaviors:



IDLE



\- Natural breathing or hovering motion.

\- Occasional blink.

\- Small head movement.

\- Subtle antenna behavior.



THINKING



\- Looks toward the board.

\- Reacts after a reasonable period of inactivity.

\- Does not automatically reveal the answer.



GOOD CONNECTION



\- Eyes brighten.

\- Antenna reacts.

\- Small positive gesture.



MULTIPLE DEVICES



\- Excited reaction.

\- Short delighted movement.



LOW MOVES



\- Concerned expression.

\- Looks toward the remaining moves.

\- Controlled urgency.



LAST MOVE WIN



\- Visible surprise.

\- Immediate joyful relief.



LOSS



\- Brief disappointment.

\- Encouraging recovery.

\- Friendly retry reaction.



WIN STREAK



\- Increasing energy.

\- Distinct Overcharge reaction.



WORLD PROGRESSION



\- Looks toward the powered object.

\- Celebrates the restored section.



Do not make Ohmi constantly interrupt gameplay.



Do not cover important board elements.



Avoid excessive text bubbles.



Use context-sensitive reactions with sensible cooldowns.



If a reference-conditioned image generation tool is genuinely available, use the approved character as the visual reference.



Generate additional production-quality transparent poses where possible.



Do not use inconsistent text-only generations.



Do not change his face, proportions, colors, materials or identity.



If reference-conditioned generation is unavailable:



\- Use existing approved artwork.

\- Use properly separated animation layers where feasible.

\- Add expressive eye and antenna animation.

\- Improve staging and contextual reactions.

\- Document any genuinely missing poses.



Do not misrepresent recolored or distorted art as newly generated poses.



============================================================

14\. SOUND DESIGN 2.0

============================================================



Audit existing audio in the actual game.



The current sound direction needs more depth, warmth, physical weight and musical personality.



Preserve clarity and avoid harsh repetitive tones.



Develop a coherent original sound palette.



14.1 INTERACTION AUDIO



Improve:



\- Tile press

\- Mechanical rotation

\- Magnetic snap

\- Electrical connection

\- Long electrical connection

\- Junction activation

\- Device activation

\- Multiple device activation

\- Electrical discharge

\- Low moves

\- Final move

\- Booster activation

\- Star impact

\- Coin collection

\- Victory

\- Perfect Circuit

\- Clutch Victory

\- Win streak progression

\- Overcharge

\- Building activation

\- Sector restoration

\- World restoration

\- Campaign completion



Use multiple subtle variations for frequently repeated sounds.



Avoid obvious repetitive identical samples.



Avoid random pitch changes that make the game sound inconsistent.



Keep the current eight energy identities distinguishable.



Use controlled layering and musical intervals.



14.2 MUSIC



Implement or improve original background music.



Desired direction:



\- Modern electronic puzzle atmosphere.

\- Warm synthesizer textures.

\- Gentle rhythmic movement.

\- Light melodic identity.

\- Calm and focused during puzzle solving.

\- More energetic during significant achievements.

\- Recognizable but unobtrusive.



Create compatible original music layers where feasible.



HOME:

Atmospheric, welcoming and optimistic.



GAMEPLAY:

Calm, focused, minimal and loopable.



DIFFICULT PUZZLES:

Subtle additional tension.



LOW MOVES:

A restrained rhythmic layer that respects accessibility and sound preferences.



VICTORY:

A short melodic resolution.



WORLD COMPLETE:

A richer emotional musical moment.



Do not restart the entire music track after every short level.



Avoid abrupt cuts and obvious loop seams.



Implement smooth volume transitions and appropriate ducking.



14.3 AUDIO ENGINEERING



\- Respect existing music and SFX settings.

\- Avoid audible clipping.

\- Avoid excessive simultaneous sounds.

\- Avoid audio allocation on every input where feasible.

\- Preload frequently used sounds.

\- Handle background and resume correctly.

\- Prevent duplicated music instances.

\- Prevent overlapping uncontrolled victory sounds.

\- Keep the mix suitable for small mobile speakers.



Use original generated audio or existing assets with compatible licensing.



Do not use copyrighted commercial music.



Do not purchase external assets or subscriptions.



Provide original game audio recordings and separately labelled normalized listening copies.



Never use a boosted showcase file as evidence that the actual in-game mix is correct.



============================================================

15\. FIRST 20 LEVELS — FIRST SESSION EXPERIENCE

============================================================



Audit the first 20 levels as a completely new player.



The current first 20 levels primarily use Electric Blue and Solar Orange.



Determine whether this creates excessive repetition.



Improve the player's perception of variety without destabilizing the campaign.



Key objectives:



Level 1:

A highly satisfying first connection within seconds.



Levels 2–3:

Show a meaningful device reaction and first visible world improvement.



Levels 4–5:

Introduce an interesting connection and early short-term goal.



Levels 6–10:

Show a memorable electrical sequence or multiple-device reaction where supported by the existing puzzle.



Levels 11–15:

Introduce greater visual variety, milestone anticipation and familiar booster discovery.



Levels 16–20:

Build anticipation toward the next energy identity and world development.



Level 21:

Make Plasma Green feel like a genuine exciting discovery.



Consider a tasteful preview of the next energy identity before its actual unlock.



Preserve the current campaign's authoritative level designs and solutions.



Do not silently regenerate campaign layouts.



If existing levels prevent a desired early experience, create isolated QA prototypes and document the exact proposed changes for later review.



Avoid forced tutorials after the player has understood the mechanic.



Avoid excessive onboarding popups.



Avoid overwhelming new users with every feature immediately.



Improve pacing through visual feedback, presentation, meaningful progression and first-time reactions.



============================================================

16\. GAMEPLAY HUD AND VISUAL HIERARCHY

============================================================



Audit the gameplay screen in both themes and across all board sizes.



Maintain:



\- Large square tiles

\- Approximately 10% corner radius

\- Strong saturated colors

\- Clear electrical paths

\- Strong contrast

\- Legible remaining moves

\- Clear device objectives

\- Accessible booster controls

\- A board occupying approximately 90% of available width where suitable



Improve:



\- Excessive empty space above and below the board

\- Device visibility

\- Separation of inactive and active circuits

\- Dense board readability

\- Important HUD hierarchy

\- Visual balance

\- Low-move feedback

\- Booster inventory readability

\- Touch target consistency

\- Alignment of destination devices

\- Safe-area handling



Do not fill empty space with unnecessary buttons.



Use composition and responsive sizing.



Avoid making the design look like a generic mobile application dashboard.



Do not introduce oversized pill-shaped widgets, pastel colors or excessive gradients.



Preserve the existing premium blue, navy, gold and electric visual language.



============================================================

17\. FAILURE, RETRY AND CONTINUATION

============================================================



Improve the emotional experience of losing.



Review Out of Moves in both themes.



Ensure:



\- The player immediately understands what happened.

\- The remaining lives are clear.

\- The cost of retry is clear.

\- The price of additional moves is correct.

\- Unavailable boosters are understandable.

\- Ohmi's reaction is expressive.

\- Retry is responsive.

\- Heart consumption is clearly animated.

\- The next attempt starts smoothly.



Implement polished feedback when consuming a life.



Suggested sequence:



\- Selected heart contracts slightly.

\- A controlled small crack or energy release appears.

\- The remaining hearts settle.

\- The retry transition begins.



Do not introduce unnecessary waiting.



Do not grant duplicate lives or charge twice.



Recheck all existing +5 moves prices against the authoritative economy.



Never hardcode prices from old screenshots.



Do not introduce mandatory advertisements.



============================================================

18\. EXISTING REWARD SYSTEMS

============================================================



Review and polish the consistency of:



\- Journey Rewards

\- Power Spin

\- Energy Crates

\- Discovery Lab

\- Store purchase feedback

\- Insufficient coins

\- POWER CHARGE

\- Sector Complete

\- World Complete

\- Campaign Complete



Preserve existing reward calculations and eligibility.



Ensure reward screens use consistent presentation conventions for:



\- Item art

\- Quantity

\- Coin counter

\- Booster inventory

\- Collect action

\- Reward flight

\- Safe areas

\- Theme transitions

\- Ohmi reactions

\- Skippable presentation



Inspect the existing POWER CHARGE design.



Keep its current three-stage offer and verified reward safeguards.



Do not connect a real advertising network in this phase.



Do not request real ad credentials.



Keep simulated advertisements restricted to QA builds.



Keep production advertising hidden until an actual provider and consent implementation are configured.



Do not introduce additional ad placements.



============================================================

19\. PERFORMANCE ENGINEERING

============================================================



The previous OPPO measurements included:



\- Home approximately 60 FPS

\- Gameplay approximately 47 FPS

\- Resting Super Hard Victory approximately 48 FPS



These are historical results for prior builds.



Do not present them as measurements for Phase 18F.



The new effects must be engineered responsibly.



Target smooth 60 FPS gameplay on supported hardware.



Preserve existing optimizations including:



\- Static board rendering

\- Partial tile caching

\- SigStill

\- Cached gameplay backdrop

\- Controlled HUD repaints

\- Existing audio preloading

\- Existing performance safeguards



Investigate additional improvements:



\- Avoid rebuilding the full board every frame.

\- Animate only changed regions.

\- Cache reusable visual layers.

\- Avoid unnecessary saveLayer operations.

\- Limit expensive blur and shader work.

\- Avoid unbounded particle systems.

\- Reuse particle objects where appropriate.

\- Avoid unnecessary texture duplication.

\- Dispose temporary images correctly.

\- Prevent listeners and controllers from leaking.

\- Avoid allocating large collections in frame callbacks.

\- Stop invisible animations.

\- Pause inactive world and background effects.

\- Keep static visual elements static.

\- Precompute electrical geometry where appropriate.



Implement automatic visual quality adaptation where supported and justified.



Lower-cost visual modes should reduce expensive decorative effects before reducing essential electrical feedback.



Do not silently remove approved visual quality to improve synthetic benchmarks.



Do not introduce a blanket 30 FPS cap.



Do not require physical-device benchmarks to complete this phase.



Use emulator profiling, host measurements, deterministic replays and performance smoke tests.



Clearly separate emulator measurements from physical-device measurements.



============================================================

20\. ACCESSIBILITY AND RESPONSIVE DESIGN

============================================================



Test both Light and Dark themes.



Test at least:



\- 320 × 568 logical pixels

\- 360 × 740

\- 390 × 844

\- 412 × 915

\- Additional representative Android dimensions



Test:



\- Text scaling 1.0

\- Text scaling 1.3

\- Gesture navigation

\- Different safe-area insets

\- Large and dense boards

\- Small early boards

\- Reduced motion

\- Music disabled

\- Sound disabled

\- Haptics disabled

\- Color-blind accessibility



Preserve established color accessibility constraints.



Do not depend exclusively on color to communicate power state.



Avoid rapid full-screen flashing.



Avoid aggressive camera shake.



Ensure the game stays enjoyable with reduced motion enabled.



============================================================

21\. AUTOMATED TESTING AND REGRESSION

============================================================



Run all existing tests.



Add meaningful tests covering:



\- Rapid tile rotation

\- Consecutive physical inputs

\- Electrical path propagation

\- Branches and loops

\- Electrical disconnection

\- Multiple devices activated by one move

\- Device state transitions

\- Victory sequence correctness

\- Coin balance presentation

\- Interrupted reward animations

\- Zero-coin historical replay

\- Existing reset-save compatibility

\- Fresh player saves

\- Win streak progression

\- Win streak interruption

\- Win streak daily economic caps

\- Duplicate reward prevention

\- Streak persistence

\- World progression

\- World progression persistence

\- First-time celebrations

\- Existing historical Journey claims

\- Booster consumption

\- Lives and retry

\- +5 moves purchases

\- Save migration

\- Background and resume

\- Reduced motion

\- Both themes

\- Responsive layouts

\- Audio and haptic preference handling

\- Controller disposal

\- Existing campaign reproducibility

\- Release build exclusions



Run:



\- dart format checks

\- flutter analyze

\- flutter test

\- Existing campaign generation and reproducibility checks

\- Relevant integration tests

\- Release APK build

\- QA APK build



Do not weaken existing tests merely to make the suite pass.



Investigate failures and fix actual problems.



============================================================

22\. FRESH PLAYER AND PRIVATE RESET COMPARISON

============================================================



This is required.



Use isolated emulator environments or QA application IDs.



Create two representative player profiles.



PROFILE A — COMPLETELY NEW PLAYER



\- No previous campaign progression.

\- Normal default inventory.

\- No previously paid stars.

\- No Journey claims.

\- Normal first-time unlocks.

\- Normal reward experience.



PROFILE B — PRIVATE RESET PLAYER



\- Representative previously progressed save.

\- Campaign reset using the supported private maintenance path.

\- Preserved coins and inventory.

\- Historical paid-star protections.

\- Historical Journey claims.

\- Replaying the early campaign.



Compare both experiences.



Determine whether the private reset creates noticeably less satisfying visual feedback.



Improve replay presentation without issuing duplicate rewards.



Never use the owner's real personal save.



Never copy or modify the physical phone's data.



Document differences and any limitations.



============================================================

23\. REQUIRED RUNTIME RECORDINGS

============================================================



Create the following structure:



build/evidence/phase18f/



Include:



before/

after/

gameplay/

victory/

devices/

electricity/

overcharge/

living\_world/

ohmi/

audio/

fresh\_player/

reset\_player/

performance/

screenshots/

contact\_sheets/

showcase/

final/



23.1 UNINTERRUPTED GAMEPLAY



Record at least one genuine continuous fresh-player session of approximately 10–15 minutes.



Start at Level 1.



Play actual levels through normal legal input.



Include:



\- First launch or entry

\- Early tutorial experience

\- Normal progression

\- Device activation

\- Consecutive victories

\- World progression

\- Streak progression

\- Booster discovery

\- Natural transitions

\- Any naturally occurring mistakes

\- Reward collection



Do not change saves in the middle.



Do not inject fake victories.



Do not skip levels through debug navigation.



Do not fabricate gameplay.



Automation may use legitimate tile inputs.



Do not use an artificially accelerated playback speed.



Keep the recording at real-time speed.



If a genuine first-player session does not naturally reach a particular feature, provide that feature in a separately labelled QA recording.



23.2 FOCUSED SHOWCASE



Create a concise polished showcase of approximately 3–5 minutes covering the most important new improvements.



Include:



\- Before and after tile rotation

\- Before and after electrical connections

\- Device activation

\- Several energy identities

\- Multiple device activation

\- Power Surge

\- Perfect Circuit where legitimately achieved

\- Clutch victory

\- Normal victory

\- Hard victory

\- Super Hard victory

\- Win streak

\- Overcharge

\- Living World progression

\- Ohmi reactions

\- Light Mode

\- Dark Mode

\- Reward collection

\- Smooth retry



Use authentic runtime footage.



Clearly label emulator runtime and QA-only features.



23.3 SIDE-BY-SIDE COMPARISON



Create short before-and-after comparisons for:



\- Gameplay

\- Electricity

\- Device activation

\- Victory

\- Home

\- Living World

\- Sound presentation



Use identical levels and equivalent inputs wherever possible.



23.4 RECORDING QUALITY



The previous showcase was approximately 10 FPS.



Improve capture quality substantially.



Target:



\- Native portrait aspect ratio

\- 1080p where feasible

\- Genuine 60 FPS capture where possible

\- Otherwise genuine 30 FPS

\- Clean original audio

\- No stretched layouts

\- No visible debug banner

\- No unrelated desktop content

\- No misleading frame interpolation

\- No fake duplicate frames presented as improved performance



If the emulator cannot render or capture real-time footage reliably:



\- Use a better configured emulator.

\- Reduce capture resolution.

\- Use software encoding where appropriate.

\- Use independent runtime frame capture where supported.

\- Record animation tests deterministically and label them accurately.

\- Keep deterministic captures separate from genuine real-time gameplay.



Prioritize accurate evidence over inflated video specifications.



Inspect the final exported video files.



Check for:



\- Corrupted frames

\- Frozen frames

\- Audio gaps

\- Desynchronized sound

\- Cropping

\- Missing icons

\- Missing assets

\- Incorrect captions

\- Broken animations

\- Unexpected visual jumps



Create a MANIFEST.md with timestamps and scene descriptions.



Generate contact sheets from the actual recordings.



Provide both original audio and a separately labelled normalized listening copy.



============================================================

24\. FINAL APK DELIVERY

============================================================



Build a normal production-configuration release APK intended for local owner testing.



Requirements:



\- Same application ID:

&#x20; com.elevateurbox.snapcircuit



\- Same application label:

&#x20; Snap Circuit



\- Same icon

\- Same compatible signing certificate

\- Compatible versionCode with the latest installed release

\- Compatible save format

\- No private reset interface

\- No maintenance tools

\- No debug banner

\- No developer shortcuts

\- No fake advertising

\- No test inventory

\- No automatic save reset



Verify the actual compiled artifact where feasible.



Also build a separate QA APK using an isolated application ID.



The QA APK must install alongside the normal application.



Include useful QA access for:



\- Representative campaign levels

\- All energy identities

\- Win streak states

\- World progression states

\- Device activation

\- Victory variants

\- Simulated POWER CHARGE

\- Light and Dark previews

\- Fresh-player testing



Clearly mark the QA application.



Never expose these tools in the normal release.



Place both APKs in:



build/evidence/phase18f/final/



Include the relevant Git commit in each filename.



Verify signing compatibility against the current b03d404 release.



Test the in-place upgrade on the emulator using a representative v11 private-reset save with continued gameplay progress.



Verify that:



\- Current level survives.

\- Coins survive.

\- Boosters survive.

\- Lives survive.

\- Historical progression protections survive.

\- Journey claims survive.

\- Settings survive.

\- Existing event state survives.

\- No maintenance UI appears.



Do not install either APK on the OPPO.



Provide exact PowerShell 5.1 commands for the owner to install the normal release manually at the end.



Use the owner's previous device serial only in the printed example commands:



97dc1f89



Do not execute those physical-device commands yourself.



============================================================

25\. FINAL DOCUMENTATION

============================================================



Produce:



docs/PHASE18F\_REPORT.md

docs/PHASE18F\_GAME\_FEEL\_AUDIT.md

docs/PHASE18F\_PROGRESS.md

docs/PHASE18F\_ELECTRICITY.md

docs/PHASE18F\_LIVING\_WORLD.md

docs/PHASE18F\_OVERCHARGE\_ECONOMY.md

docs/PHASE18F\_AUDIO.md

docs/PHASE18F\_PERFORMANCE.md

docs/PHASE18F\_QA.md

docs/PHASE18F\_DEVICE\_CHECKLIST.md



Documentation should reflect actual implementation.



Avoid writing unnecessary speculative documentation.



Create a review archive:



build/evidence/phase18f/SnapCircuit\_18F\_Review.zip



Include:



\- Final report

\- Game feel audit

\- Relevant screenshots

\- Contact sheets

\- Before/after comparison images

\- Showcase manifest

\- Fresh-player session manifest

\- Economy summary

\- Outstanding limitations



Keep the main videos available separately.



============================================================

26\. FINAL SELF-REVIEW

============================================================



Before declaring completion, critically inspect the game as a player.



Ask:



\- Does rotating a tile feel satisfying?

\- Can I see electricity travel through the actual circuit?

\- Are the devices large enough to recognize?

\- Do devices feel alive?

\- Is activating multiple devices memorable?

\- Is the final connection emotionally satisfying?

\- Does a difficult victory feel more meaningful?

\- Are normal victories fast enough?

\- Does the world visibly react to my progress?

\- Do I understand what I am working toward?

\- Does the first session become interesting quickly?

\- Does Ohmi feel like a companion?

\- Is the sound pleasant after repeated play?

\- Is the board still immediately readable?

\- Does the game feel visually consistent?

\- Do I want to play another level?



If an implemented improvement looks cheap, distracting, repetitive or unfinished, refine it before delivery.



Do not assume that working code guarantees a good player experience.



Inspect actual runtime output.



Perform multiple refinement passes where they produce meaningful improvements.



============================================================

27\. FINAL RESPONSE FORMAT

============================================================



Provide a clear final report containing:



A. Executive summary.



B. Original game feel problems discovered.



C. Everything implemented.



D. Electricity improvements.



E. Device animation improvements.



F. Victory improvements and coin-counter fix.



G. Win streak and Overcharge implementation.



H. Living World implementation and coverage across all worlds.



I. Ohmi improvements.



J. Sound and music improvements.



K. First-session improvements.



L. Economy changes and simulation results.



M. Fresh-player versus private-reset experience.



N. Test results and exact passing/failing counts.



O. Emulator performance results.



P. Real limitations and unfinished work.



Q. Before/after evidence.



R. Continuous gameplay recording path.



S. Showcase recording path.



T. Review ZIP path.



U. Normal release APK path and SHA-256.



V. QA APK path and SHA-256.



W. Exact PowerShell 5.1 installation commands.



X. Local commits.



Y. What remains for the owner to test physically.



Z. Honest assessment of readiness for Phase 19.



Clearly separate:



\- Implemented and tested

\- Implemented but not physically tested

\- QA-only functionality

\- Proposed functionality

\- Blocked external dependencies



Do not report physical-device FPS without measurements.



Do not claim physical sound or haptics validation.



Do not use the deferred OPPO checks as a reason to leave the computer-based implementation unfinished.



============================================================

28\. FINAL EXECUTION INSTRUCTION

============================================================



Begin now.



Work autonomously and continuously.



Use the existing repository and evidence.



Audit, implement, test, inspect, refine, record and deliver.



Do not stop after completing the first few sections.



Do not return with only a plan.



Do not interrupt the owner for routine implementation decisions.



Do not wait for the OPPO.



Do not stop merely because system memory is high.



Recover from resource pressure intelligently.



Do not sacrifice save safety or existing player inventory.



Do not introduce unapproved external costs.



Do not push or merge.



Do not begin Phase 19.



Complete Phase 18F to the highest practical quality achievable with the available development environment.



The main success criterion is a genuinely more satisfying game to play, supported by working implementation and honest runtime evidence.

