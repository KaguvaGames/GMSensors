/// Autotest: checks every function of GMSensors on whatever this platform has. Where a sensor sends samples it also
/// checks the values (units, unit quaternion, angles, screen remapping, rates, stop). Results go to the screen, to
/// the debug output ("GMSN: ..." lines) and to gmsensors_autotest_log.txt in the save folder. The Autotest
/// configuration runs it at start-up, then ends the game on desktop.
#macro SN_LOG_FILE "gmsensors_autotest_log.txt"

passed = 0; failed = 0; skipped = 0;
lines = [];
done = false;
step_index = 0;
step_frames = 0;
step_state = {};
started_at = current_time;

if (file_exists(SN_LOG_FILE)) file_delete(SN_LOG_FILE);

log = function(_s)
{
    show_debug_message("GMSN: " + _s);
    array_push(lines, _s);
    if (array_length(lines) > 400) array_delete(lines, 0, 1);
    var _f = file_text_open_append(SN_LOG_FILE);
    if (_f >= 0) { file_text_write_string(_f, _s); file_text_writeln(_f); file_text_close(_f); }
};
check = function(_ok, _what)
{
    if (_ok) passed++; else failed++;
    log((_ok ? "PASS " : "FAIL ") + _what);
    return _ok;
};
skip = function(_what) { skipped++; log("SKIP " + _what); };
near = function(_a, _b, _tol) { return abs(_a - _b) <= _tol; };

// Sensors that report all the time (the others only report a change)
continuous = function(_t)
{
    return _t <= SensorType.Pressure;
};

// What each callback got: per type, the readings (last 50) and how many came
cb = {
    got: array_create(SN_TYPE_COUNT, 0),
    last: array_create(SN_TYPE_COUNT, undefined),
    errors: array_create(SN_TYPE_COUNT, 0),
    perm: [],
    other: 0
};
make_cb = function(_t)
{
    return method({ t: _t, cb: cb }, function(_r)
    {
        if (_r.type != t) cb.other++;
        if (_r.error != SensorsError.Ok) cb.errors[t]++; else cb.got[t]++;
        cb.last[t] = _r;
    });
};
log_sample = function(_tag, _r)
{
    log("SAMPLE " + _tag + " " + sn_type_name(_r.type) + " x=" + string_format(_r.x, 1, 4) + " y=" + string_format(_r.y, 1, 4)
        + " z=" + string_format(_r.z, 1, 4) + " w=" + string_format(_r.w, 1, 4) + " az=" + string_format(_r.azimuth, 1, 2)
        + " pitch=" + string_format(_r.pitch, 1, 2) + " roll=" + string_format(_r.roll, 1, 2) + " acc=" + string(_r.accuracy)
        + " count=" + string(_r.count));
};

available = array_create(SN_TYPE_COUNT, false);
streaming = [];   // types that delivered samples

// ---------------------------------------------------------------------------------------------------------------------
// The steps: each runs every frame until it returns true. step_state is cleared between steps; step_frames counts.
// ---------------------------------------------------------------------------------------------------------------------
steps = [];

// 1. library
array_push(steps, function()
{
    log("platform " + sn_platform() + ", os_type " + string(os_type) + ", browser " + string(os_browser));
    var _v = sensors_get_version();
    if (!check(is_string(_v), "sensors_get_version returns a string")) { log("the extension is not loaded here: stopping"); return true; }
    log("version: " + _v);
    check(string_pos("GMSensors 1.1.0", _v) == 1, "version starts with GMSensors 1.1.0");
    check(is_string(sensors_last_error()), "sensors_last_error returns a string");
    return true;
});

