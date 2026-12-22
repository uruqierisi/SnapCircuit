<!--
Phase 18F.1 master brief. Saved verbatim from the owner's instruction of
2026-12-22. Authoritative; never edit. Requirements are tracked in
docs/PHASE18F1_REQUIREMENTS_MATRIX.md.
-->

# SNAP CIRCUIT — PHASE 18F.1
# FINAL GAMEPLAY POLISH, QUALITY CONTROL & RELEASE CANDIDATE

Project:
C:\Users\codex\Desktop\ElevateUrBox\SnapCircuit

Developer:
ElevateUrBox

You are continuing development of SNAP CIRCUIT.

You are acting as a senior mobile puzzle game director, senior Flutter/Flame engineer, technical artist, animation specialist, audio designer, game economy designer and independent QA engineer.

Phase 18F has been reviewed externally using the delivered documentation, requirements matrix, screenshots, contact sheets, original showcase, normalized listening copy and continuous fresh-player recording.

The review identified several concrete defects, incomplete requirements, presentation weaknesses and evidence-quality problems.

This phase is an implementation and correction phase.

It is not a planning exercise.

It is not a complete redesign.

It is not authorization to begin Phase 19.

Implement the corrections, test them, inspect the results, refine them and deliver a working release candidate.

============================================================
1. AUTHORITATIVE PROJECT CONTEXT
============================================================

Before implementation, inspect the actual working tree, repository HEAD, recent commits and existing project documentation.

Read at minimum:

- CLAUDE.md
- docs/PHASE18F_MASTER_BRIEF.md
- docs/PHASE18F_REQUIREMENTS_MATRIX.md
- docs/PHASE18F_FINAL_COMPLIANCE.md
- docs/PHASE18F_REPORT.md
- docs/PHASE18F_PROGRESS.md
- docs/PHASE18F_DECISIONS.md
- docs/PHASE18F_KNOWN_ISSUES.md
- docs/PHASE18F_QA.md
- docs/PHASE18F_AUDIO.md
- docs/PHASE18F_ELECTRICITY.md
- docs/PHASE18F_LIVING_WORLD.md
- docs/PHASE18F_OVERCHARGE_ECONOMY.md
- docs/PHASE18F_GAME_FEEL_AUDIT.md
- docs/PHASE18F_PERFORMANCE.md
- docs/PHASE18F_DEVICE_CHECKLIST.md

Inspect evidence under:

build/evidence/phase18f/

The previous reported final code commit is:

51bf40d

Verify the actual repository state.

The previous baseline reportedly includes:

- 1,831 passing tests.
- Save format v12.
- Private campaign reset compatibility.
- Eight energy identities.
- Existing campaign containing 10,000 levels.
- Twenty worlds.
- Living World progression.
- Five-stage Overcharge streak.
- Adaptive music.
- Signature victory moments.
- Existing release and isolated QA APKs.

Do not blindly trust the previous completion report.

Verify important claims against actual code and actual evidence.

The previous compliance report is a starting point.

Preserve the original Phase 18F documentation as historical evidence.

============================================================
2. MANDATORY EXECUTION PROTOCOL
============================================================

At the beginning of this phase, save the complete current instructions into:

docs/PHASE18F1_MASTER_BRIEF.md

Preserve the original instruction text as faithfully as possible.

Create and maintain:

docs/PHASE18F1_REQUIREMENTS_MATRIX.md
docs/PHASE18F1_PROGRESS.md
docs/PHASE18F1_DECISIONS.md
docs/PHASE18F1_KNOWN_ISSUES.md

Extract every actionable requirement into a traceability matrix.

Each requirement must contain:

- Unique requirement ID
- Original section
- Priority
- Requirement
- Implementation status
- Changed source files
- Automated test evidence
- Runtime evidence
- Visual or audio verification
- Relevant commit
- Outstanding limitations

Use explicit statuses:

NOT STARTED
IN PROGRESS
IMPLEMENTED
TESTED
VISUALLY VERIFIED
COMPLETE
PARTIAL
FAILED
BLOCKED

Do not mark a visual requirement COMPLETE solely because code exists.

Do not mark an audio requirement COMPLETE solely because a WAV file exists.

Do not mark a recording requirement COMPLETE solely because an MP4 exists.

Do not mark an economic requirement COMPLETE solely because the happy-path test passes.

Update the progress file after every significant implementation group.

If context compaction occurs:

1. Re-read the Phase 18F.1 master brief.
2. Re-read the requirements matrix.
3. Re-read the progress file.
4. Inspect recent commits and git status.
5. Continue the remaining work.

Do not restart completed work unnecessarily.

Do not forget requirements after compaction.

Do not stop after generating the documentation.

============================================================
3. AUTONOMY, HARDWARE AND RESOURCE MANAGEMENT
============================================================

The owner explicitly authorizes autonomous implementation, local testing, emulator operation, local builds, recording, evidence generation, local Git commits and corrective refinement within this project.

No physical phone is required.

DO NOT operate the owner's OPPO.

DO NOT install anything on the owner's OPPO.

DO NOT target any physical Android device.

DO NOT wait for a phone to be connected.

DO NOT modify personal phone settings.

DO NOT spend hours waiting for device cooldown or battery charging.

Use explicit emulator serial numbers for all ADB commands.

Use host tests, Android emulator, deterministic rendering, integration tests and other appropriate local development tools.

RESOURCE MANAGEMENT:

Do not stop solely because system memory reaches 90%, 95% or 99%.

Independently manage resource pressure.

