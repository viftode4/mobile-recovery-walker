#!/bin/bash
# adb-checker probe: boot the docker-android emulator on a free GitHub runner,
# then read its state through adb only (no model judge). Prints key=value lines.
set -u
docker run -d --name emu --privileged --device /dev/kvm -p 5555:5555 -e DEVICE="Samsung Galaxy S10" budtmo/docker-android:emulator_13.0 >/dev/null
for i in $(seq 1 160); do
  b=$(docker exec emu adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')
  [ "$b" = "1" ] && break
  sleep 15
done
echo "boot=$b"
docker exec emu adb devices
echo "airplane_mode_on=$(docker exec emu adb shell settings get global airplane_mode_on | tr -d '\r')"
echo "packages=$(docker exec emu adb shell pm list packages | wc -l)"
docker exec emu adb shell "echo probe > /sdcard/probe.txt"
echo "sdcard_roundtrip=$(docker exec emu adb shell cat /sdcard/probe.txt | tr -d '\r')"
