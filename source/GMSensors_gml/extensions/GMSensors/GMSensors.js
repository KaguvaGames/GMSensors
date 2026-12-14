// GMSensors for HTML5.
//
// The extension's GML wrappers (made by extgen) call these functions with GameMaker buffers: on HTML5
// buffer_get_address() gives the buffer's ArrayBuffer, so this file reads the arguments and writes the results in
// extgen's wire format (little endian; string = u32 length + UTF-8 bytes + NUL; optional = presence byte; struct =
// its fields in order) exactly like the native glue does. Callbacks go through the same queue as on the other
// platforms: GML's dispatcher calls __EXT_NATIVE__GMSensors_invocation_handler every frame and runs what it finds.
//
// Sources: DeviceMotionEvent (accelerometer, gyroscope, gravity, linear acceleration), DeviceOrientationEvent
// (attitude; "deviceorientationabsolute" in Chromium, webkitCompassHeading in Safari), the Generic Sensor API
// (magnetometer, ambient light) where the browser has it. Pressure, proximity and steps have no web API.

var GMSensors_state = null;

(function () {
    'use strict';

    var VERSION = 'GMSensors 1.1.0 (HTML5)';
    var G = 9.80665;
    var DEG = Math.PI / 180;

    // SensorType
    var T_ACCEL = 0, T_GYRO = 1, T_MAG = 2, T_GRAVITY = 3, T_LINEAR = 4, T_ATTITUDE = 5, T_PRESSURE = 6,
        T_PROXIMITY = 7, T_LIGHT = 8, T_STEPS = 9, T_STEP_DETECTOR = 10, T_COUNT = 11;
    // SensorsError
    var OK = 0, NOT_AVAILABLE = -1, INVALID_ARGUMENT = -2, PERMISSION_DENIED = -3, PERMISSION_NEEDED = -4,
        NOT_RUNNING = -5, BUSY = -6, FAILED = -7;
    // SensorsPermission
    var P_GRANTED = 0, P_DENIED = 1, P_NOT_DETERMINED = 2, P_UNAVAILABLE = 4;
    // SensorsAccuracy
    var A_UNKNOWN = -1, A_UNRELIABLE = 0, A_LOW = 1, A_HIGH = 3;
    // extgen codec ids
    var CODEC_READING = 0, CODEC_INFO = 1, CODEC_PERMISSION = 2, CODEC_GESTURE = 3;

    var NAMES = ['Accelerometer', 'Gyroscope', 'Magnetometer', 'Gravity', 'LinearAcceleration', 'Attitude',
        'Pressure', 'Proximity', 'Light', 'StepCounter', 'StepDetector'];

    function now() { return (typeof performance !== 'undefined' && performance.now) ? performance.now() / 1000 : Date.now() / 1000; }

    // -----------------------------------------------------------------------------------------------------------------
    // Wire format
    // -----------------------------------------------------------------------------------------------------------------

    var utf8Encoder = (typeof TextEncoder !== 'undefined') ? new TextEncoder() : null;

    function Reader(ab, len) {
        this.v = new DataView(ab instanceof ArrayBuffer ? ab : ab.buffer);
        this.p = 0;
        this.len = len | 0;
    }
    Reader.prototype.s32 = function () { var x = this.v.getInt32(this.p, true); this.p += 4; return x; };
    Reader.prototype.f64 = function () { var x = this.v.getFloat64(this.p, true); this.p += 8; return x; };
    Reader.prototype.u8 = function () { var x = this.v.getUint8(this.p); this.p += 1; return x; };
    Reader.prototype.u64 = function () {
        // kept as two halves: GML wrote it, the queue writes the same bytes back
        var lo = this.v.getUint32(this.p, true), hi = this.v.getUint32(this.p + 4, true);
        this.p += 8;
        return { lo: lo, hi: hi };
    };

    function ByteSink() { this.bytes = []; }
    ByteSink.prototype.u8 = function (x) { this.bytes.push(x & 255); };
    ByteSink.prototype.u16 = function (x) { this.bytes.push(x & 255, (x >>> 8) & 255); };
    ByteSink.prototype.u32 = function (x) { this.bytes.push(x & 255, (x >>> 8) & 255, (x >>> 16) & 255, (x >>> 24) & 255); };
    ByteSink.prototype.s32 = function (x) { this.u32(x | 0); };
    ByteSink.prototype.f64 = function (x) {
        var b = new Uint8Array(new Float64Array([+x || 0]).buffer); // platform order is little endian in browsers
        for (var i = 0; i < 8; i++) this.bytes.push(b[i]);
    };
    ByteSink.prototype.bool = function (x) { this.bytes.push(x ? 1 : 0); };
    ByteSink.prototype.u64 = function (h) { this.u32(h.lo); this.u32(h.hi); };
    ByteSink.prototype.str = function (s) {
        s = (s === undefined || s === null) ? '' : String(s);
        var enc;
        if (utf8Encoder) enc = utf8Encoder.encode(s);
        else { enc = []; for (var i = 0; i < s.length; i++) enc.push(s.charCodeAt(i) & 127); }
        this.u32(enc.length);
        for (var j = 0; j < enc.length; j++) this.bytes.push(enc[j]);
        this.bytes.push(0);
    };

    // Writes a finished payload into the GML return buffer
    function writeOut(sink, ab, len) {
        if (!ab) return 0;
        var u8 = new Uint8Array(ab instanceof ArrayBuffer ? ab : ab.buffer);
        var n = Math.min(sink.bytes.length, u8.length);
        for (var i = 0; i < n; i++) u8[i] = sink.bytes[i];
        return 0;
    }

    function encodeReading(s, r) {
        s.s32(r.type); s.s32(r.error);
        s.f64(r.x); s.f64(r.y); s.f64(r.z); s.f64(r.w);
        s.f64(r.azimuth); s.f64(r.pitch); s.f64(r.roll);
        s.s32(r.accuracy); s.f64(r.timestamp); s.f64(r.count);
    }
    function encodeInfo(s, i) {
        s.s32(i.type); s.bool(i.available); s.str(i.name); s.str(i.vendor); s.str(i.source);
        s.f64(i.max_range); s.f64(i.resolution); s.f64(i.max_rate); s.f64(i.power); s.s32(i.permission);
    }
    function encodePermission(s, p) {
        s.s32(p.type); s.bool(p.granted); s.s32(p.status); s.s32(p.error); s.str(p.message);
    }

    function encodeGesture(s, g) {
        s.s32(g.gesture); s.s32(g.error); s.bool(g.active); s.s32(g.count); s.s32(g.direction); s.f64(g.value); s.f64(g.timestamp);
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Callback queue (same packets as gm::runtime::DispatchQueue)
    // -----------------------------------------------------------------------------------------------------------------

    var queue = [];

    function GMFunction(handle) { this.h = handle; this.released = false; }
    // One struct argument: u64 handle, u8 Execute(1), array(254) u16 1, typed struct(249) u32 codec, fields
    GMFunction.prototype.call = function (codec, encode, value) {
        if (this.released) return;
        var s = new ByteSink();
        s.u64(this.h); s.u8(1);
        s.u8(254); s.u16(1);
        s.u8(249); s.u32(codec);
        encode(s, value);
        queue.push(s.bytes);
    };
    // GML keeps a reference count per registered function: every function GML handed over is released once
    GMFunction.prototype.release = function () {
        if (this.released) return;
        this.released = true;
        var s = new ByteSink();
        s.u64(this.h); s.u8(2);
        queue.push(s.bytes);
    };

    function invocationHandler(ab, len) {
        if (queue.length === 0) return 0;
        var count = Math.min(queue.length, 65535);
        var need = 3, i, j;
        for (i = 0; i < count; i++) need += queue[i].length;
        if (need > len) return -need;
        var u8 = new Uint8Array(ab instanceof ArrayBuffer ? ab : ab.buffer);
        u8[0] = 254; u8[1] = count & 255; u8[2] = (count >>> 8) & 255;
        var p = 3;
        for (i = 0; i < count; i++) {
            var b = queue[i];
            for (j = 0; j < b.length; j++) u8[p++] = b[j];
        }
        queue.splice(0, count);
        return need;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // State
    // -----------------------------------------------------------------------------------------------------------------

    function emptyReading(type) {
        return { type: type, error: OK, x: 0, y: 0, z: 0, w: 0, azimuth: 0, pitch: 0, roll: 0,
                 accuracy: A_UNKNOWN, timestamp: 0, count: 0 };
    }

    var st = {
        initialized: false,
        lastError: '',
        axes: 1,                 // SensorsAxes.Screen
        forcedRotation: -1,
        sensors: [],
        // motion event state
        motionListener: null,
        orientationListener: null,
        orientationEvent: '',
        motionSeenData: false,   // a devicemotion event with real values arrived
        motionSeenEmpty: false,  // only events with null values (desktop browsers)
        gyroSeenData: false,
        gyroSeenEmpty: false,
        orientationSeenData: false,
        orientationSeenEmpty: false,
        // iOS 13+ Safari
        permission: P_GRANTED,   // for motion / orientation
        permissionWaiting: [],   // GMFunction + type, waiting for the player's tap
        gestureListener: null,
        generic: {},             // Generic Sensor API objects by type
        gestures: [],
        simulate: false,
        touchListener: null
    };
    GMSensors_state = st;

    // Only Safari on iOS / iPadOS needs the tap prompt; desktop Chromium also has requestPermission but grants without it
    function isAppleTouch() {
        var ua = (typeof navigator !== 'undefined' && navigator.userAgent) ? navigator.userAgent : '';
        if (/iPhone|iPad|iPod/.test(ua)) return true;
        return /Macintosh/.test(ua) && typeof navigator.maxTouchPoints === 'number' && navigator.maxTouchPoints > 1;
    }

    function init() {
        if (st.initialized) return;
        st.initialized = true;
        for (var t = 0; t < T_COUNT; t++) {
            st.sensors.push({ type: t, running: false, rate: 0, callback: null, latest: emptyReading(t),
                              lastDelivered: -1, rateWindowStart: 0, rateWindowCount: 0, measuredRate: 0,
                              lastSampleTime: -1 });
        }
        for (var g = 0; g < G_COUNT; g++) st.gestures.push({ running: false, callback: null, state: new Array(sn_gestures.SIZE), out: [0, 0, 0, 0, 0], light: null });
        if (typeof DeviceMotionEvent !== 'undefined' && typeof DeviceMotionEvent.requestPermission === 'function' && isAppleTouch()) {
            st.permission = P_NOT_DETERMINED;   // Safari on iOS 13+: the player must allow it during a tap
        }
        else if (typeof DeviceMotionEvent !== 'undefined') {
            // A probe tells real sensors from desktop browsers that only send empty events
            attachMotion();
            attachOrientation();
        }
    }

    function setError(msg) { st.lastError = msg; }
    function validType(t) { return (typeof t === 'number') && t >= 0 && t < T_COUNT && (t | 0) === t; }

    function hasMotionApi() { return typeof window !== 'undefined' && typeof DeviceMotionEvent !== 'undefined'; }
    function hasOrientationApi() { return typeof window !== 'undefined' && typeof DeviceOrientationEvent !== 'undefined'; }
    function genericCtor(t) {
        if (typeof window === 'undefined') return null;
        if (t === T_MAG) return window.Magnetometer || null;
        if (t === T_LIGHT) return window.AmbientLightSensor || null;
        return null;
    }

    function isAvailable(t) {
        switch (t) {
            case T_ACCEL: case T_GRAVITY: case T_LINEAR:
                return hasMotionApi() && !(st.motionSeenEmpty && !st.motionSeenData);
            case T_GYRO:
                return hasMotionApi() && !(st.motionSeenEmpty && !st.motionSeenData) && !(st.gyroSeenEmpty && !st.gyroSeenData);
            case T_ATTITUDE:
                return hasOrientationApi() && !(st.orientationSeenEmpty && !st.orientationSeenData);
            case T_MAG: case T_LIGHT:
                return genericCtor(t) !== null && !st.generic['failed' + t];
            default:
                return false;
        }
    }

    function permissionOf(t) {
        if (!isAvailable(t)) return P_UNAVAILABLE;
        if (t === T_MAG || t === T_LIGHT) return P_GRANTED; // the browser asks by itself when the sensor starts
        return st.permission;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Axes
    // -----------------------------------------------------------------------------------------------------------------

    function screenRotation() {
        if (st.forcedRotation >= 0) return st.forcedRotation;
        var a = 0;
        if (typeof screen !== 'undefined' && screen.orientation && typeof screen.orientation.angle === 'number') a = screen.orientation.angle;
        else if (typeof window !== 'undefined' && typeof window.orientation === 'number') a = window.orientation;
        a = ((Math.round(a / 90) * 90) % 360 + 360) % 360;
        return a;
    }

    // Device axes -> screen axes: v_screen = Rz(theta) v_device
    function remapVec(r) {
        if (st.axes !== 1) return;
        var th = screenRotation();
        if (th === 0) return;
        var x = r.x, y = r.y;
        if (th === 90) { r.x = -y; r.y = x; }
        else if (th === 180) { r.x = -x; r.y = -y; }
        else if (th === 270) { r.x = y; r.y = -x; }
    }

    // m: device -> world (x east, y north, z up), row major 3x3. Applies the screen rotation, then fills the
    // quaternion and the angles (Android's getOrientation convention).
    function finishAttitude(r, m) {
        if (st.axes === 1) {
            var th = screenRotation();
            if (th !== 0) {
                // R_ws = R_wd * Rz(-theta)
                var c = Math.cos(-th * DEG), s = Math.sin(-th * DEG);
                var n = new Array(9);
                for (var i = 0; i < 3; i++) {
                    var a = m[i * 3], b = m[i * 3 + 1];
                    n[i * 3] = a * c + b * s;
                    n[i * 3 + 1] = -a * s + b * c;
                    n[i * 3 + 2] = m[i * 3 + 2];
                }
                m = n;
            }
        }
        // quaternion from matrix
        var tr = m[0] + m[4] + m[8], qw, qx, qy, qz, S;
        if (tr > 0) { S = Math.sqrt(tr + 1) * 2; qw = 0.25 * S; qx = (m[7] - m[5]) / S; qy = (m[2] - m[6]) / S; qz = (m[3] - m[1]) / S; }
        else if (m[0] > m[4] && m[0] > m[8]) { S = Math.sqrt(1 + m[0] - m[4] - m[8]) * 2; qw = (m[7] - m[5]) / S; qx = 0.25 * S; qy = (m[1] + m[3]) / S; qz = (m[2] + m[6]) / S; }
        else if (m[4] > m[8]) { S = Math.sqrt(1 + m[4] - m[0] - m[8]) * 2; qw = (m[2] - m[6]) / S; qx = (m[1] + m[3]) / S; qy = 0.25 * S; qz = (m[5] + m[7]) / S; }
        else { S = Math.sqrt(1 + m[8] - m[0] - m[4]) * 2; qw = (m[3] - m[1]) / S; qx = (m[2] + m[6]) / S; qy = (m[5] + m[7]) / S; qz = 0.25 * S; }
        if (qw < 0) { qw = -qw; qx = -qx; qy = -qy; qz = -qz; }
        r.x = qx; r.y = qy; r.z = qz; r.w = qw;
        var az = Math.atan2(m[1], m[4]) / DEG;
        r.azimuth = (az % 360 + 360) % 360;
        r.pitch = Math.asin(Math.max(-1, Math.min(1, -m[7]))) / DEG;
        r.roll = Math.atan2(-m[6], m[8]) / DEG;
    }

    // W3C DeviceOrientation: R = Rz(alpha) Rx(beta) Ry(gamma), device -> earth
    function matrixFromEuler(alpha, beta, gamma) {
        var a = alpha * DEG, b = beta * DEG, g = gamma * DEG;
        var cA = Math.cos(a), sA = Math.sin(a), cB = Math.cos(b), sB = Math.sin(b), cG = Math.cos(g), sG = Math.sin(g);
        return [
            cA * cG - sA * sB * sG, -cB * sA, cA * sG + cG * sA * sB,
            cG * sA + cA * sB * sG,  cA * cB, sA * sG - cA * cG * sB,
            -cB * sG,                sB,      cB * cG
        ];
    }

    // gestures:begin (Made by tools/gen_gestures.py from source/src/shared/gestures.core: do not edit.)
    var sn_gestures = (function ()
    {
        var GS_SIZE = 40;
        // shared by all detectors
        var S_SENS = 0;        // sensitivity 0..1
        var S_COOL = 1;        // cool-down, seconds
        var S_READY = 2;       // 0: the next sample starts everything afresh
        var S_TIME = 3;        // last sample's time
        var S_LAST = 4;        // time of the last event
        // back tap
        var T_LX = 5; var T_LY = 6; var T_LZ = 7;       // fast low-pass: what is left over is the knock
        var T_SX = 8; var T_SY = 9; var T_SZ = 10;      // slow low-pass: gravity
        var T_NOISE = 11;      // average shake left over by the fast low-pass
        var T_MOVE = 12;       // average movement (walking, waving the phone about)
        var T_PHASE = 13;      // 1 while looking at a possible knock
        var T_ONSET = 14; var T_PEAKZ = 15; var T_PEAKL = 16; var T_FIRST = 17; var T_LONG = 18;
        var T_COUNT = 19;      // knocks so far in this group
        var T_TAP = 20;        // time of the last good knock
        var T_BLOCK = 21;      // nothing counts before this time
        var T_BEST = 22;       // strongest first push of the group, with its sign
        var T_TOUCHED = 23;    // the screen was touched since the last sample
        var T_STEP = 24;       // average time between samples
        // wave
        var W_NEAR = 5; var W_START = 6; var W_VALID = 7;
        // cover
        var C_BASE = 5; var C_DARK = 6; var C_TOLD = 7; var C_SINCE = 8; var C_LOW = 9;
        // tilt
        var L_X = 5; var L_Y = 6; var L_Z = 7; var L_SIDE0 = 8; var L_FWD0 = 9; var L_T0 = 10; var L_DIR = 11; var L_TURNED = 12;

        // Before the first sample. cooldown < 0: the gesture's own default
        function gestureReset(s, gesture, sensitivity, cooldown)
        {
            for (var i = 0; i < GS_SIZE; i++) s[i] = 0;
            var k = sensitivity;
            if (!(k >= 0)) k = 0;
            if (k > 1) k = 1;
            var c = cooldown;
            if (!(c >= 0)) c = 0.3;
            if (!(cooldown >= 0) && gesture == 2) c = 0.5;
            s[S_SENS] = k;
            s[S_COOL] = c;
            s[S_LAST] = -1000000;
            return 0;
        }

        // Knocks on the back. A knock is a push of a few hundredths of a second along z, out of a calm background. Walking,
        // shaking and driving raise the bar (noise, movement), a push that lasts is a shake, a push along the screen's plane
        // is a knock on the side, and a touch on the screen cancels whatever it shook.
        function backTapStep(s, o, t, x, y, z)
        {
            var dt = t - s[S_TIME];
            if (s[S_READY] > 0 && dt <= 0 && dt > -1) return 0;
            if (s[S_READY] == 0 || dt <= 0 || dt > 0.25)
            {
                s[S_READY] = 1; s[S_TIME] = t;
                s[T_LX] = x; s[T_LY] = y; s[T_LZ] = z; s[T_SX] = x; s[T_SY] = y; s[T_SZ] = z;
                s[T_NOISE] = 0.2; s[T_MOVE] = 0; s[T_STEP] = 0.01; s[T_PHASE] = 0; s[T_COUNT] = 0; s[T_TOUCHED] = 0;
                s[T_BLOCK] = t + 0.3;
                return 0;
            }
            s[S_TIME] = t;
            var hx = x - s[T_LX];
            var hy = y - s[T_LY];
            var hz = z - s[T_LZ];
            var a = dt / (0.02 + dt);
            s[T_LX] = s[T_LX] + hx * a; s[T_LY] = s[T_LY] + hy * a; s[T_LZ] = s[T_LZ] + hz * a;
            var b = dt / (0.5 + dt);
            var mx = s[T_LX] - s[T_SX];
            var my = s[T_LY] - s[T_SY];
            var mz = s[T_LZ] - s[T_SZ];
            s[T_SX] = s[T_SX] + mx * b; s[T_SY] = s[T_SY] + my * b; s[T_SZ] = s[T_SZ] + mz * b;

            var base = 6 / (1 + 3 * s[S_SENS]);
            s[T_STEP] = s[T_STEP] + (dt - s[T_STEP]) * b;
            if (s[T_STEP] > 0.0115) base = base * 0.65;      // slow sensors (browsers: 60 Hz) smear a knock out
            var bar = base;
            if (5 * s[T_NOISE] > bar) bar = 5 * s[T_NOISE];
            if (1.5 * s[T_MOVE] > bar) bar = 1.5 * s[T_MOVE];
            var push = Math.abs(hz);
            var side = Math.sqrt(hx * hx + hy * hy);
            var all = Math.sqrt(hz * hz + side * side);
            var calm = all;
            if (calm > base) calm = base;
            s[T_NOISE] = s[T_NOISE] + (calm - s[T_NOISE]) * b;
            s[T_MOVE] = s[T_MOVE] + (Math.sqrt(mx * mx + my * my + mz * mz) - s[T_MOVE]) * b;

            if (s[T_TOUCHED] > 0)
            {
                s[T_TOUCHED] = 0; s[T_PHASE] = 0; s[T_COUNT] = 0;
                s[T_BLOCK] = t + 0.3;
                return 0;
            }
            if (s[T_PHASE] > 0)
            {
                var age = t - s[T_ONSET];
                if (age < 0.045)
                {
                    if (push > s[T_PEAKZ]) s[T_PEAKZ] = push;
                    if (side > s[T_PEAKL]) s[T_PEAKL] = side;
                }
                else if (age < 0.095)
                {
                    var most = s[T_PEAKZ];
                    if (s[T_PEAKL] > most) most = s[T_PEAKL];
                    if (all > 0.6 * most) s[T_LONG] = 1;
                }
                else
                {
                    s[T_PHASE] = 0;
                    if (s[T_LONG] > 0 || all > bar || s[T_PEAKZ] < s[T_PEAKL] || s[T_COUNT] >= 3)
                    {
                        s[T_COUNT] = 0;                      // a shake, a knock on the side, or drumming
                        s[T_BLOCK] = t + 0.5;
                        return 0;
                    }
                    if (s[T_COUNT] == 0 || s[T_PEAKZ] > Math.abs(s[T_BEST]))
                    {
                        s[T_BEST] = s[T_PEAKZ];
                        if (s[T_FIRST] < 0) s[T_BEST] = -s[T_PEAKZ];
                    }
                    s[T_COUNT] = s[T_COUNT] + 1;
                    s[T_TAP] = s[T_ONSET];
                }
                return 0;
            }
            if (t < s[T_BLOCK])
            {
                if (all > bar) s[T_BLOCK] = t + 0.5;         // still moving: wait until it has been calm for a while
                return 0;
            }
            if (all > bar)
            {
                s[T_PHASE] = 1; s[T_ONSET] = t; s[T_PEAKZ] = push; s[T_PEAKL] = side; s[T_FIRST] = hz; s[T_LONG] = 0;
                return 0;
            }
            if (s[T_COUNT] > 0 && t - s[T_TAP] > 0.4)
            {
                var n = s[T_COUNT];
                s[T_COUNT] = 0;
                if (t - s[S_LAST] < s[S_COOL]) return 0;
                s[S_LAST] = t;
                o[0] = 1; o[1] = n; o[2] = 0; o[3] = s[T_BEST]; o[4] = s[T_TAP];
                return 1;
            }
            return 0;
        }

        // A hand passing over the proximity sensor: near, and far again soon. Resting a hand on it, a pocket or a call is not.
        function waveStep(s, o, t, near)
        {
            var now = 0;
            if (near > 0) now = 1;
            if (s[S_READY] == 0)
            {
                s[S_READY] = 1; s[W_NEAR] = now; s[W_VALID] = 0; s[S_TIME] = t;
                return 0;
            }
            s[S_TIME] = t;
            if (now == s[W_NEAR]) return 0;
            s[W_NEAR] = now;
            if (now > 0)
            {
                s[W_START] = t; s[W_VALID] = 1;
                return 0;
            }
            if (s[W_VALID] == 0) return 0;
            var held = t - s[W_START];
            if (held < 0.015 || held > 0.3 + 0.8 * s[S_SENS]) return 0;
            if (t - s[S_LAST] < s[S_COOL]) return 0;
            s[S_LAST] = t;
            o[0] = 1; o[1] = 1; o[2] = 0; o[3] = held; o[4] = t;
            return 1;
        }

        // The light falls to a fraction of what it was a moment ago (covered), and comes back (uncovered). A slow sunset moves
        // the usual level along with it. A room already dark has nothing to cover.
        function coverStep(s, o, t, lux)
        {
            if (s[S_READY] == 0)
            {
                s[S_READY] = 1; s[S_TIME] = t; s[C_BASE] = lux; s[C_DARK] = 0; s[C_TOLD] = 0;
                return 0;
            }
            var dt = t - s[S_TIME];
            if (dt < 0) dt = 0;
            s[S_TIME] = t;
            var ratio = 0.1 + 0.4 * s[S_SENS];
            var least = 22 - 20 * s[S_SENS];
            if (s[C_DARK] == 0)
            {
                if (s[C_BASE] >= least && lux < ratio * s[C_BASE])
                {
                    s[C_DARK] = 1; s[C_SINCE] = t; s[C_LOW] = lux; s[C_TOLD] = 0;
                    if (t - s[S_LAST] < s[S_COOL]) return 0;
                    s[S_LAST] = t; s[C_TOLD] = 1;
                    o[0] = 1; o[1] = 1; o[2] = 0; o[3] = lux / s[C_BASE]; o[4] = t;
                    return 1;
                }
                s[C_BASE] = s[C_BASE] + (lux - s[C_BASE]) * dt / (2 + dt);
                return 0;
            }
            if (lux < s[C_LOW]) s[C_LOW] = lux;
            var back = 1.6 * ratio;
            if (back > 0.7) back = 0.7;
            back = back * s[C_BASE];
            if (t - s[C_SINCE] > 10)
            {
                var dim = 4 * s[C_LOW];                      // dark for long: the light may come back weaker than before
                if (dim < least) dim = least;
                if (dim < back) back = dim;
            }
            if (lux < back) return 0;
            var was = s[C_BASE];
            s[C_DARK] = 0; s[C_BASE] = lux;
            if (s[C_TOLD] == 0) return 0;
            s[C_TOLD] = 0; s[S_LAST] = t;
            o[0] = 0; o[1] = 0; o[2] = 0; o[3] = lux / was; o[4] = t;
            return 1;
        }

        // Leaning the device away from how it was held when the detector started (its level). x, y, z: the accelerometer.
        function tiltStep(s, o, t, x, y, z)
        {
            var size = Math.sqrt(x * x + y * y + z * z);
            var dt = t - s[S_TIME];
            if (s[S_READY] > 0 && dt <= 0 && dt > -1) return 0;
            if (size < 6 || size > 14) return 0;             // falling or knocked about: says nothing about the angle
            if (s[S_READY] == 0 || dt <= 0)
            {
                s[S_READY] = 1; s[S_TIME] = t; s[L_T0] = t; s[L_TURNED] = 0;
                s[L_X] = x; s[L_Y] = y; s[L_Z] = z;
                if (s[L_DIR] > 0)
                {
                    o[0] = 0; o[1] = 0; o[2] = s[L_DIR]; o[3] = 0; o[4] = t;
                    s[L_DIR] = 0; s[S_LAST] = t;
                    return 1;
                }
                return 0;
            }
            s[S_TIME] = t;
            var a = dt / (0.15 + dt);
            s[L_X] = s[L_X] + (x - s[L_X]) * a; s[L_Y] = s[L_Y] + (y - s[L_Y]) * a; s[L_Z] = s[L_Z] + (z - s[L_Z]) * a;
            var flat = Math.sqrt(s[L_Y] * s[L_Y] + s[L_Z] * s[L_Z]);
            var sideways = Math.atan2(s[L_X], flat) * 57.29577951308232;
            var lean = Math.atan2(s[L_Y], s[L_Z]) * 57.29577951308232;
            if (s[L_TURNED] == 0)
            {
                if (t - s[L_T0] < 0.4) return 0;
                s[L_TURNED] = 1; s[L_SIDE0] = sideways; s[L_FWD0] = lean;
                return 0;
            }
            var dside = sideways - s[L_SIDE0];
            var dlean = lean - s[L_FWD0];
            if (dlean > 180) dlean = dlean - 360;
            if (dlean < -180) dlean = dlean + 360;
            if (flat < 3) dlean = 0;                         // standing on its edge: no up or down left to lean
            var bar = 30 - 24 * s[S_SENS];
            var along = 0;
            if (s[L_DIR] == 0)
            {
                var dir = 0;
                along = Math.abs(dside);
                if (dside >= bar) dir = 1;
                if (dside <= -bar) dir = 2;
                if (Math.abs(dlean) >= bar && Math.abs(dlean) > along)
                {
                    along = Math.abs(dlean);
                    dir = 4;
                    if (dlean < 0) dir = 3;
                }
                if (dir == 0 || t - s[S_LAST] < s[S_COOL]) return 0;
                s[L_DIR] = dir; s[S_LAST] = t;
                o[0] = 1; o[1] = 1; o[2] = dir; o[3] = along; o[4] = t;
                return 1;
            }
            if (s[L_DIR] == 1) along = dside;
            if (s[L_DIR] == 2) along = -dside;
            if (s[L_DIR] == 3) along = -dlean;
            if (s[L_DIR] == 4) along = dlean;
            if (along > 0.6 * bar) return 0;
            o[0] = 0; o[1] = 0; o[2] = s[L_DIR]; o[3] = along; o[4] = t;
            s[L_DIR] = 0; s[S_LAST] = t;
            return 1;
        }

        // One sample for a SensorsGesture (0 back tap, 1 wave, 2 cover, 3 tilt)
        function gestureStep(gesture, s, o, t, x, y, z)
        {
            if (gesture == 0) return backTapStep(s, o, t, x, y, z);
            if (gesture == 1) return waveStep(s, o, t, x);
            if (gesture == 2) return coverStep(s, o, t, x);
            return tiltStep(s, o, t, x, y, z);
        }
        return { SIZE: GS_SIZE, TOUCHED: T_TOUCHED, READY: S_READY, reset: gestureReset, step: gestureStep };
    })();
    // gestures:end

    // -----------------------------------------------------------------------------------------------------------------
    // Delivery
    // -----------------------------------------------------------------------------------------------------------------

    function deliver(t, r, ts) {
        var s = st.sensors[t];
        if (!s.running) return;
        // the browser sets the speed: drop samples to stay near the requested rate
        if (s.rate > 0 && s.lastDelivered >= 0 && (ts - s.lastDelivered) < 0.9 / s.rate) return;
        // rate of the samples delivered, measured over one-second windows
        if (s.rateWindowStart === 0) s.rateWindowStart = ts;    // the first sample opens the window, it isn't in it
        else s.rateWindowCount++;
        if (ts - s.rateWindowStart >= 1) {
            s.measuredRate = s.rateWindowCount / (ts - s.rateWindowStart);
            s.rateWindowStart = ts; s.rateWindowCount = 0;
        }
        s.lastDelivered = ts;
        s.lastSampleTime = ts;
        r.type = t; r.error = OK; r.timestamp = ts;
        r.count = s.latest.count + 1;
        s.latest = r;
        if (s.callback) s.callback.call(CODEC_READING, encodeReading, r);
    }

    function fail(t, err, msg) {
        var s = st.sensors[t];
        setError(msg);
        var cb = s.callback;
        stopSensor(t);
        if (cb) {
            var r = emptyReading(t); r.error = err; r.timestamp = now();
            cb.call(CODEC_READING, encodeReading, r);
            cb.release();
        }
    }

    function onMotion(e) {
        var ts = now();
        var g = e.accelerationIncludingGravity, a = e.acceleration, rr = e.rotationRate;
        var hasG = g && g.x !== null && g.x !== undefined;
        var hasA = a && a.x !== null && a.x !== undefined;
        var hasR = rr && rr.alpha !== null && rr.alpha !== undefined;
        if (hasG || hasA || hasR) st.motionSeenData = true; else st.motionSeenEmpty = true;
        if (hasR) st.gyroSeenData = true; else st.gyroSeenEmpty = true;
        if (!hasG && !st.motionSeenData) {
            for (var gs = 0; gs < G_COUNT; gs++)
                if (GESTURE_SENSORS[gs] === T_ACCEL && st.gestures[gs].running && !st.simulate)
                    failGesture(gs, NOT_AVAILABLE, 'this browser has no motion sensors (it only sends empty devicemotion events)');
        }
        if (!hasG && !hasA && !hasR) {
            // a browser without motion sensors: tell whoever is waiting
            for (var t = 0; t < T_COUNT; t++) {
                if ((t === T_ACCEL || t === T_GYRO || t === T_GRAVITY || t === T_LINEAR) && st.sensors[t].running && !st.motionSeenData)
                    fail(t, NOT_AVAILABLE, 'this browser has no motion sensors (it only sends empty devicemotion events)');
            }
            return;
        }
        var r;
        if (hasG) {
            r = emptyReading(T_ACCEL); r.x = +g.x; r.y = +g.y; r.z = +(g.z || 0); r.accuracy = A_HIGH;
            remapVec(r); deliver(T_ACCEL, r, ts);
            if (!st.simulate) { stepGesture(G_BACK_TAP, ts, r.x, r.y, r.z); stepGesture(G_TILT, ts, r.x, r.y, r.z); }
        }
        if (hasA) {
            r = emptyReading(T_LINEAR); r.x = +a.x; r.y = +a.y; r.z = +(a.z || 0); r.accuracy = A_HIGH;
            remapVec(r); deliver(T_LINEAR, r, ts);
        }
        if (hasG && hasA) {
            r = emptyReading(T_GRAVITY); r.x = g.x - a.x; r.y = g.y - a.y; r.z = (g.z || 0) - (a.z || 0); r.accuracy = A_HIGH;
            remapVec(r); deliver(T_GRAVITY, r, ts);
        }
        else if (st.sensors[T_GRAVITY].running && hasG && !hasA) {
            // no separate linear acceleration: a low-pass filter of the accelerometer stands in for gravity
            var last = st.sensors[T_GRAVITY].latest, k = last.count > 0 ? 0.1 : 1;
            var gx = +g.x, gy = +g.y, gz = +(g.z || 0);
            r = emptyReading(T_GRAVITY); r.accuracy = A_LOW;
            var px = last.count > 0 ? last.devX : gx, py = last.count > 0 ? last.devY : gy, pz = last.count > 0 ? last.z : gz;
            r.devX = px + (gx - px) * k; r.devY = py + (gy - py) * k; r.z = pz + (gz - pz) * k;
            r.x = r.devX; r.y = r.devY; remapVec(r); deliver(T_GRAVITY, r, ts);
        }
        if (hasR) {
            r = emptyReading(T_GYRO);
            r.x = (+rr.alpha || 0) * DEG; r.y = (+rr.beta || 0) * DEG; r.z = (+rr.gamma || 0) * DEG; r.accuracy = A_HIGH;   // Chromium and WebKit: alpha is about x, beta y, gamma z
            remapVec(r); deliver(T_GYRO, r, ts);
        }
        else if (st.sensors[T_GYRO].running && !st.gyroSeenData) {
            fail(T_GYRO, NOT_AVAILABLE, 'this device sends motion events without a rotation rate (no gyroscope)');
        }
    }

    function onOrientation(e) {
        var ts = now();
        var alpha = e.alpha, beta = e.beta, gamma = e.gamma;
        if (beta === null || beta === undefined || gamma === null || gamma === undefined) {
            st.orientationSeenEmpty = true;
            if (st.sensors[T_ATTITUDE].running && !st.orientationSeenData)
                fail(T_ATTITUDE, NOT_AVAILABLE, 'this browser has no orientation sensor (it only sends empty events)');
            return;
        }
        st.orientationSeenData = true;
        var absolute = e.absolute === true || e.type === 'deviceorientationabsolute';
        var acc = absolute ? A_HIGH : A_LOW;
        if (typeof e.webkitCompassHeading === 'number' && !isNaN(e.webkitCompassHeading)) {
            // Safari: alpha is relative; the compass heading (clockwise from north) gives the absolute one
            alpha = (360 - e.webkitCompassHeading) % 360;
            acc = (typeof e.webkitCompassAccuracy === 'number' && e.webkitCompassAccuracy >= 0 && e.webkitCompassAccuracy <= 15) ? A_HIGH : A_LOW;
            if (e.webkitCompassAccuracy < 0) acc = A_UNRELIABLE;
        }
        if (alpha === null || alpha === undefined) { alpha = 0; acc = A_LOW; }
        // Browsers fire this only when the angles change: keep the last one for a later start
        st.lastOrientation = { alpha: +alpha, beta: +beta, gamma: +gamma, acc: acc };
        deliverOrientation(st.lastOrientation, ts);
    }
    function deliverOrientation(o, ts) {
        var r = emptyReading(T_ATTITUDE);
        r.accuracy = o.acc;
        finishAttitude(r, matrixFromEuler(o.alpha, o.beta, o.gamma));
        deliver(T_ATTITUDE, r, ts);
    }

    function attachMotion() {
        if (st.motionListener || !hasMotionApi()) return;
        st.motionListener = onMotion;
        window.addEventListener('devicemotion', onMotion, false);
    }
    function attachOrientation() {
        if (st.orientationListener || !hasOrientationApi()) return;
        st.orientationListener = onOrientation;
        st.orientationEvent = ('ondeviceorientationabsolute' in window) ? 'deviceorientationabsolute' : 'deviceorientation';
        window.addEventListener(st.orientationEvent, onOrientation, false);
    }

    function startGeneric(t, rate) {
        var Ctor = genericCtor(t);
        if (!Ctor) return NOT_AVAILABLE;
        var old = st.generic[t];
        if (old) { try { old.stop(); } catch (e) { } }
        var sensor;
        try {
            sensor = new Ctor({ frequency: rate > 0 ? rate : 60 });
        } catch (err) {
            st.generic['failed' + t] = true;
            setError(NAMES[t] + ': ' + (err && err.message ? err.message : err));
            return (err && err.name === 'SecurityError') ? PERMISSION_DENIED : NOT_AVAILABLE;
        }
        sensor.addEventListener('reading', function () {
            var r = emptyReading(t);
            if (t === T_MAG) { r.x = sensor.x || 0; r.y = sensor.y || 0; r.z = sensor.z || 0; remapVec(r); }
            else { r.x = sensor.illuminance || 0; }
            r.accuracy = A_HIGH;
            deliver(t, r, now());
        });
        sensor.addEventListener('error', function (ev) {
            var e = ev && ev.error;
            var name = e && e.name;
            st.generic['failed' + t] = (name === 'NotReadableError' || name === 'NotAllowedError');
            fail(t, name === 'NotAllowedError' ? PERMISSION_DENIED : (name === 'NotReadableError' ? NOT_AVAILABLE : FAILED),
                 NAMES[t] + ': ' + (e && e.message ? e.message : 'sensor error'));
        });
        st.generic[t] = sensor;
        try { sensor.start(); } catch (err2) { setError(String(err2)); return FAILED; }
        return OK;
    }

    function stopSensor(t) {
        var s = st.sensors[t];
        s.running = false;
        s.callback = null;
        s.measuredRate = 0;
        if (st.generic[t]) { try { st.generic[t].stop(); } catch (e) { } st.generic[t] = null; }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Gestures (the detection is sn_gestures above, made from source/src/shared/gestures.core)
    // -----------------------------------------------------------------------------------------------------------------

    var G_BACK_TAP = 0, G_WAVE = 1, G_COVER = 2, G_TILT = 3, G_COUNT = 4;
    var GESTURE_SENSORS = [T_ACCEL, T_PROXIMITY, T_LIGHT, T_ACCEL];

    function validGesture(g) { return (typeof g === 'number') && g >= 0 && g < G_COUNT && (g | 0) === g; }

    function gestureError(g, err) {
        return { gesture: validGesture(g) ? g : 0, error: err, active: false, count: 0, direction: 0, value: 0, timestamp: now() };
    }

    function stepGesture(g, t, x, y, z) {
        var s = st.gestures[g], o = s.out;
        if (!s.running || !(sn_gestures.step(g, s.state, o, t, x, y, z) > 0)) return;
        s.callback.call(CODEC_GESTURE, encodeGesture,
                        { gesture: g, error: OK, active: o[0] > 0, count: o[1], direction: o[2], value: o[3], timestamp: o[4] });
    }

    function stopGesture(g) {
        var s = st.gestures[g];
        if (s.light) { try { s.light.stop(); } catch (e) { } s.light = null; }
        s.running = false;
        if (s.callback) s.callback.release();
        s.callback = null;
        if (g === G_BACK_TAP && st.touchListener) {
            ['pointerdown', 'pointerup', 'pointercancel'].forEach(function (n) { window.removeEventListener(n, st.touchListener, true); });
            st.touchListener = null;
        }
    }

    function failGesture(g, err, msg) {
        var s = st.gestures[g];
        setError(msg);
        if (s.callback) s.callback.call(CODEC_GESTURE, encodeGesture, gestureError(g, err));
        stopGesture(g);
    }

    function startGesture(g, sensitivity, cooldown, cb) {
        stopGesture(g);
        var s = st.gestures[g];
        if (!st.simulate) {
            if (!isAvailable(GESTURE_SENSORS[g])) {
                setError(NAMES[GESTURE_SENSORS[g]] + ' is not available in this browser');
                return NOT_AVAILABLE;
            }
            if (GESTURE_SENSORS[g] === T_ACCEL && st.permission !== P_GRANTED) {
                setError(st.permission === P_DENIED ? 'motion access was refused' : 'call sensors_request_permission first (iOS asks during a tap)');
                return st.permission === P_DENIED ? PERMISSION_DENIED : PERMISSION_NEEDED;
            }
            if (g === G_COVER) {
                // its own sensor object, so sensors_start(Light) is not disturbed
                var sensor;
                try {
                    sensor = new (genericCtor(T_LIGHT))({ frequency: 30 });
                    sensor.addEventListener('reading', function () { if (s.light === sensor) stepGesture(G_COVER, now(), sensor.illuminance || 0, 0, 0); });
                    sensor.addEventListener('error', function (ev) {
                        if (s.light !== sensor) return;
                        var name = ev && ev.error && ev.error.name;
                        failGesture(G_COVER, name === 'NotAllowedError' ? PERMISSION_DENIED : (name === 'NotReadableError' ? NOT_AVAILABLE : FAILED),
                                    'Light: ' + (ev && ev.error && ev.error.message ? ev.error.message : 'sensor error'));
                    });
                    sensor.start();
                    s.light = sensor;
                } catch (err) {
                    setError('Light: ' + (err && err.message ? err.message : err));
                    return (err && err.name === 'SecurityError') ? PERMISSION_DENIED : NOT_AVAILABLE;
                }
            }
            else attachMotion();
            if (g === G_BACK_TAP) {
                // every touch shakes the phone a little: it must not count as a knock
                st.touchListener = function () { st.gestures[G_BACK_TAP].state[sn_gestures.TOUCHED] = 1; };
                ['pointerdown', 'pointerup', 'pointercancel'].forEach(function (n) { window.addEventListener(n, st.touchListener, true); });
            }
        }
        sn_gestures.reset(s.state, g, sensitivity, cooldown);
        s.callback = cb;
        s.running = true;
        return OK;
    }

    function startSensor(t, rate, cb) {
        var s = st.sensors[t];
        if (s.callback && s.callback !== cb) s.callback.release();
        s.callback = null;
        if (!isAvailable(t)) {
            setError(NAMES[t] + ' is not available in this browser');
            return NOT_AVAILABLE;
        }
        if ((t <= T_ATTITUDE && t !== T_MAG) && st.permission !== P_GRANTED) {
            setError(st.permission === P_DENIED ? 'motion access was refused' : 'call sensors_request_permission first (iOS asks during a tap)');
            return st.permission === P_DENIED ? PERMISSION_DENIED : PERMISSION_NEEDED;
        }
        var res = OK;
        if (t === T_MAG || t === T_LIGHT) {
            res = startGeneric(t, rate);
            if (res !== OK) return res;
        }
        else if (t === T_ATTITUDE) attachOrientation();
        else attachMotion();
        var wasRunning = s.running;
        s.running = true;
        s.rate = rate;
        s.callback = cb;
        if (!wasRunning) {
            s.latest = emptyReading(t);
            s.lastSampleTime = -1;
        }
        s.lastDelivered = -1; s.rateWindowStart = 0; s.rateWindowCount = 0; s.measuredRate = 0;
        if (t === T_ATTITUDE && st.lastOrientation) deliverOrientation(st.lastOrientation, now());
        return OK;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Permission (Safari on iOS 13+)
    // -----------------------------------------------------------------------------------------------------------------

    function permissionResult(t, status, err, msg) {
        return { type: t, granted: status === P_GRANTED, status: status, error: err, message: msg || '' };
    }

    function finishPermissionWaiters(status, err, msg) {
        var list = st.permissionWaiting;
        st.permissionWaiting = [];
        for (var i = 0; i < list.length; i++) {
            list[i].cb.call(CODEC_PERMISSION, encodePermission, permissionResult(list[i].type, status, err, msg));
            list[i].cb.release();
        }
    }

    function onGesture() {
        detachGesture();
        var pending = [];
        try { pending.push(DeviceMotionEvent.requestPermission()); } catch (e) { pending.push(Promise.reject(e)); }
        if (typeof DeviceOrientationEvent !== 'undefined' && typeof DeviceOrientationEvent.requestPermission === 'function') {
            try { pending.push(DeviceOrientationEvent.requestPermission()); } catch (e2) { pending.push(Promise.reject(e2)); }
        }
        Promise.all(pending).then(function (states) {
            var granted = true;
            for (var i = 0; i < states.length; i++) if (states[i] !== 'granted') granted = false;
            st.permission = granted ? P_GRANTED : P_DENIED;
            if (granted) { attachMotion(); attachOrientation(); }
            finishPermissionWaiters(st.permission, granted ? OK : PERMISSION_DENIED, granted ? '' : 'the player did not allow motion access');
        }, function (err) {
            // NotAllowedError: not inside a gesture after all; wait for the next one
            var msg = (err && err.message) ? err.message : String(err);
            if (err && err.name === 'NotAllowedError' && st.permission === P_NOT_DETERMINED) {
                setError('motion permission: ' + msg + ' (waiting for the next tap)');
                attachGesture();
                return;
            }
            st.permission = P_DENIED;
            setError('motion permission: ' + msg);
            finishPermissionWaiters(P_DENIED, PERMISSION_DENIED, msg);
        });
    }
    function attachGesture() {
        if (st.gestureListener) return;
        st.gestureListener = onGesture;
        document.addEventListener('touchend', onGesture, true);
        document.addEventListener('click', onGesture, true);
        document.addEventListener('keyup', onGesture, true);
    }
    function detachGesture() {
        if (!st.gestureListener) return;
        document.removeEventListener('touchend', onGesture, true);
        document.removeEventListener('click', onGesture, true);
        document.removeEventListener('keyup', onGesture, true);
        st.gestureListener = null;
    }

    function requestPermission(t, cb) {
        var status = permissionOf(t);
        if (status === P_UNAVAILABLE) {
            setError(NAMES[t] + ' is not available in this browser');
            cb.call(CODEC_PERMISSION, encodePermission, permissionResult(t, P_UNAVAILABLE, NOT_AVAILABLE, st.lastError));
            cb.release();
            return NOT_AVAILABLE;
        }
        if (status !== P_NOT_DETERMINED) {
            var err = status === P_GRANTED ? OK : PERMISSION_DENIED;
            if (err !== OK) setError('motion access was refused; the player can allow it again in Safari\'s settings for this site');
            cb.call(CODEC_PERMISSION, encodePermission, permissionResult(t, status, err, err === OK ? '' : st.lastError));
            cb.release();
            return err;
        }
        st.permissionWaiting.push({ type: t, cb: cb });
        attachGesture();
        return OK;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // GML entry points (externalName of every extension function)
    // -----------------------------------------------------------------------------------------------------------------

    function readType(ab, len) { var r = new Reader(ab, len); return r.s32(); }

    window.__EXT_NATIVE__GMSensors_invocation_handler = function (ab, len) { init(); return invocationHandler(ab, len); };

    window.__EXT_NATIVE__sensors_get_version = function () { return VERSION; };
    window.__EXT_NATIVE__sensors_last_error = function () { return st.lastError; };

    window.__EXT_NATIVE__sensors_shutdown = function () {
        init();
        for (var t = 0; t < T_COUNT; t++) {
            var cb = st.sensors[t].callback;
            stopSensor(t);
            if (cb) cb.release();
        }
        for (var g = 0; g < G_COUNT; g++) stopGesture(g);
        detachGesture();
        finishPermissionWaiters(P_DENIED, FAILED, 'GMSensors shut down');
        return 0;
    };

    window.__EXT_NATIVE__sensors_is_available = function (ab, len) {
        init();
        var t = readType(ab, len);
        return (validType(t) && isAvailable(t)) ? 1 : 0;
    };

    window.__EXT_NATIVE__sensors_get_info = function (ab, len, rab, rlen) {
        init();
        var t = readType(ab, len);
        var ok = validType(t);
        var av = ok && isAvailable(t);
        var src = '';
        if (av) {
            if (t === T_ATTITUDE) src = 'DeviceOrientationEvent';
            else if (t === T_MAG || t === T_LIGHT) src = 'Generic Sensor API';
            else src = 'DeviceMotionEvent';
        }
        var s = new ByteSink();
        encodeInfo(s, { type: ok ? t : 0, available: av, name: av ? NAMES[t] : '', vendor: '', source: src,
                        max_range: 0, resolution: 0, max_rate: (av && t !== T_LIGHT) ? 60 : 0, power: 0,
                        permission: ok ? permissionOf(t) : P_UNAVAILABLE });
        return writeOut(s, rab, rlen);
    };

    window.__EXT_NATIVE__sensors_get_permission = function (ab, len) {
        init();
        var t = readType(ab, len);
        return validType(t) ? permissionOf(t) : P_UNAVAILABLE;
    };

    window.__EXT_NATIVE__sensors_request_permission = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var t = r.s32();
        var cb = new GMFunction(r.u64());
        if (!validType(t)) {
            setError('unknown SensorType ' + t);
            cb.call(CODEC_PERMISSION, encodePermission, permissionResult(0, P_UNAVAILABLE, INVALID_ARGUMENT, st.lastError));
            cb.release();
            return INVALID_ARGUMENT;
        }
        for (var i = 0; i < st.permissionWaiting.length; i++) {
            if (st.permissionWaiting[i].type === t) {
                setError('a permission request for ' + NAMES[t] + ' is already waiting');
                cb.call(CODEC_PERMISSION, encodePermission, permissionResult(t, P_NOT_DETERMINED, BUSY, st.lastError));
                cb.release();
                return BUSY;
            }
        }
        return requestPermission(t, cb);
    };

    window.__EXT_NATIVE__sensors_start = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var t = r.s32();
        var rate = r.f64();
        var cb = r.u8() ? new GMFunction(r.u64()) : null;
        var res;
        if (!validType(t) || !(rate >= 0)) {
            setError(!validType(t) ? ('unknown SensorType ' + t) : 'rate_hz must be 0 or more');
            res = INVALID_ARGUMENT;
        }
        else res = startSensor(t, rate, cb);
        if (res !== OK && cb) {
            var e = emptyReading(validType(t) ? t : 0); e.error = res; e.timestamp = now();
            cb.call(CODEC_READING, encodeReading, e);
            cb.release();
        }
        return res;
    };

    window.__EXT_NATIVE__sensors_stop = function (ab, len) {
        init();
        var t = readType(ab, len);
        if (!validType(t)) { setError('unknown SensorType ' + t); return INVALID_ARGUMENT; }
        var s = st.sensors[t];
        if (!s.running) return NOT_RUNNING;
        var cb = s.callback;
        stopSensor(t);
        if (cb) cb.release();
        return OK;
    };

    window.__EXT_NATIVE__sensors_stop_all = function () {
        init();
        for (var t = 0; t < T_COUNT; t++) {
            var cb = st.sensors[t].callback;
            if (st.sensors[t].running) stopSensor(t);
            if (cb) cb.release();
        }
        for (var g = 0; g < G_COUNT; g++) stopGesture(g);
        return 0;
    };

    window.__EXT_NATIVE__sensors_is_running = function (ab, len) {
        init();
        var t = readType(ab, len);
        return (validType(t) && st.sensors[t].running) ? 1 : 0;
    };

    window.__EXT_NATIVE__sensors_get_rate = function (ab, len) {
        init();
        var t = readType(ab, len);
        if (!validType(t)) return 0;
        var s = st.sensors[t];
        if (!s.running || s.lastSampleTime < 0 || now() - s.lastSampleTime > 2) return 0;
        if (s.measuredRate > 0) return s.measuredRate;
        // no full second yet: what the samples so far say
        var span = s.lastDelivered - s.rateWindowStart;
        return (s.rateWindowCount > 0 && span > 0) ? s.rateWindowCount / span : 0;
    };

    window.__EXT_NATIVE__sensors_get = function (ab, len, rab, rlen) {
        init();
        var t = readType(ab, len);
        var s = new ByteSink();
        encodeReading(s, validType(t) ? st.sensors[t].latest : emptyReading(0));
        return writeOut(s, rab, rlen);
    };

    window.__EXT_NATIVE__sensors_get_value = function (ab, len) {
        init();
        var rd = new Reader(ab, len);
        var t = rd.s32(), axis = rd.s32();
        if (!validType(t)) return 0;
        var r = st.sensors[t].latest;
        switch (axis) {
            case 0: return r.x;
            case 1: return r.y;
            case 2: return r.z;
            case 3: return r.w;
            case 4: return r.azimuth;
            case 5: return r.pitch;
            case 6: return r.roll;
            case 7: return r.accuracy;
            case 8: return r.timestamp;
            case 9: return r.count;
            default: return 0;
        }
    };

    window.__EXT_NATIVE__sensors_set_axes = function (ab, len) {
        init();
        var a = readType(ab, len);
        st.axes = (a === 0) ? 0 : 1;
        return 0;
    };

    window.__EXT_NATIVE__sensors_get_axes = function () { init(); return st.axes; };

    window.__EXT_NATIVE__sensors_set_screen_rotation = function (deg) {
        init();
        deg = Math.round(+deg || 0);
        st.forcedRotation = (deg < 0) ? -1 : (((Math.round(deg / 90) * 90) % 360 + 360) % 360);
        return 0;
    };

    window.__EXT_NATIVE__sensors_get_screen_rotation = function () { init(); return screenRotation(); };

    window.__EXT_NATIVE__sensors_gesture_start = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var g = r.s32(), sensitivity = r.f64(), cooldown = r.f64(), cb = new GMFunction(r.u64()), res;
        if (!validGesture(g) || !(sensitivity >= 0 && sensitivity <= 1)) {
            if (validGesture(g)) stopGesture(g);
            setError(!validGesture(g) ? ('unknown SensorsGesture ' + g) : 'sensitivity must be 0 to 1');
            res = INVALID_ARGUMENT;
        }
        else res = startGesture(g, sensitivity, cooldown, cb);
        if (res !== OK) {
            cb.call(CODEC_GESTURE, encodeGesture, gestureError(g, res));
            cb.release();
        }
        return res;
    };

    window.__EXT_NATIVE__sensors_gesture_stop = function (ab, len) {
        init();
        var g = readType(ab, len);
        if (!validGesture(g)) { setError('unknown SensorsGesture ' + g); return INVALID_ARGUMENT; }
        if (!st.gestures[g].running) return NOT_RUNNING;
        stopGesture(g);
        return OK;
    };

    window.__EXT_NATIVE__sensors_gesture_is_available = function (ab, len) {
        init();
        var g = readType(ab, len);
        return (validGesture(g) && isAvailable(GESTURE_SENSORS[g])) ? 1 : 0;
    };

    window.__EXT_NATIVE__sensors_gesture_is_running = function (ab, len) {
        init();
        var g = readType(ab, len);
        return (validGesture(g) && st.gestures[g].running) ? 1 : 0;
    };

    window.__EXT_NATIVE__sensors_gesture_recenter = function () { init(); st.gestures[G_TILT].state[sn_gestures.READY] = 0; return 0; };

    window.__EXT_NATIVE__sensors_gesture_touch = function () { init(); st.gestures[G_BACK_TAP].state[sn_gestures.TOUCHED] = 1; return 0; };

    window.__EXT_NATIVE__sensors_gesture_simulate = function (on) {
        init();
        on = !!on;
        if (st.simulate === on) return 0;
        for (var g = 0; g < G_COUNT; g++) stopGesture(g);
        st.simulate = on;
        return 0;
    };

    window.__EXT_NATIVE__sensors_gesture_feed = function (ab, len) {
        init();
        var r = new Reader(ab, len);
        var g = r.s32(), t = r.f64(), x = r.f64(), y = r.f64(), z = r.f64();
        if (!validGesture(g) || !st.simulate) {
            setError(st.simulate ? ('unknown SensorsGesture ' + g) : 'call sensors_gesture_simulate(true) first');
            return INVALID_ARGUMENT;
        }
        if (!st.gestures[g].running) return NOT_RUNNING;
        stepGesture(g, t, x, y, z);
        return OK;
    };
})();