- Serialize heavy tasks.
- Reduce parallel Gradle workers.
- Stop only your own unnecessary processes.
- Use smaller emulator configurations.
- Restart your own emulator if necessary.
- Reduce simultaneous video processing.
- Use software rendering or encoding where appropriate.
- Release unused temporary caches safely.
- Save progress checkpoints.
- Retry failed operations using alternative methods.
- Continue independent tasks while other operations recover.

Do not deliberately exhaust system memory.

Do not disable OS protections.

Do not kill unrelated user applications.

Do not modify unrelated global configuration.

If an optional external dependency is unavailable, complete all remaining independent requirements.

Do not ask routine questions already resolved by this brief.

Do not stop between implementation groups waiting for approval.

Do not purchase services or consume paid external generation credits.

Do not push or merge.

Do not begin Phase 19.

============================================================
4. CRITICAL PRESERVATION REQUIREMENTS
============================================================

Preserve:

- com.elevateurbox.snapcircuit
- Snap Circuit display name
- Existing icon and branding
- Existing signing compatibility
- Existing campaign level IDs
- Existing campaign generation
- Existing level layouts
- Existing solutions
- Existing move limits
- Existing star thresholds
- Existing coins
- Existing booster inventory
- Existing lives and regeneration timers
- Existing purchases
- Existing Journey claims
- Existing Power Spin state
- Existing events
- Existing cosmetics
- Existing Daily Rewards
- Existing Energy Crates
- Existing POWER CHARGE state
- Existing settings
- Existing accessibility preferences
- Existing save migration support
- Existing private campaign-reset protections
- Existing Light and Dark themes

The owner's personal campaign has previously been reset privately.

The owner has continued playing since that reset.

The private reset is not a public game feature.

Do not add public reset functionality.

Do not expose maintenance controls in the release.

Do not reset existing player state during application upgrade.

Do not invalidate paid-star history.

Do not allow duplicate Journey rewards.

Do not silently create a fresh save if migration fails.

Support v11 and v12 upgrade paths.

Avoid creating v13 unless genuinely necessary.

If a new schema is required, implement documented, atomic and tested migrations.

Preserve existing owner modifications.

Inspect git status before editing.

Do not stage unrelated files.

============================================================
5. P0 — CORRUPTED FRESH PLAYER RECORDING
============================================================

An external review discovered that:

build/evidence/phase18f/fresh_player_final/video/fresh_session_dark.mp4

is severely corrupted.

Observed samples:

00:05 — Home visible.
00:29 — Level 1 visible.
00:48 — Victory visible.
00:53 — Level 2 visible.
01:03 — Level 2 visible.
01:08 — Black image.
01:28 — Corrupted imagery in the generated contact sheet.
03:23 — Black image.
06:41 — Corrupted or black image.
10:45 — Black image.
12:43 — Black image.
13:03 — Black image.

The previously delivered contact sheet independently demonstrates the same problem.

The previous requirements matrix nevertheless marked:

18F-REC-002 as COMPLETE.
18F-REC-007 as COMPLETE.

This is an evidence-validation failure.

Investigate the original recording and capture pipeline.

Determine whether the defect originates from:

- Emulator rendering
- GPU translation failure
- Screen capture
- Hardware encoder
- Software encoder
- Timestamp handling
- Variable frame rate
- File concatenation
- Pixel format
- Corrupted frames
- Video transcoding
- Container metadata
- Other causes

Do not assume the game itself went black without additional evidence.

Preserve the original broken evidence for diagnosis.

Document the root cause or the strongest supported explanation.

Implement a reliable capture workflow.

Re-record the continuous session from a fresh isolated player profile after all gameplay fixes are complete.

Do not reuse the corrupted recording as final evidence.

============================================================
6. P0 — AUTOMATED VIDEO EVIDENCE VALIDATOR
============================================================

Implement a reusable local evidence-validation tool.

Suggested location:

tools/qa/validate_recording.py

Use FFmpeg, FFprobe and appropriate image analysis tools available locally.

The validator must check:

- Full-file decoding.
- Valid duration.
- Video stream presence.
- Expected dimensions.
- Expected orientation.
- Unexpected black frames or black stretches.
- Unexpected frozen stretches.
- Severe corruption.
- Decoder errors.
- Unexpected timestamp jumps.
- Audio stream presence where expected.
- Significant audio gaps.
- Audio/video duration mismatch.
- Distinct frame counts.
- Encoded FPS versus actual distinct visual updates.
- Unexpected empty images.
- Obvious rendering corruption.

Treat intentional fades and static menus appropriately.

Do not automatically classify a legitimate dark scene as corrupted.

Validate suspicious intervals using sampled images and contextual evidence.

Produce:

- A machine-readable JSON report.
- A human-readable Markdown report.
- A full-video contact sheet.
- A list of suspicious timestamps.
- Representative screenshots of suspicious intervals.

Test the validator against:

1. The known-corrupted Phase 18F fresh-player video.
2. A known-good representative recording.
3. A deliberately generated black-frame test file.
4. A deliberately generated frozen-frame test file.

The validator must detect the existing damaged recording.

If it incorrectly approves that recording, improve it.

Run this validator on every newly delivered final recording.

Manually inspect representative samples after automatic validation.

Do not claim a recording is valid if substantial unexplained corruption remains.

============================================================
7. P0 — RETRY LIFE COUNTER PRESENTATION BUG
============================================================

A new visible defect was identified in:

SnapCircuit_18F_showcase.mp4

Around 02:01.5–02:03.

Before retry:

"Retry uses 1 life · 4 of 5 left afterwards"

During the retry transition:

"Retry uses 1 life · 5 of 5 left afterwards"

Then:

