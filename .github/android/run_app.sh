#!/bin/bash
# Install the test app on the running emulator and wait for its result.
set -u
adb logcat -c
adb install -r .github/android/kivent-test.apk || exit 1
adb shell monkey -p org.kivent.test -c android.intent.category.LAUNCHER 1

result=1
for _ in $(seq 60); do
  sleep 3
  adb logcat -d > logcat.txt
  if grep -q 'KIVENT-TEST: PASSED' logcat.txt; then result=0; break; fi
  if grep -qE 'KIVENT-TEST: FAILED|Fatal signal|FATAL EXCEPTION' logcat.txt; then break; fi
done
adb exec-out screencap -p > screenshot.png
adb logcat -d > logcat.txt

grep 'KIVENT-TEST' logcat.txt
if [ "$result" -ne 0 ]; then
  echo "The app did not pass. Relevant log lines:"
  grep -iE 'python|kivy|libc *:|DEBUG *:|AndroidRuntime' logcat.txt | tail -150
fi
exit "$result"