// 2. discovery: every type
array_push(steps, function()
{
    for (var _t = 0; _t < SN_TYPE_COUNT; _t++)
    {
        var _a = sensors_is_available(_t);
        available[_t] = _a;
        var _i = sensors_get_info(_t);
        var _p = sensors_get_permission(_t);
        check(is_bool(_a), sn_type_name(_t) + ": is_available is a bool");
        check(is_struct(_i) && _i.type == _t && _i.available == _a, sn_type_name(_t) + ": get_info matches (available " + string(_a) + ")");
        check(_p >= SensorsPermission.Granted && _p <= SensorsPermission.Unavailable, sn_type_name(_t) + ": permission in range (" + sn_permission_name(_p) + ")");
        check(_a == (_p != SensorsPermission.Unavailable), sn_type_name(_t) + ": permission Unavailable exactly when not available");
        check(_i.available == (_i.source != ""), sn_type_name(_t) + ": source set exactly when available (" + _i.source + ")");
        log("INFO " + sn_type_name(_t) + " available=" + string(_a) + " source=" + _i.source + " name=" + _i.name + " vendor=" + _i.vendor
            + " range=" + string(_i.max_range) + " resolution=" + string(_i.resolution) + " max_rate=" + string(_i.max_rate)
            + " power=" + string(_i.power) + " permission=" + sn_permission_name(_p));
        var _r = sensors_get(_t);
        check(is_struct(_r) && _r.type == _t && _r.count == 0, sn_type_name(_t) + ": get before start is an empty reading");
        check(!sensors_is_running(_t), sn_type_name(_t) + ": not running before start");
    }
    if (sn_platform() == "Windows" || sn_platform() == "macOS" || sn_platform() == "Linux")
    {
        // only these three can exist, and off Windows only as GMSENSORS_FAKE
        var _bad = "";
        for (var _t2 = 0; _t2 < SN_TYPE_COUNT; _t2++)
        {
            var _src = sensors_get_info(_t2).source;
            var _may = (_t2 == SensorType.Accelerometer || _t2 == SensorType.Gyroscope || _t2 == SensorType.Light)
                && (_src == "GMSENSORS_FAKE" || (sn_platform() == "Windows" && _src == "Windows.Devices.Sensors"));
            if (available[_t2] && !_may) _bad += sn_type_name(_t2) + " ";
        }
        check(_bad == "", "desktop: no sensor that cannot be there " + _bad);
    }
    return true;
});

// 3. bad arguments
array_push(steps, function()
{
    if (step_frames == 0)
    {
        check(sensors_is_available(99) == false, "is_available(99) is false");
        check(sensors_is_available(-1) == false, "is_available(-1) is false");
        check(sensors_get_info(99).available == false, "get_info(99) is not available");
        check(sensors_get_permission(99) == SensorsPermission.Unavailable, "get_permission(99) is Unavailable");
        check(sensors_stop(99) == SensorsError.InvalidArgument, "stop(99) is InvalidArgument");
        check(sensors_get_value(99, SensorsAxis.X) == 0, "get_value(99) is 0");
        check(sensors_get_value(SensorType.Accelerometer, 42) == 0, "get_value with a bad axis is 0");
        check(sensors_get_rate(99) == 0, "get_rate(99) is 0");
        check(!sensors_is_running(99), "is_running(99) is false");
        step_state.bad = { n: 0, err: 0 };
        var _r = sensors_start(99, SensorsRate.Game, method(step_state.bad, function(_rd) { n++; err = _rd.error; }));
        check(_r == SensorsError.InvalidArgument, "start(99) returns InvalidArgument (" + sn_error_name(_r) + ")");
        step_state.neg = { n: 0, err: 0 };
        _r = sensors_start(SensorType.Accelerometer, -5, method(step_state.neg, function(_rd) { n++; err = _rd.error; }));
        check(_r == SensorsError.InvalidArgument, "start with rate -5 returns InvalidArgument (" + sn_error_name(_r) + ")");
        step_state.perm = { n: 0, err: 0 };
        _r = sensors_request_permission(99, method(step_state.perm, function(_pr) { n++; err = _pr.error; }));
        check(_r == SensorsError.InvalidArgument, "request_permission(99) returns InvalidArgument");
        check(sensors_stop(SensorType.Light) == SensorsError.NotRunning || sensors_is_running(SensorType.Light), "stop of a stopped sensor is NotRunning");
        return false;
    }
    if (step_frames < 10) return false;
    check(step_state.bad.n == 1 && step_state.bad.err == SensorsError.InvalidArgument, "start(99): callback once with InvalidArgument (" + string(step_state.bad.n) + ")");
    check(step_state.neg.n == 1 && step_state.neg.err == SensorsError.InvalidArgument, "start rate -5: callback once with InvalidArgument (" + string(step_state.neg.n) + ")");
    check(step_state.perm.n == 1 && step_state.perm.err == SensorsError.InvalidArgument, "request_permission(99): callback once with InvalidArgument");
    return true;
});