"Retry uses 1 life · 4 of 5 left afterwards"

The final gameplay state appears to show four lives.

Investigate the exact implementation.

Determine whether the displayed counter temporarily reads inconsistent authoritative and presentation states.

Fix the defect.

The displayed life cost and remaining lives must stay logically consistent during every animation frame.

Desired behavior:

1. Start with five lives.
2. Display that retry consumes one life.
3. Display that four lives will remain.
4. Animate the consumed heart.
5. Transition the HUD to four lives.
6. Restart the level with four lives.

The text must never temporarily claim five lives will remain.

Do not duplicate consumption.

Do not alter existing economic rules.

Test:

- Five lives.
- Four lives.
- Two lives.
- One life.
- Zero lives.
- Unlimited lives.
- Lives regeneration near the retry boundary.
- Rapid repeated retry taps.
- Background and resume during retry.
- Interrupted retry animation.
- Reduced motion.
- Light and Dark themes.
- Last move and purchased continuation.

Create a regression test that fails against the previous behavior.

Check multiple intermediate animation frames.

Capture before and after evidence.

============================================================
8. P0 — GLOBAL COUNTER CONSISTENCY AUDIT
============================================================

The previous phases have exposed two related presentation issues:

- Victory coins temporarily increasing, reverting and increasing again.
- Retry remaining lives temporarily displaying an incorrect amount.

Audit all visual counters and reward presentations for similar bugs.

Inspect:

- Coins
- Lives
- Moves
- Stars
- Booster counts
- Free turns
- Undo inventory
- Hint inventory
- Hammer inventory
- Shuffle inventory
- +5 moves
- Store purchases
- Journey Rewards
- Power Spin
- Energy Crates
- Overcharge
- POWER CHARGE
- Event progress
- Timed rewards

Ensure consistency between:

- Authoritative persistent state.
- Pending transaction state.
- Animation presentation state.
- Final visible state.

The underlying transaction must remain correct independently of animations.

A skipped, interrupted or disposed animation must never:

- Pay twice.
- Consume twice.
- Lose an earned reward.
- Temporarily show an impossible balance.
- Restore already spent inventory.
- Create a rollback in displayed rewards.

Reuse existing architecture where possible.

Avoid unnecessary large-scale refactoring.

============================================================
9. P1 — VICTORY 2.1: VISUAL HIERARCHY AND SATISFACTION
============================================================

The externally reviewed Overcharge victory at level 51 currently displays multiple competing messages:

- OVERCHARGED!
- 5 wins in a row
- PERFECT CIRCUIT!
- POWER SURGE!
- OVERCHARGE · OVERCHARGED
- LEVEL 51 COMPLETE
- MOVES 16/19
- +40
- NEXT LEVEL

This composition is too dense.

Improve the hierarchy significantly.

Preserve the approved stars, illustrated ribbon, dark navy, electric colors and premium visual identity.

Do not redesign the entire game.

9.1 ONE PRIMARY MOMENT

Display only one primary achievement at a time.

Suggested priority:

- Significant world or sector milestone
- Overcharge
- Clutch
- Perfect Circuit
- Power Surge
- On Fire
- Clean Circuit

Adjust priority only when justified by the actual experience.

Secondary achievements should be recorded internally or communicated through restrained icons and contextual animation.

Do not stack multiple achievement sentences.

Do not repeat "OVERCHARGED" unnecessarily.

9.2 VICTORY COMPOSITION

Build a clean hierarchy:

- One primary celebration.
- Earned stars.
- Level completion ribbon.
- Important performance statistic.
- Actual earned rewards.
- Compact streak indicator when relevant.
- Clear NEXT LEVEL button.

Keep secondary information subordinate.

Avoid overlapping the primary message with important devices on the board.

The solved circuit should remain visible and understandable.

9.3 VICTORY PACING

Refine the timing of:

- Final electrical surge.
- Device reactions.
- Solved-board reveal.
- Star impacts.
- Achievement reveal.
- Coin flight.
- Streak progression.
- NEXT LEVEL availability.

Important wins should feel special.

Ordinary wins should remain fast.

Allow safe acceleration and skipping.

Do not require the player to watch every animation repeatedly.

Do not delay an already available NEXT action unnecessarily.

9.4 VISUAL VARIATION

Normal:
Precise and efficient.

Hard:
Richer electrical framing.

Super Hard:
Controlled lightning and stronger impacts.

Perfect:
Distinctive gold-and-cyan accent.

Clutch:
A short tension-release moment.

Overcharge:
A recognizable charged frame and special Ohmi reaction.

Use shared visual language.

Do not overwhelm the player with simultaneous effects.

9.5 REPLAY VICTORY

Never celebrate a fake reward.

For historical paid-star replays:

- Preserve earned stars visually.
- Celebrate genuine achievements.
- Show personal-best improvements only when accurate.
- Avoid +0 coin animations.
- Preserve duplicate-payment safeguards.

============================================================
10. P1 — OHMI POSITIONING AND PERSONALITY
============================================================

The previous Phase 18F report acknowledged that:

- Ohmi remains partially cropped behind the victory panel.
- Ohmi can appear crowded near a lower-left device.
- Large boards may leave insufficient space for gameplay placement.
- Existing artwork consists of four approved poses.

Improve this with the available assets.

10.1 RESPONSIVE VICTORY PLACEMENT

Prototype multiple layouts:

- Ohmi beside the ribbon.
- Ohmi beside the stars.
- Ohmi entering briefly beside the board.
- Ohmi appearing above the panel with sufficient visible body.
- A compact intentional portrait treatment.

Select the best layout per available screen geometry.

