#!/bin/bash
# Phase 18 emulator QA runner. Usage: qa_run.sh <play|progress> <scene> <light|dark>
# One emulator (emulator-5554), explicit serial on every adb call, the
# isolated test app id (D-057). Nothing here touches a physical device.
set -u
S=emulator-5554
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
cd "$ROOT" || exit 9
export MSYS_NO_PATHCONV=1
APKSET=$1; SCENE=$2; THEME=$3
APK=build/qa_apk/qa_$APKSET.apk
E=build/evidence/phase18_final_emulator_qa
TAG=${SCENE}_${THEME}
LOG=$E/logs/$TAG.log
PKG=com.elevateurbox.snapcircuit.test
STOP=build/qa_apk/stop_$TAG
mkdir -p $E/logs $E/screenshots/$THEME $E/recordings/raw $E/perf
rm -f "$STOP"

free=$(powershell -NoProfile -c "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)" | tr -d '\r')
echo "host free MB before $TAG: $free" | tee -a $E/perf/host_memory.txt
if [ "$free" -lt 800 ]; then echo "ABORT: host memory critically low ($free MB)"; exit 3; fi
[ "$(adb -s $S shell getprop sys.boot_completed | tr -d '\r')" = "1" ] || { echo "ABORT: emulator not ready"; exit 4; }

adb -s $S install -r "$APK" >/dev/null || { echo "ABORT: install failed"; exit 5; }
adb -s $S shell mkdir -p /sdcard/qa
adb -s $S shell setprop debug.snapqa.scene "$SCENE:$THEME"
adb -s $S shell rm -f "/sdcard/qa/${TAG}_*.mp4"
adb -s $S logcat -c
adb -s $S logcat -b crash -c
: > "$LOG.host"

# Recording: chained segments (screenrecord stops at 180 s).
(
  i=0
  while [ ! -f "$STOP" ]; do
    i=$((i + 1))
    adb -s $S shell screenrecord --size 720x1616 --bit-rate 6000000 --time-limit 170 "/sdcard/qa/${TAG}_$i.mp4"
  done
) &
RECPID=$!

# App memory, every 15 s.
(
  echo "elapsed_s,total_pss_kb,host_free_mb" > $E/perf/${TAG}_memory.csv
  t0=$(date +%s)
  while [ ! -f "$STOP" ]; do
    pss=$(adb -s $S shell dumpsys meminfo $PKG 2>/dev/null | tr -d '\r' | awk '/TOTAL PSS:/{print $3; exit} /^ *TOTAL /{print $2; exit}')
    hf=$(powershell -NoProfile -c "[math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB)" | tr -d '\r')
    echo "$(( $(date +%s) - t0 )),${pss:-},$hf" >> $E/perf/${TAG}_memory.csv
    if [ -n "$hf" ] && [ "$hf" -lt 300 ]; then echo "LOW HOST MEMORY $hf MB" >> $E/perf/host_memory.txt; fi
    # The emulator's GPU can fail (Impeller: max texture 0 x 0, raster
    # abort). That is an emulator fault: end the run, cold-boot, rerun.
    if adb -s $S logcat -d -b crash 2>/dev/null | grep -q "bad_alloc"; then
      echo "EMULATOR GPU FAULT (raster bad_alloc) at $(date +%T)" | tee -a "$LOG.host"
      powershell -NoProfile -c "Get-CimInstance Win32_Process | ? { \$_.CommandLine -match 'flutter_tools.snapshot.*drive' } | % { Stop-Process -Id \$_.ProcessId -Force }" >/dev/null 2>&1
      break
    fi
    # A system "not responding" dialog covers the recording (the checks
    # still run): flag it so the batch reruns the scene on a fresh boot.
    if adb -s $S shell dumpsys window 2>/dev/null | grep -qi "Application Not Responding"; then
      grep -q "SYSTEM ANR DIALOG" "$LOG.host" 2>/dev/null ||
        echo "SYSTEM ANR DIALOG on screen at $(date +%T)" | tee -a "$LOG.host"
    fi
    sleep 15
  done
) &
MEMPID=$!