// 4. axes and screen rotation
array_push(steps, function()
{
    check(sensors_get_axes() == SensorsAxes.Screen, "axes default to Screen");
    sensors_set_axes(SensorsAxes.Device);
    check(sensors_get_axes() == SensorsAxes.Device, "set_axes(Device) sticks");
    sensors_set_axes(SensorsAxes.Screen);
    check(sensors_get_axes() == SensorsAxes.Screen, "set_axes(Screen) sticks");
    var _auto = sensors_get_screen_rotation();
    check(_auto == 0 || _auto == 90 || _auto == 180 || _auto == 270, "screen rotation is 0/90/180/270 (" + string(_auto) + ")");
    sensors_set_screen_rotation(90);
    check(sensors_get_screen_rotation() == 90, "set_screen_rotation(90) sticks");
    sensors_set_screen_rotation(-270 + 360 * 2 + 1);  // 451 -> 90
    check(sensors_get_screen_rotation() == 90, "set_screen_rotation(451) rounds to 90");
    sensors_set_screen_rotation(-1);
    check(sensors_get_screen_rotation() == _auto, "set_screen_rotation(-1) follows the display again");
    return true;
});

// 5. permissions: every type answers exactly once
array_push(steps, function()
{
    if (step_frames == 0)
    {
        step_state.answers = array_create(SN_TYPE_COUNT, undefined);
        step_state.counts = array_create(SN_TYPE_COUNT, 0);
        step_state.asked = array_create(SN_TYPE_COUNT, false);
        for (var _t = 0; _t < SN_TYPE_COUNT; _t++)
        {
            var _p = sensors_get_permission(_t);
            // a prompt would wait for a person: only ask where nothing needs asking
            if (_p == SensorsPermission.NotDetermined) { log("permission " + sn_type_name(_t) + " not asked (a prompt would wait for a person)"); continue; }
            step_state.asked[_t] = true;
            var _ctx = { t: _t, s: step_state };
            var _r = sensors_request_permission(_t, method(_ctx, function(_pr) { s.answers[t] = _pr; s.counts[t]++; }));
            var _want = (_p == SensorsPermission.Granted) ? SensorsError.Ok : ((_p == SensorsPermission.Unavailable) ? SensorsError.NotAvailable : SensorsError.PermissionDenied);
            check(_r == _want, sn_type_name(_t) + ": request_permission returns " + sn_error_name(_want) + " (" + sn_error_name(_r) + ")");
        }
        return false;
    }
    if (step_frames < 15) return false;
    for (var _t2 = 0; _t2 < SN_TYPE_COUNT; _t2++)
    {
        if (!step_state.asked[_t2]) continue;
        var _a = step_state.answers[_t2];
        check(step_state.counts[_t2] == 1, sn_type_name(_t2) + ": permission callback exactly once (" + string(step_state.counts[_t2]) + ")");
        if (!is_undefined(_a))
        {
            check(_a.type == _t2 && _a.status == sensors_get_permission(_t2) && _a.granted == (_a.status == SensorsPermission.Granted),
                  sn_type_name(_t2) + ": permission result consistent (" + sn_permission_name(_a.status) + ")");
        }
    }
    return true;
});