The final result must look deliberately composed.

Avoid an awkwardly cut-off character.

A deliberately framed portrait is acceptable when full-body placement is impossible.

Do not conceal important rewards, buttons or board devices.

10.2 GAMEPLAY POSITIONING

Calculate valid character placement from:

- Board bounds.
- Device bounds.
- Available vertical space.
- Booster toolbar.
- Safe areas.
- Text scaling.
- Current visual state.

Prefer unused space.

If no safe placement exists, use a compact alternative or hide the gameplay mascot while preserving important reactions elsewhere.

Do not cover interactive elements.

10.3 PERSONALITY

Improve contextual behavior:

- Delighted by multi-device connections.
- Concerned during low moves.
- Excited during Overcharge.
- Relieved after Clutch.
- Encouraging after failure.
- Interested in newly powered world objects.

Use meaningful facial expressions and restrained antenna behavior.

Prevent repetitive reactions on every move.

Use appropriate cooldowns.

Preserve the approved visual character identity.

Do not generate inconsistent replacement artwork.

Do not spend excessive time retrying unavailable image-generation capabilities.

10.4 FUTURE ART HANDOFF

Create:

design-references/phase18f1/ohmi/

Include a clean reference package with:

- Existing approved transparent character assets.
- Character color references.
- Current approved proportions.
- Required pose list.
- Intended usage and display dimensions.
- Clear reference-conditioned generation prompts.
- Transparent-background requirements.
- Acceptance criteria.

Include desired future poses:

- Thinking
- Relieved
- Celebrating
- Waving
- Pointing
- Concerned
- Sleeping
- Surprised
- Charging
- Overcharged
- Encouraging
- Proud

Do not overwrite existing owner-provided design-reference folders.

============================================================
11. P1 — OVERCHARGE ECONOMY: OWNER APPROVES OPTION B
============================================================

The owner approves OPTION B from:

docs/PHASE18F_OVERCHARGE_ECONOMY.md

Implement and enable this in the normal release.

Exact reward:

One Hint when a qualifying five-win streak is reached.

Maximum:

One Overcharge Hint reward per eligible local calendar day.

Do not enable Option A.

Do not award a Free Turn at three wins.

Do not add a new currency.

Do not add paid streak protection.

Do not add mandatory advertisements.

11.1 ELIGIBILITY

Preserve the existing tested streak progression rules where compatible.

Ensure:

- Eligible first-time campaign victories advance the streak.
- Ordinary historical replays do not farm economic rewards.
- Private-reset progression respects existing paid history and anti-farming protections.
- An unfinished backgrounded level does not automatically destroy a streak.
- A legitimate final loss resets the streak.
- A valid continuation does not incorrectly reset it.
- Five qualifying wins can grant one Hint.
- Repeated victories on the same day cannot grant additional Overcharge Hints.
- Returning the next eligible calendar day permits a new legitimate reward opportunity.

Explicitly define behavior for a streak continuing past five and across midnight.

Do not grant rewards simply for opening the application.

11.2 PRESENTATION

Communicate the reward clearly.

Examples:

OVERCHARGED!
5 WINS IN A ROW

+1 HINT

Animate the Hint into the existing inventory.

If the daily reward has already been obtained, continue visual streak progression without falsely promising additional rewards.

Do not show a misleading reward preview.

Keep the meter compact.

11.3 SAFEGUARDS

The reward must be persisted atomically with the eligible victory settlement.

Test:

- First five-win streak.
- Multiple five-win streaks on the same day.
- Midnight crossing.
- Application restart.
- Force-close during animation.
- Restoring a supported earlier save.
- Replaying historical levels.
- Private-reset player.
- Rapid NEXT taps.
- Duplicate victory callbacks.
- Inventory persistence.
- Existing Hint purchase and consumption.

Existing store prices and all unrelated economy values must remain unchanged.

Update the economy simulation and documentation to reflect the approved release configuration.

============================================================
12. P1 — ELECTRICITY AND DEVICE FEEDBACK REFINEMENT
============================================================

Keep the Phase 18F electrical architecture.

Improve the visible satisfaction of connecting circuits.

12.1 ELECTRICITY

Review the real gameplay sequence frame by frame.

Ensure players can visually understand:

- Where power originates.
- Which connection was just made.
- How electricity travels through the newly powered path.
- Which device was activated.
- Which branches remain unpowered.

Improve:

- Directional energy-front readability.
- Junction activation.
- Corner continuity.
- Device arrival impact.
- Multi-device synchronization.
- Final circuit completion.

Use a balance of:

- A bright travelling core.
- A softer surrounding glow.
- Localized sparks at important points.
- A stable powered final state.

Preserve the distinctions among all eight energy identities.

Avoid constant visual noise.

Avoid excessive bloom that makes the electrical path difficult to read.

Do not add full-screen white flashes.

12.2 DEVICE VISIBILITY

Compare device sizes across small, medium and dense boards.

The device must be recognizable at actual phone display scale.

Increase visible device size only where available space permits.

Improve silhouettes, powered-state contrast and activation motion.

Prioritize:

- Robot awakening.
- Lamp illumination.
- Fan acceleration.
- Battery charge.
- Motor activation.
- Existing other device-specific responses.

Use the device's actual function as the animation inspiration.

Avoid identical bounce animations for all devices.

12.3 MULTI-DEVICE SIGNATURE

A single movement powering several devices should be a memorable interaction.

Coordinate:

- Directional travelling electricity.
- Rising connection notes.
- Individual device activation.
- One restrained combined energy accent.

Keep input responsive.

Do not introduce artificial delays to ordinary gameplay.

