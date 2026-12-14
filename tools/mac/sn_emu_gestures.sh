#!/bin/bash
# The gesture pages of the demo against the Android emulator's own sensors (nothing simulated inside the game):
#     bash sn_emu_gestures.sh <Autotest apk>
# Waits for the autotest, goes back to the menu and opens each page, changes the emulator's sensor as a hand would, and
# takes screenshots (~/emu/com.kaguva.gmsensors-gestures). The game logs every event it gets ("GMSN: GESTURE ...").
export ANDROID_HOME=~/Library/Android/sdk
A="$ANDROID_HOME/platform-tools/adb -s emulator-5554"; P=com.kaguva.gmsensors; L=~/emu/.lock; O=~/emu/$P-gestures
for i in $(seq 1 360); do
    mkdir $L 2>/dev/null && { echo $$ > $L/pid; break; }
    P0=$(cat $L/pid 2>/dev/null); [ -n "$P0" ] && ! kill -0 $P0 2>/dev/null && rm -rf $L; sleep 5
done
[ "$(cat $L/pid 2>/dev/null)" = $$ ] || { echo "emulator busy"; exit 9; }
SENSORS="acceleration proximity light"; OLD=""
restore() {
    while read -r n v; do [ -n "$n" ] && $A emu sensor set "$n" "$v" </dev/null >/dev/null; done <<< "$OLD"
    $A shell am force-stop $P </dev/null; $A uninstall $P </dev/null >/dev/null 2>&1; rm -rf $L
}
trap restore EXIT
bash ~/tools/emu_start.sh </dev/null >/dev/null 2>&1
rm -rf "$O"; mkdir -p "$O"
for s in $SENSORS; do v=$($A emu sensor get $s </dev/null | tr -d '\r' | sed -n 's/.* = //p'); [ -n "$v" ] && OLD="$OLD$s $v"$'\n'; done
sset() { $A emu sensor set "$1" "$2" </dev/null >/dev/null; }
shot() { $A exec-out screencap -p </dev/null > "$O/$1.png"; }
tap() { $A shell input swipe $1 $2 $1 $2 180 </dev/null; sleep 1.5; }     # a plain "input tap" is too short for a game
sset acceleration 0:0:9.81; sset proximity 1; sset light 300
$A uninstall $P </dev/null >/dev/null 2>&1; $A install -r -g "$1" </dev/null 2>&1 | tail -1
$A logcat -c </dev/null
$A shell monkey -p $P -c android.intent.category.LAUNCHER 1 </dev/null >/dev/null 2>&1
for i in $(seq 1 40); do sleep 3; $A logcat -d </dev/null | grep -q "GMSN: RESULT" && break; done
shot tests
# the points to tap come from the first screenshot: BACK, then the four buttons of the menu
BACK=${BACK:-}; [ -n "$BACK" ] || exit 0
tap $BACK; shot menu
[ -n "${TAP:-}" ] || exit 0
echo "-- back tap (a screen touch must not count)"; tap $TAP; sleep 1; tap 500 800; tap 520 820; shot tap
tap $TRYIT; sleep 2.5; shot tap_try; tap $BACK
echo "-- wave"; tap $WAVE; sleep 1
sset proximity 0; sleep 0.25; sset proximity 1; sleep 1; shot wave
sset proximity 0; sleep 3; sset proximity 1; sleep 1; tap $BACK                    # held there: not a wave
echo "-- cover"; tap $COVER; sleep 2
sset light 2; sleep 2; shot cover; sset light 300; sleep 2; tap $BACK
echo "-- tilt"; tap $LEAN; sleep 2
sset acceleration 0:5:8.44; sleep 1.5; shot lean; sset acceleration 0:0:9.81; sleep 1.5      # top up: toward the player
sset acceleration 0:-4:8.96; sleep 1.5; sset acceleration 0:0:9.81; sleep 1.5                 # away
sset acceleration 5:0:8.44; sleep 2; sset acceleration 0:0:9.81; sleep 1.5                    # the display may turn too
shot end
$A logcat -d </dev/null > "$O/log.txt"
grep -oE "GMSN: (RESULT|GESTURE ).*" "$O/log.txt"