// 6. start every type: unavailable ones fail cleanly, available ones stream
array_push(steps, function()
{
    if (step_frames == 0)
    {
        step_state.res = array_create(SN_TYPE_COUNT, 0);
        for (var _t = 0; _t < SN_TYPE_COUNT; _t++)
        {
            var _r = sensors_start(_t, SensorsRate.Game, make_cb(_t));
            step_state.res[_t] = _r;
            log("start " + sn_type_name(_t) + ": " + sn_error_name(_r) + ((_r != SensorsError.Ok) ? " (" + sensors_last_error() + ")" : ""));
            if (!available[_t]) check(_r == SensorsError.NotAvailable, sn_type_name(_t) + ": start on a missing sensor is NotAvailable");
            else check(_r == SensorsError.Ok || _r == SensorsError.PermissionNeeded || _r == SensorsError.PermissionDenied, sn_type_name(_t) + ": start on an available sensor is Ok or a permission error");
            check(sensors_is_running(_t) == (_r == SensorsError.Ok), sn_type_name(_t) + ": is_running matches the start result");
        }
        return false;
    }
    // wait up to 4 s for the continuous sensors that started
    var _waiting = false;
    for (var _t2 = 0; _t2 < SN_TYPE_COUNT; _t2++)
        if (step_state.res[_t2] == SensorsError.Ok && continuous(_t2) && cb.got[_t2] < 20 && sensors_is_running(_t2)) _waiting = true;
    if (_waiting && step_frames < 240) return false;
    for (var _t3 = 0; _t3 < SN_TYPE_COUNT; _t3++)
    {
        var _r3 = step_state.res[_t3];
        if (_r3 != SensorsError.Ok)
        {
            check(cb.errors[_t3] == 1 && cb.got[_t3] == 0, sn_type_name(_t3) + ": a failed start calls back once with the error (" + string(cb.errors[_t3]) + ")");
            continue;
        }
        var _rd = sensors_get(_t3);
        if (cb.got[_t3] == 0)
        {
            if (!sensors_is_running(_t3)) check(cb.errors[_t3] == 1, sn_type_name(_t3) + ": stopped by itself and said why (" + sensors_last_error() + ")");
            else if (continuous(_t3)) check(false, sn_type_name(_t3) + ": samples arrive within 4 s");
            else skip(sn_type_name(_t3) + ": no change to report (on-change sensor)");
            continue;
        }
        array_push(streaming, _t3);
        check(true, sn_type_name(_t3) + ": " + string(cb.got[_t3]) + " samples through the callback");
        check(_rd.count >= cb.got[_t3] && _rd.error == SensorsError.Ok && _rd.type == _t3, sn_type_name(_t3) + ": sensors_get has the latest (count " + string(_rd.count) + ")");
        check(sensors_get_value(_t3, SensorsAxis.Count) == _rd.count || sensors_get_value(_t3, SensorsAxis.Count) > _rd.count, sn_type_name(_t3) + ": get_value(Count) matches");
        check(sensors_get_value(_t3, SensorsAxis.X) == sensors_get(_t3).x, sn_type_name(_t3) + ": get_value(X) matches get().x");
        check(cb.other == 0, sn_type_name(_t3) + ": callbacks only get their own type");
        log_sample("first", _rd);
        // browsers send orientation only when it changes: a still device may have one sample and no rate yet
        if (continuous(_t3) && _rd.count >= 2) check(sensors_get_rate(_t3) > 0, sn_type_name(_t3) + ": get_rate > 0 (" + string_format(sensors_get_rate(_t3), 1, 1) + " Hz)");
        switch (_t3)
        {
            case SensorType.Accelerometer: case SensorType.Gravity:
                var _m = point_distance_3d(0, 0, 0, _rd.x, _rd.y, _rd.z);
                check(_m > 0.5 && _m < 80, sn_type_name(_t3) + ": magnitude is m/s2 sized (" + string_format(_m, 1, 3) + ")");
                break;
            case SensorType.Attitude:
                var _qn = sqrt(sqr(_rd.x) + sqr(_rd.y) + sqr(_rd.z) + sqr(_rd.w));
                check(near(_qn, 1, 0.01), "Attitude: unit quaternion (" + string_format(_qn, 1, 4) + ")");
                check(_rd.azimuth >= 0 && _rd.azimuth < 360 && abs(_rd.pitch) <= 90 && abs(_rd.roll) <= 180, "Attitude: angles in range");
                // the angles must match the quaternion (Android's getOrientation)
                var _x = _rd.x, _y = _rd.y, _z = _rd.z, _w = _rd.w;
                var _r01 = 2 * (_x * _y - _z * _w), _r11 = 1 - 2 * (_x * _x + _z * _z), _r21 = 2 * (_y * _z + _x * _w);
                var _az = (radtodeg(arctan2(_r01, _r11)) + 360) mod 360;
                var _pt = radtodeg(arcsin(clamp(-_r21, -1, 1)));
                check(abs(angle_difference(_az, _rd.azimuth)) < 0.5 || abs(_pt) > 89, "Attitude: azimuth matches the quaternion (" + string_format(_az, 1, 2) + ")");
                check(near(_pt, _rd.pitch, 0.5), "Attitude: pitch matches the quaternion");
                break;
            case SensorType.Pressure:
                check(_rd.x > 300 && _rd.x < 1200, "Pressure: hPa sized (" + string(_rd.x) + ")");
                break;
        }
    }
    return true;
});