Preserve reduced motion and haptic preferences.

============================================================
13. P1 — SOUND DESIGN 2.1
============================================================

The existing Phase 18F music and SFX represent an improvement.

External feedback:

Some combined electronic effects still sound overly sharp, synthetic and crowded, especially during victory.

Improve the original runtime mix.

13.1 FREQUENT INTERACTIONS

Review:

- Rotation.
- Magnetic snap.
- Connection.
- Junction.
- Electrical discharge.
- Device activation.

Improve physical weight and clarity.

Use restrained low-mid body and carefully controlled high-frequency transients.

Avoid harsh repetitive high-pitched electronic beeps.

Do not overly increase bass that will disappear on phone speakers.

13.2 VICTORY AUDIO

Separate the musical and mechanical roles of:

- Final connection.
- Electrical surge.
- Star impact.
- Achievement confirmation.
- Coin collection.
- Overcharge.

Prevent excessive simultaneous peaks.

Maintain a recognizable victory melody.

Reduce masking and excessive high-frequency accumulation.

Use sensible voice limits, gain management and ducking.

13.3 MUSIC

Preserve the adaptive music system.

Review the Home, gameplay and difficult-level transitions.

Ensure:

- Music remains unobtrusive during longer sessions.
- Scene changes crossfade smoothly.
- Loops do not have audible clicks.
- Music does not restart unnecessarily.
- Muted music remains muted after resume.
- Music does not compete with important feedback.

13.4 EVIDENCE

Provide short original-audio comparisons:

- Rotation before and after.
- Electrical connection before and after.
- Multi-device activation.
- Victory before and after.
- Overcharge.
- Home-to-gameplay music transition.

Provide separately labelled normalized listening copies.

Measure clipping, integrated loudness and peak levels.

Do not modify only the showcase recording while leaving the gameplay mix unchanged.

============================================================
14. P1 — LIVING WORLD REFINEMENT
============================================================

The current Living World implementation has a shared Home island illustration and individually positioned world landmark lights.

The feature is promising but visually incomplete.

Improve it using the current approved artwork and reusable layers.

The player should feel that solving puzzles restores the world.

14.1 EARLY WORLD PROGRESSION

Review the first sector at:

- Level 1
- Level 3
- Level 5
- Level 10
- Level 15
- Level 20
- Level 30
- Level 50
- Level 75
- Level 100

Ensure meaningful milestones are visibly distinguishable.

Consider improvements such as:

- Reactor core activation.
- Local illuminated pathways.
- Existing generators beginning to operate.
- Powered street lights.
- Electrical connections between existing structures.
- Animated machinery.
- Environmental lighting that corresponds to actual objects.
- A short celebration when an important structure activates.

Avoid merely increasing global brightness.

Avoid placing unrelated decorative particles over the entire island.

14.2 EMPTY HOME PLATFORMS

Inspect the existing four visible Home platforms.

Where progression and approved artwork support it, make the platforms visually communicate future restoration and completed development.

Possible treatments:

- Subtle inactive construction outlines.
- Existing locked-device silhouettes.
- A restrained electrical connection preview.
- A newly populated platform after a genuine milestone.

Do not invent unsupported gameplay functionality.

Do not mislead players into believing decorative objects are tappable.

14.3 MILESTONE PREVIEW

Make the next world improvement understandable.

Use concise copy.

Examples:

2 LEVELS TO REACTOR ONLINE
NEXT UPGRADE IN 3 LEVELS
DISTRICT POWER RESTORED

Use natural English and accurate progression values.

Avoid overcrowding the Home header.

Reduce redundant text where necessary.

14.4 WORLD DIFFERENTIATION

Improve the relationship between the actual current world and Home wherever practical using existing artwork.

Review whether world-specific environmental details can be layered safely.

Preserve existing visual identity and performance.

Do not replace high-quality approved assets with inferior generated substitutes.

14.5 ART PACKAGE

Create:

design-references/phase18f1/worlds/

Prepare a reference package containing:

- All existing approved world illustrations.
- World names and themes.
- Existing dimensions.
- Required target dimensions.
- Powered and unpowered visual state requirements.
- Landmark locations where available.
- Recommended transparent-layer separation.
- Reference-conditioned generation prompts.
- Consistency and acceptance criteria.

The future target is genuine high-resolution world artwork.

Do not upscale existing 384 px images and claim they are newly generated 768 px illustrations.

Do not block this implementation phase on unavailable art generation.

============================================================
15. P1 — FIRST SESSION EXPERIENCE
============================================================

Review the first 20 campaign levels from a completely fresh isolated save.

A previous personal campaign reset does not accurately represent a new player's experience.

Audit both profiles separately.

PROFILE A:

- Completely fresh player.
- Default inventory.
- Normal tutorial.
- Normal first-time reward flow.
- Normal unlocks.
- New Overcharge Option B.

PROFILE B:

- Representative private-reset save.
- Preserved inventory.
- Historical paid-star protections.
- Preserved Journey claims.
- Replayed early campaign.

Evaluate:

- First screen.
- First PLAY interaction.
- First tile rotation.
- First connection.
- First victory.
- First meaningful reward.
- First five levels.
- First world upgrade.
- First streak.
- First failure.
- First retry.
- First booster.
- First new-energy preview.

15.1 ONBOARDING

Ensure early instructions are:

- Brief.
- Understandable.
- Contextual.
- Dismissed naturally.
- Not repeated unnecessarily.

Do not introduce lengthy forced tutorial sequences.

15.2 FIRST LEVEL

Review how quickly a new player can begin interacting.

