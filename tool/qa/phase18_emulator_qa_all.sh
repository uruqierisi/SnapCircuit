#!/bin/bash
# Phase 18 final emulator QA: every scene, both themes where it matters,
# one at a time, through phase18_emulator_batch.sh (it boots the single
# emulator, cold-boots every 5 scenes and reruns a scene after an emulator
# GPU fault or a System UI ANR). Needs about 6 GB of free host RAM before
# the emulator boots (the API 37 image forces a 4 GB guest). Build the two
# test APKs first, with no emulator running:
#   flutter build apk --profile -P snapTestId=true -t integration_test/phase18_qa_play_test.dart
#   cp build/app/outputs/flutter-apk/app-profile.apk build/qa_apk/qa_play.apk
#   flutter build apk --profile -P snapTestId=true -t integration_test/phase18_qa_progress_test.dart
#   cp build/app/outputs/flutter-apk/app-profile.apk build/qa_apk/qa_progress.apk
# Never point this at a physical phone. persist_a ends with a host
# force-stop and persist_b must follow it on the same boot.
set -u
cd "$(dirname "$0")/../.." || exit 9
LIST=build/qa_apk/scenes_all.txt
cat > "$LIST" <<'SCENES'
play nav light
play victories light
play failure light
play lives light
play boosters light
play boosters_locked light
progress unlock10 light
progress unlock30 light
progress unlock100 light
progress unlock500 light
progress journey light
progress crates light
progress persist_a light
progress persist_b light
progress interrupt_a light
progress interrupt_b light
progress audio light
play nav dark
play victories dark
play failure dark
progress unlock30 dark
progress soak light
SCENES
bash tool/qa/phase18_emulator_batch.sh "$LIST"