// 7. screen remapping: a steady vector turns with the screen rotation (needs steady samples: emulators, test browsers)
array_push(steps, function()
{
    var _t = SensorType.Accelerometer;
    if (!array_contains(streaming, _t)) { skip("screen remapping (no accelerometer samples)"); return true; }
    switch (step_state[$ "phase"] ?? 0)
    {
        case 0:
            sensors_set_axes(SensorsAxes.Device);
            step_state.phase = 1; step_state.f = step_frames; step_state.c0 = cb.got[_t];
            return false;
        case 1:
            if (cb.got[_t] < step_state.c0 + 5 && step_frames - step_state.f < 120) return false;
            step_state.dev = sensors_get(_t);
            log_sample("device", step_state.dev);
            sensors_set_axes(SensorsAxes.Screen);
            sensors_set_screen_rotation(90);
            step_state.phase = 2; step_state.f = step_frames; step_state.c0 = cb.got[_t];
            return false;
        case 2:
            if (cb.got[_t] < step_state.c0 + 5 && step_frames - step_state.f < 120) return false;
            var _s = sensors_get(_t), _d = step_state.dev;
            log_sample("screen90", _s);
            var _tol = 0.3 + 0.05 * point_distance(0, 0, _d.x, _d.y);
            if (_d.count > 0 && _s.count > _d.count)
            {
                check(near(_s.x, -_d.y, _tol) && near(_s.y, _d.x, _tol) && near(_s.z, _d.z, _tol),
                      "screen rotation 90: x = -device y, y = device x (" + sn_num(_s.x) + "," + sn_num(_s.y) + " vs " + sn_num(_d.x) + "," + sn_num(_d.y) + ")");
            }
            else skip("screen remapping (no new sample)");
            sensors_set_screen_rotation(-1);
            return true;
    }
    return true;
});

