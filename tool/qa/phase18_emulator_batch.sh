#!/bin/bash
# Runs "<apkset> <scene> <theme>" lines from a list file one at a time,
# cold-booting the single emulator every 5 scenes, and after an emulator
# GPU fault or a System UI "not responding" dialog (then retrying that
# scene once). Progress goes to build/qa_apk/batch.log.
set -u
cd "$(dirname "$0")/../.." || exit 9
S=emulator-5554
EMU=${ANDROID_SDK_ROOT:-/c/Users/codex/AppData/Local/Android/sdk}/emulator/emulator.exe
LOGB=build/qa_apk/batch.log
ready() { [ "$(timeout 10 adb -s $S shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; }
boot() {
  for try in 1 2 3; do
    adb -s $S emu kill >/dev/null 2>&1; sleep 25
    "$EMU" -avd Pixel_10_API_37 -no-snapshot -no-boot-anim -no-window -gpu host > build/qa_apk/emulator.log 2>&1 &
    for i in $(seq 1 100); do ready && break; sleep 3; done
    sleep 40
    if ready; then
      # Keep the display on for long scenes (the soak went dark), and
      # refuse a session whose System UI is already not responding.
      adb -s $S shell svc power stayon true
      adb -s $S shell settings put system screen_off_timeout 2147483647
      sleep 20
      if ! adb -s $S shell dumpsys window | grep -qi "Application Not Responding"; then
        echo "$(date +%T) emulator booted (try $try)" >> $LOGB; return 0
      fi
      echo "$(date +%T) System UI not responding after boot (try $try)" >> $LOGB
      continue
    fi
    echo "$(date +%T) emulator not ready after boot (try $try)" >> $LOGB
  done
  echo "$(date +%T) STOP: emulator will not boot" >> $LOGB; exit 4
}
n=0
boot
while read -r set scene theme <&3; do
  [ -z "$set" ] && continue
  if [ $n -gt 0 ] && [ $((n % 5)) -eq 0 ]; then boot; fi
  for attempt in 1 2; do
    echo "$(date +%T) run $set $scene $theme (attempt $attempt)" >> $LOGB
    bash tool/qa/phase18_emulator_qa.sh "$set" "$scene" "$theme" > "build/qa_apk/run_${scene}_${theme}.txt" 2>&1 < /dev/null
    rc=$?
    grep -E "^==|drive exit|ABORT" "build/qa_apk/run_${scene}_${theme}.txt" >> $LOGB
    if [ $rc -eq 3 ]; then echo "$(date +%T) STOP: host memory low" >> $LOGB; exit 3; fi
    if grep -q "EMULATOR GPU FAULT\|SYSTEM ANR DIALOG" "build/evidence/phase18_final_emulator_qa/logs/${scene}_${theme}.log.host" 2>/dev/null; then
      echo "$(date +%T) GPU fault or System UI ANR: cold boot" >> $LOGB; boot; continue
    fi
    break
  done
  n=$((n + 1))
done 3< "$1"
echo "$(date +%T) batch done" >> $LOGB
adb -s $S emu kill >/dev/null 2>&1