: > "$LOG"
# Markers from the test: screenshots, lifecycle, force-stop.
# Polls the log (no `tail -F`: its pipeline outlived the run on Windows
# and kept polling adb after the scene ended). Ends with the stop file.
on_line() {
  local line=$1
    case "$line" in
      *"SCENE shot "*)
        name=${line##*SCENE shot }; name=$(echo "$name" | tr -d '\r ')
        adb -s $S exec-out screencap -p > "$E/screenshots/$THEME/${name}.png"
        ;;
      *"SCENE background now"*)
        sleep 2
        adb -s $S shell input keyevent KEYCODE_HOME
        sleep 6
        adb -s $S exec-out screencap -p > "$E/screenshots/$THEME/lifecycle_launcher.png"
        adb -s $S shell am start -n $PKG/com.elevateurbox.snapcircuit.MainActivity >/dev/null
        echo "HOST backgrounded and reopened at $(date +%T)" >> "$LOG.host"
        ;;
      *"SCENE ready for force-stop"*)
        sleep 3
        adb -s $S shell am force-stop $PKG
        echo "HOST force-stopped at $(date +%T)" >> "$LOG.host"
        ;;
    esac
}
(
  seen=0
  while [ ! -f "$STOP" ]; do
    total=$(wc -l < "$LOG")
    if [ "$total" -gt "$seen" ]; then
      while IFS= read -r line; do on_line "$line"; done \
        < <(sed -n "$((seen + 1)),${total}p" "$LOG")
      seen=$total
    fi
    sleep 0.3
  done
) &
WATCHPID=$!

start=$(date +%s)
timeout 2400 flutter drive --profile --use-application-binary "$APK" -P snapTestId=true \
  --keep-app-running -d $S --driver=test_driver/integration_test.dart \
  --target=integration_test/phase18_qa_${APKSET}_test.dart >> "$LOG" 2>&1
rc=$?
echo "drive exit $rc after $(( $(date +%s) - start )) s" | tee -a "$LOG.host"

touch "$STOP"
adb -s $S shell pkill -INT screenrecord
wait $RECPID 2>/dev/null
wait $WATCHPID 2>/dev/null
wait $MEMPID 2>/dev/null

adb -s $S logcat -d -b crash > $E/logs/${TAG}_crash.txt
adb -s $S logcat -d | grep -E "E/flutter|FATAL|ANR in|Exception" > $E/logs/${TAG}_errors.txt
rm -f build/qa_apk/parts_$TAG.txt
for f in $(adb -s $S shell ls "/sdcard/qa/" | tr -d '\r' | grep "^${TAG}_.*mp4" | sort -t_ -k3 -n); do
  adb -s $S pull "/sdcard/qa/$f" "$E/recordings/raw/$f" >/dev/null 2>&1
  echo "file '$(cygpath -m "$(pwd)/$E/recordings/raw/$f")'" >> build/qa_apk/parts_$TAG.txt
done
if [ -f build/qa_apk/parts_$TAG.txt ]; then
  ffmpeg -v error -y -f concat -safe 0 -i build/qa_apk/parts_$TAG.txt -c copy "$E/recordings/raw/${TAG}.mp4"
fi
grep -hE "QA (PASS|FAIL|NOTE)" "$LOG" | sed 's/^.*\(QA [A-Z]*\)/\1/' | sort -u > $E/logs/${TAG}_qa.txt
echo "== $TAG: $(grep -c 'QA PASS' $E/logs/${TAG}_qa.txt) pass, $(grep -c 'QA FAIL' $E/logs/${TAG}_qa.txt) fail, $(grep -c 'QA NOTE' $E/logs/${TAG}_qa.txt) notes; crash lines $(grep -vc '^-' $E/logs/${TAG}_crash.txt)"
grep -E "QA FAIL" $E/logs/${TAG}_qa.txt
grep -E "All tests passed|Some tests failed|EXCEPTION CAUGHT|Test failed" "$LOG" | head -5
exit $rc