Separate real application loading time from delays introduced by the QA driver.

Do not treat automation waiting time as application performance.

Ensure the first rotation immediately demonstrates the satisfaction of restoring power.

15.3 EARLY VARIETY

Preserve campaign level layouts and authoritative solutions.

Improve the perception of variety through:

- Device reactions.
- Appropriate environmental milestones.
- First-time celebrations.
- New-energy anticipation.
- Overcharge introduction.
- Contextual presentation.

Maintain existing energy unlock rules unless a proven correctness defect exists.

Do not silently regenerate the campaign.

15.4 POPUP CONTROL

Avoid forcing multiple reward, event, achievement or promotional dialogs immediately after a single early level.

Review popup sequencing.

Prioritize the primary earned moment.

Queue or defer secondary messages safely.

Do not hide earned rewards.

============================================================
16. P1 — ENERGY CRATE AND REWARD VERIFICATION
============================================================

The Phase 18F documentation states that Energy Crates were not opened during live emulator verification.

Close this gap.

Create an isolated QA scenario that legitimately reaches an Energy Crate claimable state.

QA fixtures may seed prerequisites in the isolated QA package.

The actual claim must use the normal production reward logic.

Test:

- Crate eligibility.
- Crate collection.
- Opening animation.
- Reward reveal.
- Coins.
- Boosters.
- Inventory update.
- Duplicate taps.
- Background and resume.
- Interrupted reveal.
- App restart.
- Already claimed state.
- Light and Dark modes.

Do not expose fixture generation in the normal release.

Also recheck:

- Journey.
- Power Spin.
- Store.
- Insufficient coins.
- POWER CHARGE using simulated QA advertisements.
- Discovery Lab.
- Sector Complete.
- World Complete.
- Campaign Complete.

Preserve all existing odds and reward values.

Do not integrate a real ad provider.

Do not add real advertising credentials.

============================================================
17. P1 — RESPONSIVE UI AND ACCESSIBILITY
============================================================

Test at least:

- 320 × 568
- 360 × 740
- 390 × 844
- 412 × 915

Include additional representative Android dimensions where practical.

Test:

- Text scale 1.0
- Text scale 1.3
- Light Mode
- Dark Mode
- Reduced motion
- Music disabled
- Sound disabled
- Haptics disabled
- Gesture navigation
- Bottom safe areas
- Large top insets
- Short screens
- Tall screens
- Dense boards
- Small early boards

Inspect:

- Victory text hierarchy.
- Ohmi cropping.
- Device positioning.
- Overcharge indicators.
- Power-up objectives.
- Remaining moves.
- Booster toolbar.
- Out of Moves.
- Retry.
- Store.
- World milestones.
- Reward collection controls.

Do not validate only the easiest layouts.

The previous host fixture loaded levels 1–100 and substituted level 100 when higher levels were requested.

Improve the fixture or use the full campaign where needed.

Explicitly verify that requested high-level tests actually render their intended level.

Do not present fallback-level renders as proof of other levels.

============================================================
18. PERFORMANCE AND STABILITY
============================================================

Retain and improve existing optimizations.

Review:

- SigStill.
- Static board caching.
- Partial tile invalidation.
- Cached backdrops.
- HUD repaint isolation.
- Particle allocations.
- Device animations.
- Frame scheduling.
- Audio instances.
- Texture lifetime.
- Controller disposal.
- World animation layers.
- Invisible background effects.

Previous physical-device measurements belong to earlier builds.

Do not claim physical-device FPS for Phase 18F.1.

Use emulator and host evidence.

Where possible:

- Measure frame-time distributions.
- Measure build and raster timings.
- Measure memory behavior.
- Profile repeated level transitions.
- Profile long sessions.
- Inspect image cache growth.
- Detect unnecessary per-frame allocations.

Run a stability session covering:

- Repeated Home and gameplay transitions.
- Consecutive victories.
- Repeated retries.
- Store navigation.
- Power Spin.
- World milestones.
- Background and resume.
- Theme switching.
- Booster use.
- Audio mute and unmute.

Target a meaningful extended session of at least 15–20 minutes on an isolated emulator.

Do not count inactive waiting as active gameplay testing.

Keep visual quality as high as practical.

Do not improve measurements by silently removing approved effects.

Do not hard-cap gameplay at 30 FPS as an optimization shortcut.

============================================================
19. EXPANDED REGRESSION TESTING
============================================================

Run all previous automated tests.

Add meaningful regression coverage for:

- Retry life counter presentation.
- Intermediate heart consumption frames.
- Global counter consistency.
- Victory reward interruption.
- Achievement priority.
- Multiple simultaneous achievements.
- Victory layout hierarchy.
- Responsive Ohmi placement.
- Overcharge Option B.
- One Hint per eligible day.
- Overcharge persistence.
- Historical replay protection.
- Private-reset progression.
- Fresh-player progression.
- v11 migration.
- v12 compatibility.
- Energy Crate opening.
- Real high-level test fixtures.
- Sound settings persistence.
- Background and resume.
- Controller disposal.
- Corrupted recording rejection.
- Release build isolation.

Run:

- dart format checks
- flutter analyze
- flutter test
- Existing campaign reproducibility checks
- Relevant integration tests
- Release build
- Isolated QA build

Do not delete existing tests to improve pass counts.

Do not weaken assertions to conceal failures.

Distinguish genuine project failures from emulator infrastructure failures.

Investigate and retry infrastructure failures using suitable alternatives.

============================================================
20. EXACT FINAL APK UPGRADE VERIFICATION
============================================================

The previous Phase 18F upgrade test used an earlier release build.

