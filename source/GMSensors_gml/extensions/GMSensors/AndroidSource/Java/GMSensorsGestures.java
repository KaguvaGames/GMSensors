// Made by tools/gen_gestures.py from source/src/shared/gestures.core: do not edit.
package ${YYAndroidPackageName};

final class GMSensorsGestures {

    private GMSensorsGestures() { }

    static final int GS_SIZE = 40;
    // shared by all detectors
    static final int S_SENS = 0;        // sensitivity 0..1
    static final int S_COOL = 1;        // cool-down, seconds
    static final int S_READY = 2;       // 0: the next sample starts everything afresh
    static final int S_TIME = 3;        // last sample's time
    static final int S_LAST = 4;        // time of the last event
    // back tap
    static final int T_LX = 5; static final int T_LY = 6; static final int T_LZ = 7;       // fast low-pass: what is left over is the knock
    static final int T_SX = 8; static final int T_SY = 9; static final int T_SZ = 10;      // slow low-pass: gravity
    static final int T_NOISE = 11;      // average shake left over by the fast low-pass
    static final int T_MOVE = 12;       // average movement (walking, waving the phone about)
    static final int T_PHASE = 13;      // 1 while looking at a possible knock
    static final int T_ONSET = 14; static final int T_PEAKZ = 15; static final int T_PEAKL = 16; static final int T_FIRST = 17; static final int T_LONG = 18;
    static final int T_COUNT = 19;      // knocks so far in this group
    static final int T_TAP = 20;        // time of the last good knock
    static final int T_BLOCK = 21;      // nothing counts before this time
    static final int T_BEST = 22;       // strongest first push of the group, with its sign
    static final int T_TOUCHED = 23;    // the screen was touched since the last sample
    static final int T_STEP = 24;       // average time between samples
    // wave
    static final int W_NEAR = 5; static final int W_START = 6; static final int W_VALID = 7;
    // cover
    static final int C_BASE = 5; static final int C_DARK = 6; static final int C_TOLD = 7; static final int C_SINCE = 8; static final int C_LOW = 9;
    // tilt
    static final int L_X = 5; static final int L_Y = 6; static final int L_Z = 7; static final int L_SIDE0 = 8; static final int L_FWD0 = 9; static final int L_T0 = 10; static final int L_DIR = 11; static final int L_TURNED = 12;

