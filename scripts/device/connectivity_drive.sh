#!/usr/bin/env bash
# Runs integration_test/connectivity_test.dart on an EMULATOR and switches
# its network when the test asks (P67: markers in the drive output).
# Uses the isolated test id and keeps the base app (D-057). Always
# restores Wi-Fi, mobile data and airplane mode on exit.
# Usage: scripts/device/connectivity_drive.sh <device-id> <adb-path>
set -u
DEVICE="$1"
ADB="$2"
LOG="build/evidence/phase12_connectivity/connectivity_drive.log"
mkdir -p "$(dirname "$LOG")"
: > "$LOG"
export MSYS_NO_PATHCONV=1

sh_adb() { "$ADB" -s "$DEVICE" shell "$@"; }
restore() {
  sh_adb cmd connectivity airplane-mode disable
  sh_adb svc wifi enable
  sh_adb svc data enable
}
trap restore EXIT

flutter drive -P snapTestId=true --keep-app-running -d "$DEVICE" \
  --driver=test_driver/integration_test.dart \
  --target=integration_test/connectivity_test.dart > "$LOG" 2>&1 &
DRIVE=$!

handled=""
while kill -0 "$DRIVE" 2>/dev/null; do
  for step in $(grep -o 'P67:[A-Z_]*' "$LOG" | sed 's/P67://'); do
    case " $handled " in *" $step "*) continue ;; esac
    handled="$handled $step"
    echo "host: $step"
    case "$step" in
      WIFI_OFF) sh_adb svc wifi disable ;;
      WIFI_ON) sh_adb svc wifi enable ;;
      ALL_OFF) sh_adb svc wifi disable; sh_adb svc data disable ;;
      ALL_ON) sh_adb svc wifi enable; sh_adb svc data enable ;;
      AIRPLANE_ON) sh_adb cmd connectivity airplane-mode enable ;;
      AIRPLANE_OFF) sh_adb cmd connectivity airplane-mode disable ;;
    esac
  done
  sleep 1
done
wait "$DRIVE"
STATUS=$?
grep -E "All tests passed|Some tests failed|screenshot:|Expected|Actual" "$LOG"
exit "$STATUS"
