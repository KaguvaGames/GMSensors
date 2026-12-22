# Testing GMSensors

The `Autotest` configuration starts in `rm_sn_tests` and logs `GMSN: PASS|FAIL|SKIP|SAMPLE ...` lines, ending with
`RESULT n passed, m failed, k skipped` (also in `gmsensors_autotest_log.txt` in the save folder).

| Platform | How | Last result (2026-12-13, 1.1.0) |
|---|---|---|
| Android 15 emulator (arm64, API 35) | `tools/android/build_android.ps1 -Config Autotest`, then `~/tools/emu_run.sh <apk>` on the Mac mini | **315 passed, 0 failed** |
| Android, known sensor values | `bash tools/mac/sn_emu_android.sh <apk>` on the Mac mini | **315 passed, 0 failed**, every value as set (below) |
| Android, gesture pages | `tools/mac/sn_emu_gestures.sh <apk>` (below) | Wave, Cover (and uncovered), Tilt toward / away / left and level again, from the emulator's sensors; touching the screen gave no knock |
| HTML5 (headless Edge, emulated sensors) | `bash tools/web/run_web.sh [work]` | **296 passed, 0 failed** |
| Windows, the PC's own sensors (Lenovo 80X7) | `tools/windows/sn_task.ps1` | **277 passed, 0 failed** |
| Windows, made-up sensors | `tools/windows/sn_task.ps1 -Fake` | **282 passed, 0 failed** |
| macOS | `bash tools/mac/sn_run_mac.sh` | 254 passed, 0 failed, 2 skipped |
| macOS, made-up sensors | `FAKE=1 bash tools/mac/sn_run_mac.sh` | **282 passed, 0 failed** |
| iOS simulator | `bash tools/mac/sn_ios_sim.sh` | 253 passed, 0 failed, 2 skipped (no sensors there) |
| iPhone 13 (iOS 27.2.1) | by hand | **296 passed, 0 failed** with 1.1.0 |
| Pixel 9 (Android 17) | Autotest APK, lying still on a charger | **309 passed, 0 failed** (2026-12-22), same gesture checksum; real accelerometer, gyroscope, proximity and light found, no event at rest |
| Linux | | not built |

## Gestures

`scr_sn_series` makes 48 series of samples: knocks at 60, 100 and 200 samples a second, and false alarms (still, walking,
stamping, running, shaken, engine hum, knocks on the side, drumming, taps on the screen), plus waves, covers and tilts.
Every platform must give the wanted events and print the same line:

    GESTURES 48 series, checksum 96f5a239f4b97c487d132868d801fb06

`node tools/test_gestures.mjs` runs them in a second without GameMaker (`-v` details). `-s` counts how many made-up double
knocks are recognised by strength. At sensitivity 0.5:

| Samples a second | 8 m/s² | 12 m/s² | 18 m/s² and more |
|---|---|---|---|
| 60 (browsers) | 55 % | 90 % | 100 % |
| 100 (iPhone) | 65 % | 98 % | 100 % |
| 200 (Android) | 100 % | 100 % | 100 % |

**These series are made up.** How strong real knocks are, and how real pockets, cases and walks look, is not measured yet.

`sn_emu_gestures.sh` opens the gesture pages on the Android emulator and moves the emulator's own proximity, light and
acceleration as a hand would (nothing simulated inside the game).

The Lenovo's accelerometer reported exactly the same value in every run (11.9 m/s² instead of 9.8), at 25 samples a
second. So its samples do arrive, but a tilt on a real laptop has not been seen working.

## Android with known values

`sn_emu_android.sh` sets the emulator's sensors with `adb emu sensor set`, runs the autotest and puts the old values
back. Set -> read (portrait display): acceleration 1 / 9 / 3.5 -> the same, and -9 / 1 / 3.5 with the screen rotation
forced to 90; gyroscope 0.1 / 0.2 / 0.3, magnetic field 10 / 20 / -30, pressure 1000, light 123 -> the same;
proximity 0 -> x 0, y 1 (near). Attitude: azimuth 330.6, pitch -68.0, roll -16.0, what `getOrientation`'s formula
gives by hand for those acceleration and magnetic values.

The emulator's sensors do stream with steady values (about 50 Hz when asked for 50); only proximity and light report
changes. The first Android run (2026-12-09 build) had 7 failures, all `get_rate > 0 (0.0 Hz)`: an extension bug, not
the emulator. `sensors_get_rate` stayed 0 until a whole second had been measured, and the first second counted one
sample too many (6.2 Hz reported for 5.3). Fixed on Android, iOS and HTML5: it answers from the second sample on.

## Still to check on real devices

- Android: step counter / detector and the "physical activity" prompt (the emulator has no step sensor and
  `emu_run.sh` grants permissions by itself), pausing and resuming the game, a display that really rotates, real noise.
- Back tap with real knocks, on an iPhone and an Android phone, with and without a case, and while walking. The Back tap
  page's "Record 10 s" saves the samples.
- Wave on an iPhone and an Android phone; Cover on an Android phone.
- Tilt on a real laptop (and its directions when the accelerometer sits in the screen half).
- HTML5: Safari's permission prompt on an iPhone, and Chrome on an Android phone.
