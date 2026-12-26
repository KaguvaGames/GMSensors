# GMSensors

Device motion and environment sensors for GameMaker: accelerometer, gyroscope, magnetometer, gravity, linear
acceleration, attitude (quaternion + azimuth / pitch / roll), air pressure, proximity, ambient light, step counter and
step detector. One API on every platform, with the same units and the same axes.

| Platform | Source | Autotest (2026-12-13, version 1.1.0) |
|---|---|---|
| Android | `SensorManager` (Java, `AndroidSource/Java/GMSensors.java`) | **315 passed** on the Android 15 emulator; **309 passed** on a Pixel 9 (Android 17, 2026-12-22) |
| iOS (15 or later) | CoreMotion: `CMMotionManager`, `CMAltimeter`, `CMPedometer`; `UIDevice` proximity | **253 passed**, 2 skipped in the iOS 27 simulator (it has no sensors). Version 1.1.0: **296 passed** on an iPhone 13 (iOS 27.2.1) |
| HTML5 | `DeviceMotionEvent`, `DeviceOrientationEvent` (+ the iOS Safari prompt), Generic Sensor API | **296 passed** in headless Edge with emulated sensors |
| Windows | `Windows.Devices.Sensors`: accelerometer, gyroscope and light, where the PC has them | **277 passed** on a Lenovo laptop with an accelerometer and a light sensor |
| macOS | none: Macs give apps no motion or light sensor | **254 passed**, 2 skipped |
| Linux | none | not built yet |

