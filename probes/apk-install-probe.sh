#!/bin/bash
# APK-install probe: boot the emulator on a free runner, fetch the D-GARA test app
# pinned by commit, install it through adb, and read back the package. No judge, no trial.
set -u
set +e  # ci-try runs bash -e; a not-yet-ready adb must not abort the probe
COMMIT=eba46e0cc06ba0228f35cb4aae7264844a93d7bb
curl -sL -o /tmp/adbsmarttest.apk "https://raw.githubusercontent.com/sen0609/D-GARA/$COMMIT/adbsmarttest.apk"
echo "apk_bytes=$(stat -c %s /tmp/adbsmarttest.apk)"
echo "apk_sha256=$(sha256sum /tmp/adbsmarttest.apk | cut -d' ' -f1)"
docker run -d --name emu --privileged --device /dev/kvm -p 5555:5555 -e DEVICE="Samsung Galaxy S10" budtmo/docker-android:emulator_13.0 >/dev/null
for i in $(seq 1 160); do
  b=$(docker exec emu adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)
  [ "$b" = "1" ] && break
  sleep 15
done
echo "boot=$b"
docker cp /tmp/adbsmarttest.apk emu:/tmp/app.apk
docker exec emu adb install -r /tmp/app.apk 2>&1 | tail -2
echo "installed=$(docker exec emu adb shell pm list packages | grep -c adbsmarttest)"
echo "pkg_line=$(docker exec emu adb shell pm list packages | grep adbsmarttest | tr -d '\r')"