// 8. restart with a new rate replaces the callback; stop ends the callbacks
array_push(steps, function()
{
    if (array_length(streaming) == 0) { skip("rate change and stop (nothing streams here)"); return true; }
    var _t = streaming[0];
    switch (step_state[$ "phase"] ?? 0)
    {
        case 0:
            step_state.first = { n: 0 };
            step_state.second = { n: 0 };
            sensors_start(_t, SensorsRate.Normal, method(step_state.first, function(_r) { n++; }));
            step_state.phase = 1; step_state.f = step_frames; step_state.t0 = current_time;
            return false;
        case 1:
            if (step_frames - step_state.f < 90) return false;
            var _secs = max(0.001, (current_time - step_state.t0) / 1000), _cb_hz = step_state.first.n / _secs;
            log("rate at 5 Hz: get_rate " + string_format(sensors_get_rate(_t), 1, 1) + " Hz, " + string(step_state.first.n) + " callbacks in " + string_format(_secs, 1, 2) + " s (" + string_format(_cb_hz, 1, 1) + " Hz)");
            check(step_state.first.n >= 1, sn_type_name(_t) + ": callbacks at 5 Hz");
            if (continuous(_t)) check(_cb_hz < 12 && sensors_get_rate(_t) < 12, sn_type_name(_t) + ": 5 Hz requested gives well under 12 Hz (" + string_format(_cb_hz, 1, 1) + " Hz)");
            if (continuous(_t) && step_state.first.n >= 4)
                check(abs(sensors_get_rate(_t) - _cb_hz) < 1 + 0.25 * _cb_hz, sn_type_name(_t) + ": get_rate agrees with the callbacks counted (" + string_format(sensors_get_rate(_t), 1, 1) + " / " + string_format(_cb_hz, 1, 1) + " Hz)");
            step_state.n1 = step_state.first.n;
            var _r = sensors_start(_t, SensorsRate.Game, method(step_state.second, function(_r2) { n++; }));
            check(_r == SensorsError.Ok, sn_type_name(_t) + ": start on a running sensor is Ok");
            step_state.phase = 2; step_state.f = step_frames;
            return false;
        case 2:
            if (step_frames - step_state.f < 60) return false;
            check(step_state.first.n <= step_state.n1 + 1, sn_type_name(_t) + ": the replaced callback gets nothing more");
            check(step_state.second.n >= 1, sn_type_name(_t) + ": the new callback gets the samples (" + string(step_state.second.n) + ")");
            check(sensors_stop(_t) == SensorsError.Ok, sn_type_name(_t) + ": stop is Ok");
            check(!sensors_is_running(_t), sn_type_name(_t) + ": not running after stop");
            check(sensors_stop(_t) == SensorsError.NotRunning, sn_type_name(_t) + ": a second stop is NotRunning");
            step_state.n2 = step_state.second.n;
            step_state.count = sensors_get(_t).count;
            step_state.phase = 3; step_state.f = step_frames;
            return false;
        case 3:
            if (step_frames - step_state.f < 30) return false;
            check(step_state.second.n <= step_state.n2 + 1, sn_type_name(_t) + ": no callbacks after stop");
            check(sensors_get(_t).count == step_state.count && step_state.count > 0, sn_type_name(_t) + ": the last reading stays readable after stop");
            check(sensors_get_rate(_t) == 0, sn_type_name(_t) + ": get_rate is 0 after stop");
            return true;
    }
    return true;
});