It also turns the raw samples into ready-made [gestures](#gestures): knocks on the back of the phone, a hand waved over
it, a covered light sensor, and tilts of a phone or laptop.

## When to use it

**A good choice for:**

- Compass, gyroscope, steps, air pressure or light in a phone game, with the same units and directions everywhere.
- Special moves such as knocks on the back of the phone or a hand waved over it.

**Better with something else:**

- Simple tilt control on a phone: GameMaker's own device_get_tilt_x and device_get_tilt_y are enough.
- Steps walked while the game was closed: use GMHealth, which reads them from Apple Health or Health Connect.
- Games for Macs and Linux computers: they give no sensors here, so use the mouse, or GMSDLGamepad for a controller's gyro.

## Quick start

```gml
// Create
sensors_start(SensorType.Gravity, SensorsRate.Game);           // 50 samples a second; read it each step

// Step: tilt a ball. Screen axes (the default) follow the screen's rotation, so this works in portrait and landscape.
var _gx = sensors_get_value(SensorType.Gravity, SensorsAxis.X);
var _gy = sensors_get_value(SensorType.Gravity, SensorsAxis.Y);
hspeed += -_gx * 0.2;    // tilt right: gravity's x goes negative
vspeed +=  _gy * 0.2;    // tilt the top away: gravity's y goes negative

// Clean Up
sensors_stop(SensorType.Gravity);
```

Every sample through a callback instead (it runs on the game thread at the start of the next frame):

```gml
compass = { heading: 0 };
sensors_start(SensorType.Attitude, SensorsRate.UI, method(compass, function(_r)
{
    if (_r.error != SensorsError.Ok) { show_debug_message("attitude stopped: " + sensors_last_error()); exit; }
    heading = _r.azimuth;                       // 0 = north, clockwise, degrees
}));
```

Bind callbacks to a **struct** (`method(struct, fn)`), not to an instance: a sample queued just before
`sensors_stop` can still arrive on the next frame, and a destroyed instance would make it fail.

Step counting and (on iOS) pressure need a permission first:

```gml
sensors_request_permission(SensorType.StepCounter, function(_p)
{
    if (_p.granted) sensors_start(SensorType.StepCounter, 0, function(_r) { steps = _r.x; });
    else show_debug_message("no steps: " + _p.message);
});
```

## Units and axes

The same everywhere:

| Sensor | Fields |
|---|---|
| `Accelerometer` | x, y, z: acceleration including gravity, m/s² (lying flat, screen up: z = +9.81) |
| `Gyroscope` | x, y, z: rotation speed around each axis, rad/s, counter-clockwise positive |
| `Magnetometer` | x, y, z: magnetic field, µT (calibrated); `accuracy` says when the compass needs a figure-8 wave |
| `Gravity` | x, y, z: gravity alone, m/s² |
| `LinearAcceleration` | x, y, z: acceleration without gravity, m/s² |
| `Attitude` | x, y, z, w: quaternion, device → world (x east, y north, z up); `azimuth` 0..360 (0 = north, clockwise), `pitch` -90..90, `roll` -180..180, degrees |
| `Pressure` | x: hPa; y: altitude change since `sensors_start`, metres |
| `Proximity` | x: cm (near/far sensors and iOS: 0 near, 5 far); y: 1 near, 0 far |
| `Light` | x: lux |
| `StepCounter` | x: steps since `sensors_start`; y: distance in metres (iOS only, else 0) |
| `StepDetector` | one sample per step (iOS: per pedometer update); x: steps since `sensors_start` |

Axes follow Android's convention on every platform: x to the right of the screen, y to its top, z out of the screen
towards the player. iOS reports acceleration in g with the opposite sign; GMSensors converts it.

- `sensors_set_axes(SensorsAxes.Screen)` (default): x / y (and the attitude) follow the screen as the game is drawn,
  so "tilt right" means the same in portrait and landscape. `SensorsAxes.Device`: the hardware's own axes.
- `sensors_set_screen_rotation(degrees)`: 0 / 90 / 180 / 270 counter-clockwise from the device's natural
  orientation; `-1` (default) follows the display. Set it when a browser can't tell.

Every reading carries `type`, `error`, `accuracy` (`SensorsAccuracy`), `timestamp` (seconds, monotonic; compare
readings, the zero point differs between platforms) and `count` (samples since `sensors_start`; 0 = none yet).

## API

| Function | Returns |
|---|---|
| `sensors_is_available(type)` | bool |
| `sensors_get_info(type)` | `SensorsInfo`: `available`, `name`, `vendor`, `source` (`"SensorManager"`, `"CoreMotion"`, `"CMAltimeter"`, `"CMPedometer"`, `"UIDevice"`, `"DeviceMotionEvent"`, `"DeviceOrientationEvent"`, `"Generic Sensor API"`), `max_range`, `resolution`, `max_rate` (Hz), `power` (mA), `permission` |
| `sensors_get_permission(type)` | `SensorsPermission`: `Granted` (also when none is needed), `Denied`, `NotDetermined`, `Restricted`, `Unavailable` |
| `sensors_request_permission(type, callback)` | `SensorsError`; `callback(SensorsPermissionResult)` runs exactly once: `granted`, `status`, `error`, `message` |
| `sensors_start(type, rate_hz, [callback])` | `SensorsError`. `rate_hz` is a `SensorsRate` (`Fastest` 0, `Normal` 5, `UI` 16, `Game` 50, `High` 100) or any number; starting a running sensor changes its rate and replaces its callback. On failure the callback also gets one reading with the error |
| `sensors_stop(type)`, `sensors_stop_all()` | `Ok` / `NotRunning`; drops the callback, the last reading stays readable |
| `sensors_is_running(type)`, `sensors_get_rate(type)` | bool; samples delivered in the last second |
| `sensors_get(type)` | `SensorsReading`, the latest sample |
| `sensors_get_value(type, axis)` | one field (`SensorsAxis.X` ... `Count`) without making a struct: cheap enough for every step |
| `sensors_set_axes(axes)`, `sensors_get_axes()`, `sensors_set_screen_rotation(deg)`, `sensors_get_screen_rotation()` | see above |
| `sensors_last_error()`, `sensors_get_version()` | text |
| `sensors_shutdown()` | stops everything and drops every callback (also runs at game end) |

`SensorsError`: `Ok`, `NotAvailable`, `InvalidArgument`, `PermissionDenied`, `PermissionNeeded`, `NotRunning`,
`Busy` (a permission request for it is already waiting), `Failed`, `NoActivity` (Android: no activity yet).

## Gestures

Inputs that need no extra device. Each runs its own sensor and calls back once per event:

```gml
tap = { shots: 0 };
sensors_gesture_start(SensorsGesture.BackTap, 0.5, -1, method(tap, function(_e)
{
    if (_e.error != SensorsError.Ok) { show_debug_message("no back tap here: " + sensors_last_error()); return; }
    shots += _e.count;                          // 1, 2 or 3 knocks
}));
```

| Gesture | Event | Sensor |
|---|---|---|
| `BackTap` | `count` 1, 2 or 3 knocks on the back; `value` the strongest push, m/s² | accelerometer |
| `Wave` | a hand passed over the proximity sensor; `value` seconds it was near | proximity |
| `Cover` | `active` true: light sensor covered, false: uncovered; `value` the share of the usual light left | light |
| `Tilt` | `active` true with `direction` (`Left`, `Right`, `Away`, `Toward`), false: level again; `value` degrees | accelerometer |

| Function | |
|---|---|
| `sensors_gesture_start(gesture, sensitivity, cooldown, callback)` | `sensitivity` 0 (hard to trigger) to 1 (easy), 0.5 is the usual; `cooldown` seconds without a new event, -1 = default (0.3, Cover 0.5). Starting again changes the settings. On failure the callback gets one event with the `error` |
| `sensors_gesture_stop(gesture)`, `sensors_gesture_is_running(gesture)` | `sensors_stop_all` and `sensors_shutdown` stop gestures too |
| `sensors_gesture_is_available(gesture)` | false where the sensor is missing; starting it then returns `NotAvailable` |
| `sensors_gesture_recenter()` | Tilt: the way the device is held now is level |
| `sensors_gesture_touch()` | BackTap: the screen was touched. Android, iOS and HTML5 tell it by themselves |
| `sensors_gesture_simulate(on)`, `sensors_gesture_feed(gesture, time, x, y, z)` | tests: gestures take your samples instead of the sensor's. Wave: x = 1 near, 0 far; Cover: x = lux |

Where each one works:

| | Android | iOS | HTML5 | Windows | macOS, Linux |
|---|---|---|---|---|---|
| BackTap | yes | yes | phones | only with an accelerometer of 50 samples a second or more (many laptops stop at 25 or less) | no |
| Wave | with a proximity sensor | iPhones | no | no | no |
| Cover | with a light sensor | no: iOS gives apps no light sensor | only browsers with the Generic Sensor API | with a light sensor | no |
| Tilt | yes | yes | phones | with an accelerometer | no |

Good to know:

- **BackTap waits 0.4 s after the last knock** to know whether another follows, so it suits reloads, menus and
  specials, not split-second actions. Screen touches block it for 0.3 s. Walking, running, shaking, drumming and knocks
  on the phone's side don't count in our made-up series. A thick case softens knocks: offer the sensitivity as a setting.
- **Browsers** send 60 samples a second, so a soft knock can fall between two of them: use sensitivity 0.7 or more there.
- **Wave on iPhone** switches the screen off while the hand is near (iOS does it, as in a phone call).
- **Cover** compares with the usual light, so it works in bright and dim rooms. Switching the room's light off looks the
  same as a covered sensor. In a nearly dark room nothing happens.
- **Tilt** takes the way the device is held at the start as level. `SensorsAxes` applies: with the default, left is left
  in portrait and landscape. If the game lets the display turn, leaning far to a side can turn it and change the direction
  halfway: lock the orientation in games that use Tilt.
- **Windows laptops:** mostly convertibles and tablets have an accelerometer; ordinary laptops often have none, and some
  put it in the screen half. Windows may turn the display when the device is tilted far.
- **Macs:** Apple offers no public way to read motion, the lid's angle or the ambient light, so every gesture is
  `NotAvailable`. (Programs that do it read undocumented hardware, some of it only as administrator; GMSensors doesn't.)

The detection is one source, `source/src/shared/gestures.core`. `tools/gen_gestures.py` turns it into C++, Java and
JavaScript, so the same samples give the same events everywhere (the autotest compares a checksum).

## Permissions

| | Android | iOS | HTML5 |
|---|---|---|---|
| Motion sensors | none | none | Safari on iOS 13+: "Motion & Orientation Access", asked during a tap |
| Steps | "Physical activity" (Android 10+, `ACTIVITY_RECOGNITION`) | "Motion & Fitness" | not available |
| Pressure | none | "Motion & Fitness" | not available |

- The extension adds `ACTIVITY_RECOGNITION` and `HIGH_SAMPLING_RATE_SENSORS` (above 200 Hz on Android 12+) to the
  Android manifest, and `NSMotionUsageDescription` to the iOS Info.plist: set its text in the extension's options
  (`MotionUsageDescription`). Apple rejects apps whose text doesn't say why.
- iOS asks once. After a "no", `sensors_request_permission` reports `Denied` at once; only the Settings app can
  change it, so tell the player where.
- HTML5 on iOS: browsers show the prompt only inside a tap, so `sensors_request_permission` waits for the player's
  next tap / click / key and then calls back. Call it from a "Use tilt controls" button. Desktop browsers and
  Android need no prompt.

## Platform notes

- **Android:** sensors stop while the game is paused (in the background) and start again when it resumes. Rates are
  a hint to `SensorManager`; GMSensors drops extra samples to stay near the rate you ask for. `StepCounter` reports
  only when the count changes and may batch a few seconds. Without a rotation-vector sensor, `Attitude` uses the game
  rotation vector (no compass, `accuracy` Low, heading relative).
- **iOS:** `Light` is not available (no public API). Turning `Proximity` on makes iOS switch the screen off while
  something is near, as in a phone call. Gyroscope, gravity, linear acceleration, magnetometer and attitude share one
  CoreMotion stream that runs at the fastest rate any of them asked for (100 Hz at most). The simulator has no motion
  hardware: every sensor reports `NotAvailable` there.
- **HTML5:** needs **https** (or localhost). Gyroscope / gravity / linear acceleration come from `devicemotion`,
  attitude from `deviceorientation(absolute)`; the magnetometer and light only where the browser has the Generic
  Sensor API (Chrome on Android with a flag). Some desktop browsers send motion events that are always empty:
  GMSensors watches for that and then reports `NotAvailable`. Browsers fire orientation only when it changes, so a
  device lying still may deliver one attitude sample and a rate of 0.
- **Windows:** accelerometer, gyroscope and light through `Windows.Devices.Sensors`, at the speed the PC's sensor offers
  (`max_rate`); the rest is `NotAvailable`. No permission is asked.
- **macOS, Linux:** every sensor is `NotAvailable`; the calls still check their arguments and call back once with the
  error, so the same game code runs everywhere.
- **Windows, macOS, Linux tests:** with the environment variable `GMSENSORS_FAKE=1`, the accelerometer, gyroscope and
  light give steady made-up samples.

### HTML5 and extgen (why `GMSensors_web` and a patch exist)

Two bugs in extgen's HTML5 path, worked around here:

1. The HTML5 compiler turns the extension function the dispatcher gets as a value (`__GMSensors_invocation_handler`)
   into an instance variable, so the first callback crashes. The script `GMSensors_web` (part of the extension) wraps
   it in a GML function once at start, and clears the return buffers (in the browser `buffer_string` reads stop at the
   buffer's used size, which JavaScript writes never move).
2. ExtensionCore keys callbacks by `int64(ptr(method))`. In the browser that is 0 for every method, and `ds_map` does
   not tell `int64` keys apart, so every callback went to the first one registered. `tools/patch_extcore_web.pl`
   patches `ExtensionCore_api.gml` to use a counter (plain numbers) in the browser; native targets keep
   `int64(ptr())`. **Run it again after every extgen run.**

## Demo

`source/GMSensors_gml/GMSensors.yyp`:

- **Menu:** every sensor with its source, availability and permission (Ask buttons), and the axes switch.
- **Tilt:** a ball rolled by gravity (accelerometer fallback; drag it with the mouse on desktop).
- **Compass:** a dial from the attitude's azimuth, plus a horizon from pitch and roll; magnetometer fallback.
- **Graph:** a live graph per sensor, with rate buttons and the measured rate.
- **Back tap, Wave, Cover, Tilt events:** one page per gesture, with three sensitivities. "Try it" plays made-up samples
  where the sensor is missing. Back tap also has "Record 10 s": it saves raw samples to `gmsensors_knocks.csv` in the
  save folder, to tune the detector with real knocks.

### Autotest

The `Autotest` configuration (`GMSN_AUTOTEST`) runs `rm_sn_tests`: library, discovery, bad arguments, axes and
rotation, permissions, starting every sensor, screen remapping at 90°, rate change / callback replacement / stop, gestures
(arguments, 1.5 s at rest, 48 made-up series of samples with the events each must give), stop_all / shutdown. It logs `GMSN: PASS|FAIL|SKIP|SAMPLE ...` and `gmsensors_autotest_log.txt` in the save folder,
ending with `RESULT n passed, m failed, k skipped`.

- Windows: `tools/windows/sn_task.ps1` (runs `sn_run.ps1` as a scheduled task in the desktop session).
- macOS: `bash tools/mac/sn_run_mac.sh`.
- iOS simulator: `bash tools/mac/sn_ios_sim.sh` (Igor `ios Package`, xcodebuild without signing, `simctl`).
- HTML5: `bash tools/web/run_web.sh [work]` builds, serves and runs it in headless Edge with sensors emulated over the
  DevTools protocol (`tools/web/plan_autotest.json`: accelerometer 1 / 9 / 3.5, linear 0.2 / -0.3 / 0.5, gyroscope
  0.1 / 0.2 / 0.3, orientation alpha 30°). The `SAMPLE` lines must show those values and azimuth 330.
- Android: `tools/android/build_android.ps1 -Config Autotest` builds the APK. `tools/mac/sn_emu_android.sh` runs it on an
  emulator with known sensor values. Results and what is still unchecked: `TESTING.md`.

## Building

Generated with [extgen](https://github.com/YoYoGames/GM-ExtensionGenerator) from
`source/GMSensors_gml/extensions/GMSensors/source/spec.gmidl`. Hand written: `spec.gmidl`, `src/native` (desktop),
`src/shared` (gestures), `src/ios` (CoreMotion), `AndroidSource/Java/GMSensors.java`, `GMSensors.js` (HTML5) and `GMSensors_web`.
Everything else (`code_gen/`, `GMSensors_API`, `ExtensionCore_api`, the function list in `GMSensors.yy`,
`AndroidSource/Java/code_gen`, CMake) is regenerated by `extgen --config config.json`; then run
`perl tools/patch_extcore_web.pl source/GMSensors_gml/scripts/ExtensionCore_api/ExtensionCore_api.gml`.

From `source/GMSensors_gml/extensions/GMSensors/source`:

| Target | Command | Output |
|---|---|---|
| Windows | `cmake --preset win-x64-release` then `cmake --build --preset win-x64-release` | `GMSensors.dll` |
| macOS | `cmake --preset macos-release` then `cmake --build --preset macos-release` | `libGMSensors.dylib` (universal) |
| Linux | `cmake --preset linux-clang-x64-release` then `cmake --build --preset linux-clang-x64-release` | `libGMSensors.so` |
| iOS | `cmake --preset ios-xcframework-release` then `cmake --build --preset ios-xcframework-release --target package_ios_xcframework` | `iOSSourceFromMac/GMSensors.zip` |
| Android | nothing to build: GameMaker compiles the Java | |

## Support

GMSensors is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva Games
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.

## Licence

GMSensors: free to use, also in games you sell. Your game's credits must say "Uses GMSensors by Kaguva Games". See [LICENSE](LICENSE).
