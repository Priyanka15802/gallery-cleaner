set -u
while true; do adb shell uiautomator dump /sdcard/screen.xml >/dev/null 2>&1; sleep 7; done &
p=$!
cd apps/engine_lab && flutter test integration_test/reader_test.dart -d emulator-5554
kill $p
exit 0
