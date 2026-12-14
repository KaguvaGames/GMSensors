#!/bin/bash
# Runs the Autotest APK on the Android emulator (Mac mini) with KNOWN sensor values, to check units, axes and signs:
#     bash sn_emu_android.sh <apk> [seconds]
# Expected SAMPLE lines (device held upright in its natural orientation unless the values say otherwise):
#   Accelerometer 1 / 9 / 3.5, Gyroscope 0.1 / 0.2 / 0.3, Magnetometer 10 / 20 / -30 (device axes; the first samples
#   are in screen axes, so a landscape display turns x and y), Pressure 1000, Proximity 0 cm and near = 1, Light 123.
# Takes the emulator's lock like ~/tools/emu_run.sh, and puts the old values back at the end.
export ANDROID_HOME=~/Library/Android/sdk
A="$ANDROID_HOME/platform-tools/adb -s emulator-5554"; P=com.kaguva.gmsensors; L=~/emu/.lock; O=~/emu/$P-values
for i in $(seq 1 360); do
    mkdir $L 2>/dev/null && { echo $$ > $L/pid; break; }
    P0=$(cat $L/pid 2>/dev/null); [ -n "$P0" ] && ! kill -0 $P0 2>/dev/null && rm -rf $L; sleep 5
done
[ "$(cat $L/pid 2>/dev/null)" = $$ ] || { echo "emulator busy"; exit 9; }
SENSORS="acceleration gyroscope magnetic-field pressure proximity light"
OLD=""
restore() {
    while read -r n v; do [ -n "$n" ] && $A emu sensor set "$n" "$v" </dev/null >/dev/null; done <<< "$OLD"
    $A shell am force-stop $P </dev/null; $A uninstall $P </dev/null >/dev/null 2>&1; rm -rf $L
}
trap restore EXIT
bash ~/tools/emu_start.sh </dev/null >/dev/null 2>&1
rm -rf "$O"; mkdir -p "$O"
for s in $SENSORS; do v=$($A emu sensor get $s </dev/null | tr -d '\r' | sed -n 's/.* = //p'); [ -n "$v" ] && OLD="$OLD$s $v"$'\n'; done
echo "old values:"; echo "$OLD"
set_s() { $A emu sensor set "$1" "$2" </dev/null | tr -d '\r' | sed "s/^/$1: /"; }
set_s acceleration 1:9:3.5; set_s gyroscope 0.1:0.2:0.3; set_s magnetic-field 10:20:-30
set_s pressure 1000; set_s proximity 0; set_s light 123
$A uninstall $P </dev/null >/dev/null 2>&1; $A install -r -g "$1" </dev/null 2>&1 | tail -1
$A logcat -c </dev/null
$A shell monkey -p $P -c android.intent.category.LAUNCHER 1 </dev/null >/dev/null 2>&1
E=$(( $(date +%s) + ${2:-90} ))
while [ $(date +%s) -lt $E ]; do sleep 3; $A logcat -d </dev/null > "$O/log.txt"; grep -q "GMSN: RESULT" "$O/log.txt" && break; done
grep -oE "GMSN: (FAIL|SKIP|SAMPLE|RESULT|rate|INFO display).*" "$O/log.txt"
grep -E "FATAL|AndroidRuntime: " "$O/log.txt" | head -5