This phase must test the exact final APK delivered to the owner.

Build:

A. Normal release APK.
B. Isolated QA APK.

The normal release must retain:

- com.elevateurbox.snapcircuit
- Snap Circuit label
- Existing icon
- Compatible signing certificate
- Compatible versionCode
- Existing inventory and progress
- Production configuration
- Enabled Overcharge Option B

The normal release must exclude:

- Private campaign reset UI.
- Maintenance controls.
- Debug banner.
- Developer launchers.
- Test inventory grants.
- Simulated advertising.
- QA navigation.
- Unauthorized developer shortcuts.

Use emulator-only upgrade scenarios.

SCENARIO A:

b03d404 normal release with representative v11 private-reset save and continued progress.

Upgrade directly to the exact final Phase 18F.1 APK.

SCENARIO B:

51bf40d normal release with representative v12 progress.

Upgrade to the exact final Phase 18F.1 APK.

SCENARIO C:

Fresh installation of the exact final Phase 18F.1 APK.

For each relevant upgrade, verify:

- Current level.
- Campaign progress.
- Stars.
- Coins.
- All five booster inventories.
- Lives.
- Regeneration timers.
- Paid-star history.
- Journey claims.
- Events.
- Settings.
- Cosmetics.
- Overcharge state where applicable.
- No maintenance interface.
- No duplicate grants.
- Successful gameplay after upgrade.

Calculate SHA-256 for each final artifact.

Record the exact tested APK hash.

If production code changes after the upgrade test, rebuild and repeat the affected upgrade checks.

Do not claim exact-build verification based solely on an earlier commit.

Do not reinstall older versions over a newer save.

Do not operate the owner's OPPO.

============================================================
21. REQUIRED FINAL RECORDINGS
============================================================

Create:

build/evidence/phase18f1/

Suggested structure:

before/
after/
gameplay/
victory/
retry/
electricity/
devices/
overcharge/
living_world/
ohmi/
audio/
rewards/
fresh_player/
reset_player/
performance/
validation/
screenshots/
contact_sheets/
showcase/
final/

21.1 CONTINUOUS FRESH-PLAYER GAMEPLAY

Produce a genuine uninterrupted 10–15 minute fresh-player recording.

Filename:

fresh_player/SnapCircuit_18F1_fresh_gameplay.mp4

Requirements:

- Start with a fresh isolated save.
- Begin from Home or normal launch.
- Start at Level 1.
- Use only legal tile and UI inputs.
- Do not inject victories.
- Do not jump campaign levels.
- Do not modify the save in the middle.
- Do not accelerate playback.
- Keep original audio enabled.
- Include meaningful gameplay.
- Include normal reward flow.
- Show reaction to a loss or retry if naturally reached.
- Show Overcharge progression where naturally reached.
- Include Home progression where appropriate.

Automated play is permitted.

Clearly label automated legal-input gameplay.

Avoid artificial long pauses introduced by test automation.

Use realistic input spacing.

Do not claim automated gameplay demonstrates real user retention.

21.2 RELEASE SHOWCASE

Produce a polished 3–5 minute showcase.

Filename:

showcase/SnapCircuit_18F1_showcase.mp4

Include:

- Gameplay before and after.
- Electricity.
- Multiple-device connections.
- Device activation.
- Victory redesign.
- Overcharge reward.
- Ohmi staging.
- Life counter fix.
- Smooth retry.
- Living World progression.
- Energy Crate.
- Light and Dark Mode.
- Sound and music.
- Representative advanced gameplay.

Use authentic runtime footage.

Label emulator and QA-only scenarios accurately.

Provide:

showcase/SnapCircuit_18F1_showcase_listening_copy.mp4

The listening copy must be separately normalized and clearly identified.

21.3 FOCUSED BUG EVIDENCE

Provide short before and after recordings of:

- Retry remaining lives.
- Victory achievement hierarchy.
- Ohmi placement.
- Overcharge Option B.
- Counter consistency.
- Energy Crate opening.

21.4 RECORDING QUALITY

Prioritize reliable, fully decodable footage.

Target genuine 60 FPS where feasible.

Otherwise target genuine 30 FPS.

If the emulator cannot achieve this, use the highest reliably available capture rate and report it accurately.

Do not misrepresent a 30 FPS container as 30 unique visual updates per second.

Do not use artificial frame interpolation.

Do not use generated fake gameplay footage.

If necessary, lower the capture resolution to improve stability.

Use software encoding if hardware capture is unreliable.

Verify the output long after the first minute.

Run the recording validator over the entire final file.

Inspect samples at minimum around:

00:05
00:30
01:00
01:15
02:00
03:00
05:00
07:00
10:00
12:00
Final 10 seconds

Apply only timestamps within the actual recording duration.

Generate complete contact sheets.

Review the contact sheets.

If any recording is corrupted, fix the capture process and re-record it.

Never deliver substantially broken footage as successfully verified evidence.

============================================================
22. THREE-PASS INDEPENDENT QUALITY REVIEW
============================================================

After implementation, perform three independent review passes.

PASS 1 — TECHNICAL

Review:

- Actual Git diff.
- Save integrity.
- Duplicate rewards.
- State synchronization.
- Race conditions.
- Memory management.
- Controller lifecycle.
- Performance.
- Release exclusions.
- Migration behavior.

PASS 2 — VISUAL AND AUDIO

Inspect actual runtime screenshots and videos.

Evaluate:

- Board readability.
- Electricity direction.
- Animation quality.
- Device clarity.
- Ohmi placement.
- Victory hierarchy.
- Typography.
- Empty space.
- Visual clutter.
- Sound harshness.
- Music repetition.
- Reward timing.
- Professional finish.

