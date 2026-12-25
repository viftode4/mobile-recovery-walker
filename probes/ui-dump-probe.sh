#!/bin/bash
# UI-dump probe: after the APK-install probe passes, boot the emulator again, launch the installed
# test app, dump its UI with uiautomator, and report whether the XML parses. No agent, no judge.
set -u
set +e
exec > >(tee /tmp/ui-probe.out) 2>&1
COMMIT=eba46e0cc06ba0228f35cb4aae7264844a93d7bb
curl -sL -o /tmp/adbsmarttest.apk "https://raw.githubusercontent.com/sen0609/D-GARA/$COMMIT/adbsmarttest.apk"
docker run -d --name emu --privileged --device /dev/kvm -e DEVICE="Samsung Galaxy S10" budtmo/docker-android:emulator_13.0 >/dev/null
for i in $(seq 1 160); do
  b=$(docker exec emu adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)
  [ "$b" = "1" ] && break
  sleep 15
done
echo "boot=$b"
docker cp /tmp/adbsmarttest.apk emu:/tmp/app.apk
docker exec emu adb install -r /tmp/app.apk 2>&1 | tail -1
docker exec emu adb shell monkey -p com.example.adbsmarttest -c android.intent.category.LAUNCHER 1 2>&1 | tail -1
sleep 5
docker exec emu adb shell uiautomator dump /sdcard/ui.xml 2>&1 | tail -1
docker exec emu adb pull /sdcard/ui.xml /tmp/ui.xml 2>&1 | tail -1
echo "ui_bytes=$(stat -c %s /tmp/ui.xml 2>/dev/null)"
echo "ui_sha256=$(sha256sum /tmp/ui.xml 2>/dev/null | cut -d' ' -f1)"
python3 -c "import xml.etree.ElementTree as E; r=E.parse('/tmp/ui.xml').getroot(); print('ui_parse=ok nodes=%d' % sum(1 for _ in r.iter()))" 2>&1 | tail -1
docker logs emu 2>&1 | tail -40 > /tmp/emu-tail.txt
echo "--- emu log tail ---"; cat /tmp/emu-tail.txt
mkdir -p results && cp /tmp/ui-probe.out results/ui-dump.txt && cp /tmp/emu-tail.txt results/emu-tail.txt
git add -f results && git -c user.name=slime -c user.email=slime@iftodo.ai commit -qm "Made by SLIME: ui-dump probe result" && git push -q -f origin HEAD:refs/heads/ui-dump-results && echo "pushed=ui-dump-results"
