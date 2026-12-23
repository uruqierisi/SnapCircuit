# Phase 18F.1 — Final compliance (§24)

This is reconciled against `PHASE18F1_REQUIREMENTS_MATRIX.md` at the final
commit. Each count is separate; there is no blended percentage. All runtime
evidence comes from the Android emulator. **Owner acceptance has not been
given and is not claimed.**

**Final builds:**
- code commit 32fe484;
- release SHA-256 `ee0f34a2…ca8eba`;
- QA SHA-256 `b10a3a2e…c5ec94`.

## 1. Requirement counts

| Count | Number | Matrix statuses |
|---|---|---|
| Total requirements | 138 | |
| Not applicable | 1 | SND-003 (music unchanged since 18F F-13) |
| **Total applicable** | **137** | |
| Complete, with evidence | 51 | 50 COMPLETE, 1 VISUALLY VERIFIED (LIFE-008) |
| Implemented, unverified at runtime | 69 | TESTED: automated tests pass; not separately seen at runtime or on a phone |
| Partial | 15 | CTX-002, LIFE-006, LIFE-007, VIC-005, VIC-006, OHM-004, ELEC-002, ELEC-003, DEV-003, SND-004, LW-005, CRATE-004, RESP-002, PERF-005, RECF-002 |
| Failed | 0 | |
| Not done | 2 | DEV-001 (device size review), DEV-002 (activation motion per device) |
| Blocked | 0 | |

51 + 69 + 15 + 0 + 2 + 0 = 137.

**P0 rows:** 59. Of these, 25 are complete and 34 are tested. No P0 row is
partial, failed or blocked.

## 2. Outstanding items

| Kind | Number | Items |
|---|---|---|
| Technical issues | 6 | K1-04 (save-error snackbar covers RETRY for 4 s); K1-08 (per-frame rebuilds and blurs left in place); K1-11 (POWER CHARGE, Discovery Lab, World/Campaign Complete not re-run); K1-13 (`settleAttempt` ignores a rejected settle; unreached); K1-14 (win callouts cross the board for ~1.5 s); K1-15 (small cross-fade and outline notes) |
| Art issues | 3 | New Ohmi poses (handoff only); new world illustrations for 20 worlds (handoff only, G-19); the weak level-10 Living World step (K1-06) |
| Physical-device checks | 21 | Every box in `PHASE18F1_OWNER_TEST_CHECKLIST.md` §1–§10, including all FPS, heat, speaker and touch-feel judgements (K1-12) |

**Also open:**
- Design items from review pass 3 for the owner (QA §5): first-session
  event cards, Home's several progress systems, unclaimed Journey rewards,
  flat 3-star difficulty, banner jargon, replay payouts for the reset
  player, and the size of the booster hints. Each is a core-gameplay or
  economy decision (GDD §48).
- Tooling workarounds, not product issues: emulator capture breaks (K1-02,
  K1-09) and the validator's blind spot (K1-03).

## 3. Claims checked against the brief's prohibitions

**Ohmi and art:**
- No new character poses are claimed. The *relieved* emote is drawn on the
  approved poses (G-14).
- No world was given new illustrations. The Living World changes are
  overlays and lights (G-17, G-18). Nothing was upscaled, generated or
  replaced.

**Recordings:**
- Every recording is labelled emulator and automated.
- Damaged takes are kept, named FAIL and not used.
- Capture rates are reported as measured.
- Nothing was interpolated. The showcase repeats frames only.

**Performance:**
- No phone FPS is claimed.
- The emulator numbers are stated as emulator numbers.
- Approved effects were not removed to improve the measurements. The
  per-frame items stay open (K1-08).
- Gameplay is not capped at 30 FPS.

**Release build:**
- No QA, fixture or maintenance text is in the release (`apk_check`
  markers: none).
- Private reset is not a public feature.
- No ad provider and no credentials.

**Save:**
- Still v12.
- The v11 and v12 upgrades preserve state.
- A failed load is announced instead of silently starting a new player
  (G-28).
- No duplicate Journey or Option B payouts (tests, and upgrade scenario B
  on 0cf6eb2).

**Repository:**
- Owner files are untouched: `android/app/build.gradle.kts` is never
  staged, and `design-references/` holds only the new `phase18f1/`
  handoff.
- The 18F documents are unchanged.
- No push, no merge, no Phase 19.

**Owner's phone:**
- It was not used.
- The serial 97dc1f89 appears only in printed example commands.

## 4. Archives

**`build/evidence/phase18f1/SnapCircuit_18F1_Review.zip`** contains:
- the docs;
- verified screenshots;
- contact sheets and checkpoints;
- before/after comparisons;
- validator reports;
- scene manifests;
- the economy summary;
- upgrade evidence;
- the owner checklist.

It holds no videos and no APKs. `MANIFEST.txt` inside lists every file.

**`build/evidence/phase18f1/SnapCircuit_18F1_Art_Handoff.zip`** contains
the Ohmi and worlds briefs and references.

Both ZIPs were scanned for keystores, `.env` files, credentials, saves,
media and APKs, and for secret patterns. Nothing was found.
