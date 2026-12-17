#!/bin/bash
# Phase 18 final emulator QA: every scene, both themes where it matters,
# one at a time. Needs ONE running emulator (emulator-5554) and about
# 6 GB of free host RAM before it boots (the API 37 image forces a 4 GB
# guest). Build the two test APKs first, with no emulator running:
#   flutter build apk --profile -P snapTestId=true -t integration_test/phase18_qa_play_test.dart
#   cp build/app/outputs/flutter-apk/app-profile.apk build/qa_apk/qa_play.apk
#   flutter build apk --profile -P snapTestId=true -t integration_test/phase18_qa_progress_test.dart
#   cp build/app/outputs/flutter-apk/app-profile.apk build/qa_apk/qa_progress.apk
# Never point this at a physical phone.
set -u
R=$(dirname "$0")/phase18_emulator_qa.sh
for theme in light dark; do
  for s in nav victories failure; do bash "$R" play $s $theme || exit $?; done
done
for s in lives boosters; do bash "$R" play $s light || exit $?; done
for s in devices sectors crates; do bash "$R" progress $s light || exit $?; done
bash "$R" progress devices dark || exit $?
bash "$R" progress persist_a light            # ends with a host force-stop
bash "$R" progress persist_b light || exit $?
bash "$R" progress audio light || exit $?
bash "$R" progress soak light || exit $?
