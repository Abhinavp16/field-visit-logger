#!/usr/bin/env bash
set -eu
flutter test integration_test/restart_test.dart -d emulator-5554
adb shell am force-stop com.example.field_visit_logger
(
  until adb shell pidof com.example.field_visit_logger >/dev/null; do sleep 1; done
  adb shell screenrecord --size 720x1280 --time-limit 80 /sdcard/demo.mp4
) &
recorder=$!
result=0
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/demo_test.dart -d emulator-5554 || result=$?
adb shell pkill -INT screenrecord || true
sleep 2
kill "$recorder" 2>/dev/null || true
adb pull /sdcard/demo.mp4 demo.mp4
exit "$result"
