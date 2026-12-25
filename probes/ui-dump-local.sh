#!/bin/bash
# Local UI-dump probe (no git push): same steps as ui-dump-probe.sh, run on this machine.
# Adds a retry loop for uiautomator dump, because the CI run failed with
# "null root node returned by UiTestAutomationBridge" after a 5 s wait.
set -u
OUT=/tmp/ui-local
COMMIT=eba46e0cc06ba0228f35cb4aae7264844a93d7bb
curl -sL -o $OUT/adbsmarttest.apk "https://raw.githubusercontent.com/sen0609/D-GARA/$COMMIT/adbsmarttest.apk"
docker rm -f emu-local >/dev/null 2>&1
docker run -d --name emu-local --privileged --device /dev/kvm -e DEVICE="Samsung Galaxy S10" budtmo/docker-android:emulator_13.0 >/dev/null
for i in $(seq 1 160); do
  b=$(docker exec emu-local adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)
  [ "$b" = "1" ] && break
  sleep 15
done
echo "boot=$b at $(date -u +%H:%M:%S)"
docker cp $OUT/adbsmarttest.apk emu-local:/tmp/app.apk
docker exec emu-local adb install -r /tmp/app.apk 2>&1 | tail -1
docker exec emu-local adb shell monkey -p com.example.adbsmarttest -c android.intent.category.LAUNCHER 1 2>&1 | tail -1
ok=0
for t in $(seq 1 12); do
  sleep 10
  r=$(docker exec emu-local adb shell uiautomator dump /sdcard/ui.xml 2>&1 | tail -1)
  echo "try=$t dump=$r"
  if echo "$r" | grep -q "dumped to"; then ok=1; break; fi
done
docker exec emu-local adb pull /sdcard/ui.xml $OUT/ui.xml 2>&1 | tail -1
echo "ui_bytes=$(stat -c %s $OUT/ui.xml 2>/dev/null)"
python3 -I -c "import xml.etree.ElementTree as E,sys; r=E.parse(sys.argv[1]).getroot(); print('ui_parse=ok nodes=%d' % sum(1 for _ in r.iter()))" $OUT/ui.xml 2>&1 | tail -1
docker logs emu-local 2>&1 | tail -40 > $OUT/emu-tail.txt
echo "--- emu log tail ---"; tail -5 $OUT/emu-tail.txt
echo "done at $(date -u +%H:%M:%S)"