PASS 3 — PLAYER EXPERIENCE

Evaluate the fresh-player and private-reset experience separately.

Identify:

- Repetition.
- Confusing onboarding.
- Unnecessary interruptions.
- Weak rewards.
- Misleading economy information.
- Unclear progression.
- Unnecessary waiting.
- Missing satisfaction.
- Unclear buttons.

Fix meaningful issues discovered during these reviews.

If subagents are available, use independent specialists for code review, visual quality, economy integrity and QA verification.

Use sequential reviews if memory is constrained.

Do not allow uncoordinated simultaneous edits to the same files.

Do not automatically accept your own implementation.

============================================================
23. FINAL DOCUMENTATION AND REVIEW ARCHIVE
============================================================

Produce:

docs/PHASE18F1_REPORT.md
docs/PHASE18F1_REQUIREMENTS_MATRIX.md
docs/PHASE18F1_FINAL_COMPLIANCE.md
docs/PHASE18F1_PROGRESS.md
docs/PHASE18F1_DECISIONS.md
docs/PHASE18F1_KNOWN_ISSUES.md
docs/PHASE18F1_QA.md
docs/PHASE18F1_PERFORMANCE.md
docs/PHASE18F1_RECORDING_VALIDATION.md
docs/PHASE18F1_UPGRADE_VERIFICATION.md
docs/PHASE18F1_OWNER_TEST_CHECKLIST.md

Create:

build/evidence/phase18f1/SnapCircuit_18F1_Review.zip

Include:

- Final report.
- Final compliance report.
- Requirements matrix.
- Verified screenshots.
- Complete contact sheets.
- Before and after comparisons.
- Recording validation reports.
- Scene manifests.
- Economy summary.
- Upgrade verification.
- Outstanding issues.
- Device checklist.

Keep videos and APKs outside the ZIP to simplify sharing.

Additionally create:

build/evidence/phase18f1/SnapCircuit_18F1_Art_Handoff.zip

Include the approved Ohmi and world artwork references, missing pose specifications and reference-conditioned generation instructions.

Do not include secrets, signing keys, personal saves, credentials or unrelated files.

============================================================
24. FINAL COMPLIANCE RULES
============================================================

Re-read this complete brief before finishing.

Reconcile every actionable requirement against actual evidence.

Review the original Phase 18F requirements that were incorrectly or incompletely verified.

Do not count PARTIAL, BLOCKED or FAILED requirements as COMPLETE.

Do not combine all statuses into a misleading success percentage.

Report separately:

- Total applicable requirements.
- Complete.
- Implemented but unverified.
- Partial.
- Failed.
- Blocked.
- Outstanding technical issues.
- Outstanding art issues.
- Outstanding physical-device checks.

Any requirement with missing mandatory evidence must remain incomplete.

Every P0 issue must be resolved or explicitly reported with a concrete blocker.

Do not hide missing functionality behind broad feature descriptions.

Do not claim that all 20 worlds received new unique illustrations if only overlays changed.

Do not claim new character poses without actual new artwork.

Do not claim successful recording validation if the output is damaged.

Do not claim owner acceptance.

============================================================
25. FINAL DELIVERY RESPONSE
============================================================

Provide a concise but complete final report organized as:

A. Executive summary.

B. Previously incorrect Phase 18F verification claims.

C. Corrupted recording root cause and resolution.

D. Recording validator results.

E. Retry life counter correction.

F. Global counter audit.

G. Victory redesign.

H. Electricity and device improvements.

I. Ohmi improvements.

J. Living World improvements.

K. Overcharge Option B implementation.

L. Audio and music refinements.

M. Energy Crate verification.

N. Fresh-player versus private-reset experience.

O. Automated test results.

P. Emulator performance and stability.

Q. Exact final APK migration results.

R. Remaining limitations.

S. Continuous gameplay video path and duration.

T. Showcase video and listening copy paths.

U. Review ZIP path.

V. Art handoff ZIP path.

W. Normal release APK path and SHA-256.

X. Isolated QA APK path and SHA-256.

Y. Local commits.

Z. Exact PowerShell 5.1 installation commands.

Use the owner's device serial only in example installation commands:

97dc1f89

Do not execute physical-device installation.

Provide the following final readiness decisions separately:

- Ready for owner installation.
- Ready for owner gameplay review.
- Ready for limited external playtesting.
- Ready for Phase 19 consideration.
- Ready for public release.

Public release readiness must consider unresolved production signing, physical performance, store compliance, privacy and advertising requirements.

Do not mark public release ready merely because the APK builds.

============================================================
26. FINAL EXECUTION INSTRUCTION
============================================================

BEGIN NOW.

Read the existing project state and original documentation.

Save this Phase 18F.1 brief.

Create the traceability matrix.

Investigate the confirmed evidence and gameplay defects.

Implement all feasible corrections.

Run the tests.

Inspect the actual visuals and audio.

Perform the independent review passes.

Refine the game.

Build the final APKs.

Verify the exact final upgrade paths.

Record and validate the complete gameplay session.

Prepare the evidence archives.

Update the final compliance report.

Continue autonomously between implementation groups.

Do not return after planning.

Do not stop after fixing only the recording.

Do not stop after fixing only the retry counter.

Do not stop after a successful build.

Do not wait for the OPPO.

Do not stop solely because of high memory usage.

Do not abandon independent work because an optional dependency is unavailable.

Do not start Phase 19.

The final objective is a stable, polished, satisfying and honestly verified release candidate that the owner can install and evaluate on the physical phone.
