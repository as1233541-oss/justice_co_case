#!/usr/bin/env bash
# Runs inside the Android emulator on GitHub Actions (see .github/workflows/release-evidence.yml).
# 1. installs the signed release APK and measures startup,
# 2. runs the integration test while the emulator screen is recorded.
# Every step may fail without stopping the others; the real result is written to the README.
set -uo pipefail
mkdir -p docs/demo

adb install -r build/app/outputs/flutter-apk/app-release.apk || { echo "APK install failed"; exit 1; }

dart tool/measure_startup.dart || echo "Startup measurement failed"

adb shell "screenrecord --time-limit 180 /sdcard/demo-run.mp4" &
RECORD_PID=$!
sleep 3

dart tool/run_integration_test.dart || echo "Integration test failed (result is recorded in the README)"

adb shell 'pkill -2 screenrecord' || adb shell 'killall -2 screenrecord' || true
sleep 3
wait "$RECORD_PID" || true
adb pull /sdcard/demo-run.mp4 docs/demo/demo-run.mp4 || echo "No recording was produced"
exit 0