// 9. gestures: availability, bad arguments, the real sensor
array_push(steps, function()
{
    static _sensor = [SensorType.Accelerometer, SensorType.Proximity, SensorType.Light, SensorType.Accelerometer];
    static _name = ["BackTap", "Wave", "Cover", "Tilt"];
    if (step_frames == 0)
    {
        step_state.g = [];
        for (var _i = 0; _i < 6; _i++) array_push(step_state.g, { n: 0, err: 0, bad: 0, e: undefined });
        step_state.res = [];
        for (var _g = 0; _g < 4; _g++)
        {
            var _has = sensors_is_available(_sensor[_g]);
            // a laptop's accelerometer may be too slow to see a knock
            if (_g == SensorsGesture.BackTap && sn_platform() == "Windows" && sensors_get_info(_sensor[_g]).max_rate < 50) _has = false;
            check(sensors_gesture_is_available(_g) == _has, _name[_g] + ": available exactly with its sensor (" + string(_has) + ")");
            var _r = sensors_gesture_start(_g, 0.5, -1, method(step_state.g[_g], function(_e) { e = _e; if (_e.error != SensorsError.Ok) err++; else n++; }));
            array_push(step_state.res, _r);
            var _ok = _has && sensors_get_permission(_sensor[_g]) == SensorsPermission.Granted;
            check(_ok ? _r == SensorsError.Ok : _r < 0, _name[_g] + ": start says " + sn_error_name(_r) + (_r != SensorsError.Ok ? " (" + sensors_last_error() + ")" : ""));
            if (!_has) check(_r == SensorsError.NotAvailable && sensors_last_error() != "", _name[_g] + ": a missing sensor is NotAvailable and says why");
            check(sensors_gesture_is_running(_g) == (_r == SensorsError.Ok), _name[_g] + ": is_running matches");
        }
        check(sensors_gesture_start(9, 0.5, -1, method(step_state.g[4], function(_e) { if (_e.error == SensorsError.InvalidArgument) err++; })) == SensorsError.InvalidArgument, "gesture 9 is InvalidArgument");
        check(sensors_gesture_start(SensorsGesture.Wave, 1.5, -1, method(step_state.g[5], function(_e) { if (_e.error == SensorsError.InvalidArgument) err++; })) == SensorsError.InvalidArgument, "sensitivity 1.5 is InvalidArgument");
        check(sensors_gesture_stop(9) == SensorsError.InvalidArgument && !sensors_gesture_is_running(9) && !sensors_gesture_is_available(9), "stop, is_running, is_available of gesture 9");
        check(sensors_gesture_feed(SensorsGesture.BackTap, 1, 0, 0, 9.8) == SensorsError.InvalidArgument, "feed without simulate is InvalidArgument");
        return false;
    }
    if (step_frames < 90) return false;
    for (var _g2 = 0; _g2 < 4; _g2++)
    {
        var _b = step_state.g[_g2];
        if (step_state.res[_g2] != SensorsError.Ok) { check(_b.err == 1 && _b.n == 0 && _b.e.gesture == _g2, _name[_g2] + ": one callback with the error (" + string(_b.err) + ")"); continue; }
        if (_b.err > 0) { log(_name[_g2] + " stopped by itself: " + sn_error_name(_b.e.error)); continue; }
        check(_b.n == 0, _name[_g2] + ": 1.5 s of the real sensor, nothing happening: no event (" + string(_b.n) + (_b.n > 0 ? " " + sn_gesture_text(_b.e) : "") + ")");
        if (_g2 != SensorsGesture.Wave) check(sensors_gesture_stop(_g2) == SensorsError.Ok, _name[_g2] + ": stop is Ok");
    }
    check(step_state.g[4].err == 1 && step_state.g[5].err == 1, "bad arguments call back once with the error");
    sensors_gesture_stop(SensorsGesture.Wave);
    for (var _g3 = 0; _g3 < 4; _g3++) check(sensors_gesture_stop(_g3) == SensorsError.NotRunning, _name[_g3] + ": a second stop is NotRunning");
    return true;
});

// 10. gestures: every made-up series (scr_sn_series) through the real detector and the real callbacks
array_push(steps, function()
{
    if (step_frames == 0)
    {
        sensors_gesture_simulate(true);
        check(sensors_gesture_feed(SensorsGesture.Tilt, 1, 0, 0, 9.8) == SensorsError.NotRunning, "feed of a gesture that isn't running is NotRunning");
        step_state.all = sn_series_all();
        step_state.i = 0;
        step_state.at = -1;
        step_state.wait = 0;
        step_state.sum = "";
        return false;
    }
    if (step_state.i >= array_length(step_state.all))
    {
        log("GESTURES " + string(array_length(step_state.all)) + " series, checksum " + md5_string_utf8(step_state.sum));
        sensors_gesture_simulate(false);
        check(!sensors_gesture_is_running(SensorsGesture.BackTap) && !sensors_gesture_is_running(SensorsGesture.Tilt), "leaving simulate stops the gestures");
        return true;
    }
    var _s = step_state.all[step_state.i];
    if (step_state.at < 0)
    {
        step_state.got = { list: [], more: "", wrong: 0, gesture: _s.gesture };
        var _r = sensors_gesture_start(_s.gesture, _s.sens, _s.cool, method(step_state.got, function(_e)
        {
            if (_e.gesture != gesture || _e.error != SensorsError.Ok) { wrong++; return; }
            array_push(list, string(_e.count) + ":" + string(_e.direction) + ":" + (_e.active ? "1" : "0"));
            more += " " + string_format(_e.timestamp - 100, 1, 3) + "s/" + string_format(_e.value, 1, 2);
        }));
        if (_r != SensorsError.Ok) { check(false, "series " + _s.name + ": start " + sn_error_name(_r)); step_state.i++; return false; }
        step_state.at = 0;
        step_state.touch = 0;
        step_state.wait = 0;
    }
    var _p = _s.samples, _n = array_length(_p);
    for (var _k = 0; _k < 400 && step_state.at < _n; _k++)
    {
        var _a = step_state.at;
        while (step_state.touch < array_length(_s.touch) && _p[_a] - 100 >= _s.touch[step_state.touch]) { step_state.touch++; sensors_gesture_touch(); }
        sensors_gesture_feed(_s.gesture, _p[_a], _p[_a + 1], _p[_a + 2], _p[_a + 3]);
        step_state.at += 4;
    }
    if (step_state.at < _n || step_state.wait++ < 3) return false;     // the last events arrive in the next frames
    var _got = "", _want = "";
    for (var _j = 0; _j < array_length(step_state.got.list); _j++) _got += step_state.got.list[_j] + " ";
    for (var _q = 0; _q < array_length(_s.want); _q++) _want += _s.want[_q] + " ";
    check(_got == _want && step_state.got.wrong == 0, "series " + _s.name + " (" + string(_n / 4) + " samples): [" + _got + "] wanted [" + _want + "]" + step_state.got.more);
    step_state.sum += _s.name + _got + step_state.got.more;
    step_state.i++;
    step_state.at = -1;
    return false;
});