    // Before the first sample. cooldown < 0: the gesture's own default
    static double gestureReset(double[] s, double gesture, double sensitivity, double cooldown)
    {
        for (int i = 0; i < GS_SIZE; i++) s[i] = 0;
        double k = sensitivity;
        if (!(k >= 0)) k = 0;
        if (k > 1) k = 1;
        double c = cooldown;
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
    static double backTapStep(double[] s, double[] o, double t, double x, double y, double z)
    {
        double dt = t - s[S_TIME];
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
        double hx = x - s[T_LX];
        double hy = y - s[T_LY];
        double hz = z - s[T_LZ];
        double a = dt / (0.02 + dt);
        s[T_LX] = s[T_LX] + hx * a; s[T_LY] = s[T_LY] + hy * a; s[T_LZ] = s[T_LZ] + hz * a;
        double b = dt / (0.5 + dt);
        double mx = s[T_LX] - s[T_SX];
        double my = s[T_LY] - s[T_SY];
        double mz = s[T_LZ] - s[T_SZ];
        s[T_SX] = s[T_SX] + mx * b; s[T_SY] = s[T_SY] + my * b; s[T_SZ] = s[T_SZ] + mz * b;

        double base = 6 / (1 + 3 * s[S_SENS]);
        s[T_STEP] = s[T_STEP] + (dt - s[T_STEP]) * b;
        if (s[T_STEP] > 0.0115) base = base * 0.65;      // slow sensors (browsers: 60 Hz) smear a knock out
        double bar = base;
        if (5 * s[T_NOISE] > bar) bar = 5 * s[T_NOISE];
        if (1.5 * s[T_MOVE] > bar) bar = 1.5 * s[T_MOVE];
        double push = Math.abs(hz);
        double side = Math.sqrt(hx * hx + hy * hy);
        double all = Math.sqrt(hz * hz + side * side);
        double calm = all;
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
            double age = t - s[T_ONSET];
            if (age < 0.045)
            {
                if (push > s[T_PEAKZ]) s[T_PEAKZ] = push;
                if (side > s[T_PEAKL]) s[T_PEAKL] = side;
            }
            else if (age < 0.095)
            {
                double most = s[T_PEAKZ];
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
            double n = s[T_COUNT];
            s[T_COUNT] = 0;
            if (t - s[S_LAST] < s[S_COOL]) return 0;
            s[S_LAST] = t;
            o[0] = 1; o[1] = n; o[2] = 0; o[3] = s[T_BEST]; o[4] = s[T_TAP];
            return 1;
        }
        return 0;
    }

    // A hand passing over the proximity sensor: near, and far again soon. Resting a hand on it, a pocket or a call is not.
    static double waveStep(double[] s, double[] o, double t, double near)
    {
        double now = 0;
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
        double held = t - s[W_START];
        if (held < 0.015 || held > 0.3 + 0.8 * s[S_SENS]) return 0;
        if (t - s[S_LAST] < s[S_COOL]) return 0;
        s[S_LAST] = t;
        o[0] = 1; o[1] = 1; o[2] = 0; o[3] = held; o[4] = t;
        return 1;
    }

    // The light falls to a fraction of what it was a moment ago (covered), and comes back (uncovered). A slow sunset moves
    // the usual level along with it. A room already dark has nothing to cover.
    static double coverStep(double[] s, double[] o, double t, double lux)
    {
        if (s[S_READY] == 0)
        {
            s[S_READY] = 1; s[S_TIME] = t; s[C_BASE] = lux; s[C_DARK] = 0; s[C_TOLD] = 0;
            return 0;
        }
        double dt = t - s[S_TIME];
        if (dt < 0) dt = 0;
        s[S_TIME] = t;
        double ratio = 0.1 + 0.4 * s[S_SENS];
        double least = 22 - 20 * s[S_SENS];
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
        double back = 1.6 * ratio;
        if (back > 0.7) back = 0.7;
        back = back * s[C_BASE];
        if (t - s[C_SINCE] > 10)
        {
            double dim = 4 * s[C_LOW];                      // dark for long: the light may come back weaker than before
            if (dim < least) dim = least;
            if (dim < back) back = dim;
        }
        if (lux < back) return 0;
        double was = s[C_BASE];
        s[C_DARK] = 0; s[C_BASE] = lux;
        if (s[C_TOLD] == 0) return 0;
        s[C_TOLD] = 0; s[S_LAST] = t;
        o[0] = 0; o[1] = 0; o[2] = 0; o[3] = lux / was; o[4] = t;
        return 1;
    }

    // Leaning the device away from how it was held when the detector started (its level). x, y, z: the accelerometer.
    static double tiltStep(double[] s, double[] o, double t, double x, double y, double z)
    {
        double size = Math.sqrt(x * x + y * y + z * z);
        double dt = t - s[S_TIME];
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
        double a = dt / (0.15 + dt);
        s[L_X] = s[L_X] + (x - s[L_X]) * a; s[L_Y] = s[L_Y] + (y - s[L_Y]) * a; s[L_Z] = s[L_Z] + (z - s[L_Z]) * a;
        double flat = Math.sqrt(s[L_Y] * s[L_Y] + s[L_Z] * s[L_Z]);
        double sideways = Math.atan2(s[L_X], flat) * 57.29577951308232;
        double lean = Math.atan2(s[L_Y], s[L_Z]) * 57.29577951308232;
        if (s[L_TURNED] == 0)
        {
            if (t - s[L_T0] < 0.4) return 0;
            s[L_TURNED] = 1; s[L_SIDE0] = sideways; s[L_FWD0] = lean;
            return 0;
        }
        double dside = sideways - s[L_SIDE0];
        double dlean = lean - s[L_FWD0];
        if (dlean > 180) dlean = dlean - 360;
        if (dlean < -180) dlean = dlean + 360;
        if (flat < 3) dlean = 0;                         // standing on its edge: no up or down left to lean
        double bar = 30 - 24 * s[S_SENS];
        double along = 0;
        if (s[L_DIR] == 0)
        {
            double dir = 0;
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
    static double gestureStep(double gesture, double[] s, double[] o, double t, double x, double y, double z)
    {
        if (gesture == 0) return backTapStep(s, o, t, x, y, z);
        if (gesture == 1) return waveStep(s, o, t, x);
        if (gesture == 2) return coverStep(s, o, t, x);
        return tiltStep(s, o, t, x, y, z);
    }
}
