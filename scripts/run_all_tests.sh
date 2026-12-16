#!/usr/bin/env bash
# Quiz Arena auto-test script (Linux / macOS shell).
#
# Runs every test without human interaction and writes the results to log
# files under test_logs/<date_time>/:
#   1. flutter pub get and flutter analyze
#   2. unit and widget tests on this computer (API mocked, no internet needed)
#   3. builds the debug APK and installs it with adb
#   4. launches the app with adb and checks that it starts
#   5. runs the integration tests on the device while capturing logcat
#
# Usage:  scripts/run_all_tests.sh [-d DEVICE_ID] [--host-only]
#   -d DEVICE_ID   adb serial of the emulator or phone (default: first device)
#   --host-only    run only steps 1-2 (no device needed)

set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT" || exit 1

PACKAGE="com.example.quizlet"
APK="build/app/outputs/flutter-apk/app-debug.apk"
DEFINES=(--dart-define=TRIVIA_ENV=dev)
DEVICE="${ANDROID_SERIAL:-}"
HOST_ONLY=0

while [ $# -gt 0 ]; do
  case "$1" in
    -d|--device) DEVICE="$2"; shift 2 ;;
    --host-only) HOST_ONLY=1; shift ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "Unknown option: $1"; exit 2 ;;
  esac
done

STAMP="$(date +%Y%m%d_%H%M%S)"
LOG_DIR="$ROOT/test_logs/$STAMP"
mkdir -p "$LOG_DIR"
SUMMARY="$LOG_DIR/summary.log"
FAILED=0
RESULTS=()

log() { echo "[$(date +%H:%M:%S)] $*" | tee -a "$SUMMARY"; }

# run_step NAME LOGFILE COMMAND... : runs a command, saves its output to the
# log file and records PASS or FAIL.
run_step() {
  local name="$1" file="$2"
  shift 2
  log "START  $name  (log: ${file#"$ROOT"/})"
  "$@" >"$file" 2>&1
  local code=$?
  if [ $code -eq 0 ]; then
    RESULTS+=("PASS  $name")
    log "PASS   $name"
  else
    RESULTS+=("FAIL  $name (exit $code)")
    log "FAIL   $name (exit $code) - last lines:"
    tail -n 15 "$file" | sed 's/^/         /' | tee -a "$SUMMARY"
    FAILED=1
  fi
  return $code
}

# The final "+passed -failed" line that flutter test prints.
test_counts() {
  grep -aE '[0-9]{2}:[0-9]{2} \+[0-9]+' "$1" | tail -n 1 | sed 's/^/         /'
}

require() {
  if ! command -v "$1" >/dev/null 2>&1; then
    log "ERROR  '$1' was not found on PATH. $2"
    exit 1
  fi
}

log "Quiz Arena auto-test - logs in ${LOG_DIR#"$ROOT"/}"
require flutter "Install Flutter and add flutter/bin to PATH."
flutter --version >"$LOG_DIR/flutter_version.log" 2>&1

# 1. Dependencies and static analysis.
run_step "flutter pub get" "$LOG_DIR/01_pub_get.log" flutter pub get || {
  log "Cannot continue without packages."
  exit 1
}
run_step "flutter analyze" "$LOG_DIR/02_analyze.log" \
  flutter analyze --no-fatal-infos

# 2. Unit and widget tests on this computer.
run_step "unit and widget tests" "$LOG_DIR/03_unit_widget_tests.log" \
  flutter test test --reporter expanded "${DEFINES[@]}"
test_counts "$LOG_DIR/03_unit_widget_tests.log" | tee -a "$SUMMARY"

if [ "$HOST_ONLY" -eq 0 ]; then
  require adb "Install the Android SDK platform-tools and add them to PATH."
  adb start-server >/dev/null 2>&1

  # Pick the device and wait for it to finish booting.
  if [ -z "$DEVICE" ]; then
    DEVICE="$(adb devices | awk 'NR > 1 && $2 == "device" { print $1; exit }')"
  fi
  if [ -z "$DEVICE" ]; then
    log "FAIL   no Android device or emulator found (adb devices)."
    RESULTS+=("FAIL  device tests (no device)")
    FAILED=1
  else
    log "Device $DEVICE: $(adb -s "$DEVICE" shell getprop ro.product.model | tr -d '\r')," \
      "Android $(adb -s "$DEVICE" shell getprop ro.build.version.release | tr -d '\r')"
    for _ in $(seq 1 60); do
      [ "$(adb -s "$DEVICE" shell getprop sys.boot_completed | tr -d '\r')" = "1" ] && break
      sleep 2
    done
    adb -s "$DEVICE" shell input keyevent 82 >/dev/null 2>&1 # unlock screen

    # 3. Build and install the app with adb.
    run_step "build debug APK" "$LOG_DIR/04_build_apk.log" \
      flutter build apk --debug "${DEFINES[@]}"
    if [ -f "$APK" ]; then
      run_step "adb install" "$LOG_DIR/05_adb_install.log" \
        adb -s "$DEVICE" install -r -g "$APK"
    fi

    # 4. Launch the app and check that its process is running.
    launch_check() {
      adb -s "$DEVICE" shell am force-stop "$PACKAGE"
      adb -s "$DEVICE" shell monkey -p "$PACKAGE" \
        -c android.intent.category.LAUNCHER 1 || return 1
      sleep 8
      local pid
      pid="$(adb -s "$DEVICE" shell pidof "$PACKAGE" | tr -d '\r')"
      echo "pid: ${pid:-none}"
      [ -n "$pid" ]
    }
    run_step "app launches on device" "$LOG_DIR/06_app_launch.log" launch_check

    # 5. Integration tests, with the device log captured alongside.
    adb -s "$DEVICE" logcat -c
    adb -s "$DEVICE" logcat -v time >"$LOG_DIR/08_device_logcat.log" 2>&1 &
    LOGCAT_PID=$!
    run_step "integration tests" "$LOG_DIR/07_integration_tests.log" \
      flutter test integration_test -d "$DEVICE" --reporter expanded "${DEFINES[@]}"
    test_counts "$LOG_DIR/07_integration_tests.log" | tee -a "$SUMMARY"
    kill "$LOGCAT_PID" >/dev/null 2>&1
  fi
fi

log "---------------- SUMMARY ----------------"
for line in "${RESULTS[@]}"; do log "$line"; done
if [ $FAILED -eq 0 ]; then
  log "ALL STEPS PASSED"
else
  log "SOME STEPS FAILED - see the logs above"
fi
exit $FAILED