// 11. gestures: recentring the level, starting again with other settings
array_push(steps, function()
{
    if (step_frames == 0)
    {
        sensors_gesture_simulate(true);
        step_state.b = { list: "" };
        step_state.c = { list: "" };
        var _f = function(_e) { list += string(_e.direction) + (_e.active ? "+" : "-"); };
        sensors_gesture_start(SensorsGesture.Tilt, 0.5, 0, method(step_state.b, _f));
        var _t = 0;
        repeat (60) { sensors_gesture_feed(SensorsGesture.Tilt, _t, 0, 0, 9.81); _t += 0.02; }
        repeat (60) { sensors_gesture_feed(SensorsGesture.Tilt, _t, 5, 0, 8.44); _t += 0.02; }       // 30 degrees: left
        sensors_gesture_recenter();
        repeat (60) { sensors_gesture_feed(SensorsGesture.Tilt, _t, 5, 0, 8.44); _t += 0.02; }       // that is level now
        repeat (60) { sensors_gesture_feed(SensorsGesture.Tilt, _t, 0, 0, 9.81); _t += 0.02; }       // so flat is right
        sensors_gesture_start(SensorsGesture.Tilt, 0, 0, method(step_state.c, _f));                  // now only past 30 degrees
        repeat (60) { sensors_gesture_feed(SensorsGesture.Tilt, _t, 0, 0, 9.81); _t += 0.02; }
        repeat (60) { sensors_gesture_feed(SensorsGesture.Tilt, _t, 4, 0, 8.96); _t += 0.02; }       // 24 degrees
        return false;
    }
    if (step_frames < 4) return false;
    check(step_state.b.list == "1+1-2+", "recenter: left, level again by recentring, then right (" + step_state.b.list + ")");
    check(step_state.c.list == "", "started again: the new sensitivity and callback count (" + step_state.c.list + ")");
    sensors_stop_all();
    check(!sensors_gesture_is_running(SensorsGesture.Tilt), "stop_all stops gestures");
    sensors_gesture_simulate(false);
    return true;
});

// 12. stop_all / shutdown
array_push(steps, function()
{
    sensors_stop_all();
    var _any = false;
    for (var _t = 0; _t < SN_TYPE_COUNT; _t++) _any |= sensors_is_running(_t);
    check(!_any, "stop_all stops everything");
    sensors_shutdown();
    var _r = sensors_start(SensorType.Accelerometer, SensorsRate.UI, undefined);
    var _want = !available[SensorType.Accelerometer] ? SensorsError.NotAvailable
        : (sensors_get_permission(SensorType.Accelerometer) == SensorsPermission.Granted ? SensorsError.Ok : _r);
    check(_r == _want, "start after shutdown works (" + sn_error_name(_r) + ")");
    sensors_stop_all();
    return true;
});
