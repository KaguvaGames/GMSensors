package ${YYAndroidPackageName};

import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.hardware.Sensor;
import android.hardware.SensorEvent;
import android.hardware.SensorEventListener;
import android.hardware.SensorManager;
import android.os.Build;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.SystemClock;
import android.view.Display;
import android.view.MotionEvent;
import android.view.WindowManager;

import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/**
 * GMSensors on Android: SensorManager.
 *
 * Sensor events arrive on one HandlerThread ("GMSensors"); every field they touch is guarded by {@link #lock}.
 * Callbacks go through GMFunction.call, which is thread-safe and runs them on the game thread next frame.
 * Running sensors are unregistered while the activity is paused and registered again when it resumes.
 */
public class GMSensors extends GMSensorsInternal {

    private static final String VERSION = "GMSensors 1.1.0 (Android)";
    private static final int TYPE_COUNT = 11;
    private static final int PERMISSION_REQUEST = 0x5E45;            // a 16-bit code no other extension uses
    private static final String PREFS = "GMSensors";
    private static final String PREF_ASKED = "asked_activity_recognition";
    private static final String ACTIVITY_RECOGNITION = "android.permission.ACTIVITY_RECOGNITION";
    private static final double NS = 1e-9;

    // SensorType -> what feeds it here
    private static final int[] ANDROID_TYPES = {
        Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_GYROSCOPE, Sensor.TYPE_MAGNETIC_FIELD, Sensor.TYPE_GRAVITY,
        Sensor.TYPE_LINEAR_ACCELERATION, Sensor.TYPE_ROTATION_VECTOR, Sensor.TYPE_PRESSURE, Sensor.TYPE_PROXIMITY,
        Sensor.TYPE_LIGHT, Sensor.TYPE_STEP_COUNTER, Sensor.TYPE_STEP_DETECTOR
    };

    private final Object lock = new Object();

    private SensorManager manager;              // null until the activity exists
    private HandlerThread thread;
    private Handler handler;
    private boolean paused;

    private String lastError = "";
    private SensorsAxes axes = SensorsAxes.Screen;
    private int forcedRotation = -1;            // -1: follow the display
    private int displayRotation;                // degrees
    private long displayRotationCheckedNs;

    private final Slot[] slots = new Slot[TYPE_COUNT];
    private final List<PermissionWaiter> permissionWaiting = new ArrayList<>();

    private static final class PermissionWaiter {
        final SensorType type;
        final GMFunction callback;
        PermissionWaiter(SensorType type, GMFunction callback) { this.type = type; this.callback = callback; }
    }

    /** One sensor type: its state while running and its latest reading. */
    private final class Slot implements SensorEventListener {
        final SensorType type;
        Sensor sensor;                          // null when the device has none
        boolean running;
        boolean registered;
        double rate;
        GMFunction callback;
        SensorsReading latest;
        long count;
        double lastDelivered = -1;
        double windowStart = -1;
        int windowCount;
        double measuredRate;
        double lastSampleTime = -1;
        // bases, reset at each sensors_start
        double baseAltitude = Double.NaN;
        double baseSteps = Double.NaN;
        long stepsDetected;

        Slot(SensorType type) {
            this.type = type;
            this.latest = emptyReading(type, SensorsError.Ok);
        }

        @Override
        public void onSensorChanged(SensorEvent e) { handleEvent(this, e); }

        @Override
        public void onAccuracyChanged(Sensor s, int accuracy) { }
    }

    // SensorsGesture -> the sensor it watches, and its speed (SensorManager microseconds)
    private static final int GESTURE_COUNT = 4, BACK_TAP = 0, WAVE = 1, COVER = 2, TILT = 3;
    private static final SensorType[] GESTURE_SENSORS = {
        SensorType.Accelerometer, SensorType.Proximity, SensorType.Light, SensorType.Accelerometer
    };
    private static final int[] GESTURE_PERIOD_US = { 5000, SensorManager.SENSOR_DELAY_FASTEST, SensorManager.SENSOR_DELAY_FASTEST, 20000 };

    private final Gesture[] gestures = new Gesture[GESTURE_COUNT];
    private boolean simulate;

    /** One running gesture: its own registration, so sensors_start on the same sensor is not disturbed. */
    private final class Gesture implements SensorEventListener {
        final int index;
        boolean running;
        boolean registered;
        GMFunction callback;
        final double[] state = new double[GMSensorsGestures.GS_SIZE];
        final double[] out = new double[5];

        Gesture(int index) { this.index = index; }

        @Override
        public void onSensorChanged(SensorEvent e) { handleGestureSample(this, e); }

        @Override
        public void onAccuracyChanged(Sensor s, int accuracy) { }
    }

    public GMSensors() {
        for (int i = 0; i < GESTURE_COUNT; i++) gestures[i] = new Gesture(i);
        for (int i = 0; i < TYPE_COUNT; i++) slots[i] = new Slot(SensorType.from(i));
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Set-up
    // -----------------------------------------------------------------------------------------------------------------

    /** Finds the SensorManager and the sensors once the activity exists. Caller holds the lock. */
    private boolean ensureInit() {
        if (manager != null) return true;
        Activity activity = RunnerActivity.CurrentActivity;
        if (activity == null) return false;
        SensorManager sm = (SensorManager) activity.getSystemService(Context.SENSOR_SERVICE);
        if (sm == null) return false;
        manager = sm;
        for (int i = 0; i < TYPE_COUNT; i++) {
            Sensor s = sm.getDefaultSensor(ANDROID_TYPES[i]);
            if (s == null && i == SensorType.Attitude.value()) {
                s = sm.getDefaultSensor(Sensor.TYPE_GAME_ROTATION_VECTOR);   // no compass: heading is relative
            }
            slots[i].sensor = s;
        }
        thread = new HandlerThread("GMSensors");
        thread.start();
        handler = new Handler(thread.getLooper());
        refreshDisplayRotation();
        return true;
    }

    private static boolean valid(SensorType t) { return t != null; }

    private static SensorsReading emptyReading(SensorType t, SensorsError error) {
        return new SensorsReading(t != null ? t : SensorType.Accelerometer, error, 0, 0, 0, 0, 0, 0, 0,
                                  SensorsAccuracy.Unknown, 0, 0);
    }

    private static boolean needsActivityPermission(SensorType t) {
        return (t == SensorType.StepCounter || t == SensorType.StepDetector) && Build.VERSION.SDK_INT >= 29;
    }

    /** Sensors that stream at a rate (the others report changes). */
    private static boolean continuous(SensorType t) {
        return t.value() <= SensorType.Pressure.value();
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Permissions: only the step sensors need one ("physical activity", Android 10+)
    // -----------------------------------------------------------------------------------------------------------------

    /** Caller holds the lock and has called ensureInit. */
    private SensorsPermission permissionOf(SensorType t) {
        Slot s = slots[t.value()];
        if (s.sensor == null) return SensorsPermission.Unavailable;
        if (!needsActivityPermission(t)) return SensorsPermission.Granted;
        Activity a = RunnerActivity.CurrentActivity;
        if (a == null) return SensorsPermission.NotDetermined;
        if (a.checkSelfPermission(ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED) return SensorsPermission.Granted;
        SharedPreferences p = a.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        return p.getBoolean(PREF_ASKED, false) ? SensorsPermission.Denied : SensorsPermission.NotDetermined;
    }

    private static SensorsPermissionResult permissionResult(SensorType t, SensorsPermission status, SensorsError err, String msg) {
        return new SensorsPermissionResult(t != null ? t : SensorType.Accelerometer, status == SensorsPermission.Granted,
                                           status, err, msg != null ? msg : "");
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        if (requestCode != PERMISSION_REQUEST) return;
        boolean granted = false;
        if (permissions != null && grantResults != null) {
            for (int i = 0; i < permissions.length && i < grantResults.length; i++) {
                if (ACTIVITY_RECOGNITION.equals(permissions[i])) granted = grantResults[i] == PackageManager.PERMISSION_GRANTED;
            }
        }
        final String denied = "the player did not allow physical activity access";
        List<PermissionWaiter> list;
        synchronized (lock) {
            list = new ArrayList<>(permissionWaiting);
            permissionWaiting.clear();
            if (!granted) lastError = denied;
        }
        for (PermissionWaiter w : list) {
            w.callback.call(permissionResult(w.type, granted ? SensorsPermission.Granted : SensorsPermission.Denied,
                                             granted ? SensorsError.Ok : SensorsError.PermissionDenied, granted ? "" : denied));
            w.callback.release();
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Axes
    // -----------------------------------------------------------------------------------------------------------------

    /** The display's rotation in degrees (Surface.ROTATION_0..270). Caller holds the lock. */
    private void refreshDisplayRotation() {
        displayRotationCheckedNs = SystemClock.elapsedRealtimeNanos();
        Activity a = RunnerActivity.CurrentActivity;
        if (a == null) return;
        try {
            Display d;
            if (Build.VERSION.SDK_INT >= 30) d = a.getDisplay();
            else d = ((WindowManager) a.getSystemService(Context.WINDOW_SERVICE)).getDefaultDisplay();
            if (d != null) displayRotation = d.getRotation() * 90;
        } catch (RuntimeException ignored) {
            // keep the last value
        }
    }

    private void refreshDisplayRotationLocked() {
        synchronized (lock) { refreshDisplayRotation(); }
    }

    private int rotationInUse() {
        return forcedRotation >= 0 ? forcedRotation : displayRotation;
    }

    /** Device axes -> screen axes: v_screen = Rz(theta) v_device. */
    private static void remap(double[] v, int th) {
        double x = v[0], y = v[1];
        switch (th) {
            case 90: v[0] = -y; v[1] = x; break;
            case 180: v[0] = -x; v[1] = -y; break;
            case 270: v[0] = y; v[1] = -x; break;
            default: break;
        }
    }

    /**
     * m: device -> world (x east, y north, z up), row major. Applies the screen rotation (R_ws = R_wd * Rz(-theta)),
     * then writes the quaternion and getOrientation's angles to out (x, y, z, w, azimuth, pitch, roll).
     */
    private static void finishAttitude(float[] mf, int th, double[] out) {
        double[] m = new double[9];
        for (int i = 0; i < 9; i++) m[i] = mf[i];
        if (th != 0) {
            double c = Math.cos(Math.toRadians(-th)), s = Math.sin(Math.toRadians(-th));
            for (int i = 0; i < 3; i++) {
                double a = m[i * 3], b = m[i * 3 + 1];
                m[i * 3] = a * c + b * s;
                m[i * 3 + 1] = -a * s + b * c;
            }
        }
        double tr = m[0] + m[4] + m[8], qw, qx, qy, qz, S;
        if (tr > 0) { S = Math.sqrt(tr + 1) * 2; qw = 0.25 * S; qx = (m[7] - m[5]) / S; qy = (m[2] - m[6]) / S; qz = (m[3] - m[1]) / S; }
        else if (m[0] > m[4] && m[0] > m[8]) { S = Math.sqrt(1 + m[0] - m[4] - m[8]) * 2; qw = (m[7] - m[5]) / S; qx = 0.25 * S; qy = (m[1] + m[3]) / S; qz = (m[2] + m[6]) / S; }
        else if (m[4] > m[8]) { S = Math.sqrt(1 + m[4] - m[0] - m[8]) * 2; qw = (m[2] - m[6]) / S; qx = (m[1] + m[3]) / S; qy = 0.25 * S; qz = (m[5] + m[7]) / S; }
        else { S = Math.sqrt(1 + m[8] - m[0] - m[4]) * 2; qw = (m[3] - m[1]) / S; qx = (m[2] + m[6]) / S; qy = (m[5] + m[7]) / S; qz = 0.25 * S; }
        if (qw < 0) { qw = -qw; qx = -qx; qy = -qy; qz = -qz; }
        out[0] = qx; out[1] = qy; out[2] = qz; out[3] = qw;
        double az = Math.toDegrees(Math.atan2(m[1], m[4]));
        out[4] = ((az % 360) + 360) % 360;
        out[5] = Math.toDegrees(Math.asin(Math.max(-1, Math.min(1, -m[7]))));
        out[6] = Math.toDegrees(Math.atan2(-m[6], m[8]));
    }

    private static SensorsAccuracy accuracyOf(int a) {
        SensorsAccuracy r = SensorsAccuracy.from(a);
        return r != null ? r : SensorsAccuracy.Unknown;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Events (sensor thread)
    // -----------------------------------------------------------------------------------------------------------------

    private void handleEvent(Slot s, SensorEvent e) {
        GMFunction cb;
        SensorsReading r;
        synchronized (lock) {
            if (!s.running || e.values == null || e.values.length == 0) return;
            double ts = e.timestamp * NS;
            SensorType t = s.type;
            // the hardware's speed is only a hint: drop samples to stay near the requested rate
            if (continuous(t) && s.rate > 0 && s.lastDelivered >= 0 && ts - s.lastDelivered < 0.9 / s.rate) return;

            long nowNs = SystemClock.elapsedRealtimeNanos();
            if (nowNs - displayRotationCheckedNs > 250_000_000L) refreshDisplayRotation();
            int th = axes == SensorsAxes.Screen ? rotationInUse() : 0;

            double x = 0, y = 0, z = 0, w = 0, az = 0, pitch = 0, roll = 0;
            SensorsAccuracy acc = accuracyOf(e.accuracy);
            switch (t) {
                case Accelerometer: case Gyroscope: case Magnetometer: case Gravity: case LinearAcceleration: {
                    double[] v = { e.values[0], e.values.length > 1 ? e.values[1] : 0, e.values.length > 2 ? e.values[2] : 0 };
                    remap(v, th);
                    x = v[0]; y = v[1]; z = v[2];
                    break;
                }
                case Attitude: {
                    float[] m = new float[9];
                    try {
                        SensorManager.getRotationMatrixFromVector(m, e.values);
                    } catch (IllegalArgumentException ex) {
                        return;
                    }
                    double[] o = new double[7];
                    finishAttitude(m, th, o);
                    x = o[0]; y = o[1]; z = o[2]; w = o[3]; az = o[4]; pitch = o[5]; roll = o[6];
                    if (s.sensor != null && s.sensor.getType() == Sensor.TYPE_GAME_ROTATION_VECTOR) acc = SensorsAccuracy.Low;
                    break;
                }
                case Pressure: {
                    x = e.values[0];
                    double alt = SensorManager.getAltitude(SensorManager.PRESSURE_STANDARD_ATMOSPHERE, e.values[0]);
                    if (Double.isNaN(s.baseAltitude)) s.baseAltitude = alt;
                    y = alt - s.baseAltitude;
                    break;
                }
                case Proximity: {
                    x = e.values[0];
                    double far = s.sensor != null ? Math.min(s.sensor.getMaximumRange(), 5.0) : 5.0;
                    y = x < far ? 1 : 0;
                    break;
                }
                case Light:
                    x = e.values[0];
                    break;
                case StepCounter: {
                    double total = e.values[0];                  // steps since the device booted
                    if (Double.isNaN(s.baseSteps)) s.baseSteps = total;
                    x = total - s.baseSteps;
                    break;
                }
                case StepDetector:
                    s.stepsDetected++;
                    x = s.stepsDetected;
                    break;
                default:
                    return;
            }
            // rate of the samples delivered, in one-second windows
            if (s.windowStart < 0) s.windowStart = ts;            // the first sample opens the window, it isn't in it
            else s.windowCount++;
            if (ts - s.windowStart >= 1) {
                s.measuredRate = s.windowCount / (ts - s.windowStart);
                s.windowStart = ts;
                s.windowCount = 0;
            }
            s.lastDelivered = ts;
            s.lastSampleTime = nowNs * NS;
            s.count++;
            r = new SensorsReading(t, SensorsError.Ok, x, y, z, w, az, pitch, roll, acc, ts, (double) s.count);
            s.latest = r;
            cb = s.callback;
        }
        if (cb != null) cb.call(r);
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Register / unregister (caller holds the lock)
    // -----------------------------------------------------------------------------------------------------------------

    private static int periodUs(double rate) {
        if (rate <= 0) return SensorManager.SENSOR_DELAY_FASTEST;     // 0 us
        return (int) Math.max(0, Math.min(1e6 / rate, 1e6));
    }

    private boolean register(Slot s) {
        if (manager == null || s.sensor == null || handler == null) return false;
        try {
            return manager.registerListener(s, s.sensor, periodUs(s.rate), handler);
        } catch (SecurityException ex) {
            // faster than 200 Hz needs HIGH_SAMPLING_RATE_SENSORS (Android 12+): fall back to 200 Hz
            return manager.registerListener(s, s.sensor, 5000, handler);
        }
    }

    private void unregister(Slot s) {
        if (s.registered && manager != null) manager.unregisterListener(s);
        s.registered = false;
    }

    /** Stops a slot and hands back its callback for the caller to release outside the lock. */
    private GMFunction stopSlot(Slot s) {
        unregister(s);
        s.running = false;
        s.measuredRate = 0;
        GMFunction cb = s.callback;
        s.callback = null;
        return cb;
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Lifecycle
    // -----------------------------------------------------------------------------------------------------------------

    @Override
    public void onPause() {
        synchronized (lock) {
            paused = true;
            for (Slot s : slots) if (s.running) unregister(s);
            for (Gesture g : gestures) if (g.running) unregisterGesture(g);
        }
    }

    @Override
    public void onResume() {
        synchronized (lock) {
            paused = false;
            if (manager != null) refreshDisplayRotation();
            for (Slot s : slots) {
                if (s.running && !s.registered) {
                    s.lastDelivered = -1; s.windowStart = -1; s.windowCount = 0;
                    s.registered = register(s);
                }
            }
            for (Gesture g : gestures) {
                if (!g.running || simulate) continue;
                if (g.index == WAVE) g.state[GMSensorsGestures.S_READY] = 0;     // what was near may be gone by now
                g.registered = registerGesture(g);
            }
        }
    }

    /** Every touch shakes the phone a little: BackTap must not take it for a knock. */
    @Override
    public boolean onTouchEvent(MotionEvent e) {
        int a = e.getActionMasked();
        if (a != MotionEvent.ACTION_MOVE) sensors_gesture_touch();
        return false;
    }

    @Override
    public void onConfigurationChanged(Configuration newConfig) {
        if (handler != null) handler.post(this::refreshDisplayRotationLocked);
    }

    @Override
    public void onDestroy() {
        sensors_shutdown();
        synchronized (lock) {
            if (thread != null) thread.quitSafely();
            thread = null;
            handler = null;
            manager = null;
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Library
    // -----------------------------------------------------------------------------------------------------------------

    @Override
    public String sensors_get_version() { return VERSION; }

    @Override
    public String sensors_last_error() {
        synchronized (lock) { return lastError; }
    }

    @Override
    public void sensors_shutdown() {
        List<GMFunction> release = new ArrayList<>();
        List<PermissionWaiter> waiting;
        synchronized (lock) {
            for (Slot s : slots) {
                GMFunction cb = stopSlot(s);
                if (cb != null) release.add(cb);
            }
            waiting = new ArrayList<>(permissionWaiting);
            permissionWaiting.clear();
        }
        for (GMFunction f : release) f.release();
        for (PermissionWaiter w : waiting) {
            w.callback.call(permissionResult(w.type, SensorsPermission.NotDetermined, SensorsError.Failed, "GMSensors shut down"));
            w.callback.release();
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Discovery and permissions
    // -----------------------------------------------------------------------------------------------------------------

    @Override
    public boolean sensors_is_available(SensorType type) {
        if (!valid(type)) return false;
        synchronized (lock) {
            return ensureInit() && slots[type.value()].sensor != null;
        }
    }

    @Override
    public SensorsInfo sensors_get_info(SensorType type) {
        synchronized (lock) {
            if (!valid(type) || !ensureInit() || slots[type.value()].sensor == null) {
                return new SensorsInfo(valid(type) ? type : SensorType.Accelerometer, false, "", "", "", 0, 0, 0, 0,
                                       SensorsPermission.Unavailable);
            }
            Sensor s = slots[type.value()].sensor;
            int minDelay = s.getMinDelay();                       // us; 0 = reports only changes
            double maxRate = minDelay > 0 ? 1e6 / minDelay : 0;
            return new SensorsInfo(type, true, nz(s.getName()), nz(s.getVendor()), "SensorManager",
                                   s.getMaximumRange(), s.getResolution(), maxRate, s.getPower(), permissionOf(type));
        }
    }

    private static String nz(String s) { return s != null ? s : ""; }

    @Override
    public int sensors_get_permission(SensorType type) {
        if (!valid(type)) return SensorsPermission.Unavailable.value();
        synchronized (lock) {
            if (!ensureInit()) return SensorsPermission.NotDetermined.value();
            return permissionOf(type).value();
        }
    }

    @Override
    public int sensors_request_permission(SensorType type, GMFunction callback) {
        SensorsPermissionResult now = null;
        SensorsError err = SensorsError.Ok;
        boolean ask = false;
        final Activity activity = RunnerActivity.CurrentActivity;
        synchronized (lock) {
            if (!valid(type)) {
                lastError = "unknown SensorType";
                err = SensorsError.InvalidArgument;
                now = permissionResult(null, SensorsPermission.Unavailable, err, lastError);
            }
            else if (activity == null || !ensureInit()) {
                lastError = "the game activity is not available yet";
                err = SensorsError.NoActivity;
                now = permissionResult(type, SensorsPermission.NotDetermined, err, lastError);
            }
            else {
                SensorsPermission st = permissionOf(type);
                if (st == SensorsPermission.Unavailable) {
                    lastError = type.name() + " is not available on this device";
                    err = SensorsError.NotAvailable;
                    now = permissionResult(type, st, err, lastError);
                }
                else if (st == SensorsPermission.Granted) {
                    now = permissionResult(type, st, SensorsError.Ok, "");
                }
                else {
                    boolean busy = false;
                    for (PermissionWaiter w : permissionWaiting) if (w.type == type) busy = true;
                    if (busy) {
                        lastError = "a permission request for " + type.name() + " is already waiting";
                        err = SensorsError.Busy;
                        now = permissionResult(type, st, err, lastError);
                    }
                    else {
                        // Denied before: Android shows the prompt again unless the player chose "don't ask again";
                        // then onRequestPermissionsResult answers at once with a denial.
                        ask = permissionWaiting.isEmpty();
                        permissionWaiting.add(new PermissionWaiter(type, callback));
                    }
                }
            }
        }
        if (now != null) {
            callback.call(now);
            callback.release();
            return err.value();
        }
        if (ask) {
            activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putBoolean(PREF_ASKED, true).apply();
            activity.runOnUiThread(() -> activity.requestPermissions(new String[] { ACTIVITY_RECOGNITION }, PERMISSION_REQUEST));
        }
        return SensorsError.Ok.value();
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Start / stop
    // -----------------------------------------------------------------------------------------------------------------

    @Override
    public int sensors_start(SensorType type, double rate_hz, Optional<GMFunction> callback) {
        GMFunction cb = callback != null && callback.isPresent() ? callback.get() : null;
        GMFunction old = null;
        SensorsError err = SensorsError.Ok;
        synchronized (lock) {
            if (!valid(type) || !(rate_hz >= 0)) {
                lastError = !valid(type) ? "unknown SensorType" : "rate_hz must be 0 or more";
                err = SensorsError.InvalidArgument;
            }
            else if (!ensureInit()) {
                lastError = "the game activity is not available yet";
                err = SensorsError.NoActivity;
            }
            else {
                Slot s = slots[type.value()];
                if (s.callback != null && s.callback != cb) old = s.callback;
                s.callback = null;
                SensorsPermission p = permissionOf(type);
                if (s.sensor == null) {
                    lastError = type.name() + " is not available on this device";
                    err = SensorsError.NotAvailable;
                }
                else if (p != SensorsPermission.Granted) {
                    boolean denied = p == SensorsPermission.Denied;
                    lastError = denied ? "physical activity access was refused" : "call sensors_request_permission first (physical activity)";
                    err = denied ? SensorsError.PermissionDenied : SensorsError.PermissionNeeded;
                }
                if (err != SensorsError.Ok) {
                    if (s.running) stopSlot(s);
                }
                else {
                    boolean wasRunning = s.running;
                    if (wasRunning) unregister(s);                 // the new rate needs a new registration
                    s.rate = rate_hz;
                    s.callback = cb;
                    s.running = true;
                    if (!wasRunning) {
                        s.latest = emptyReading(type, SensorsError.Ok);
                        s.count = 0;
                        s.lastSampleTime = -1;
                        s.baseAltitude = Double.NaN;
                        s.baseSteps = Double.NaN;
                        s.stepsDetected = 0;
                    }
                    s.lastDelivered = -1; s.windowStart = -1; s.windowCount = 0; s.measuredRate = 0;
                    if (!paused) {
                        s.registered = register(s);
                        if (!s.registered) {
                            stopSlot(s);
                            lastError = "SensorManager refused to start " + type.name();
                            err = SensorsError.Failed;
                        }
                    }
                }
            }
        }
        if (old != null) old.release();
        if (err != SensorsError.Ok && cb != null) {
            cb.call(new SensorsReading(valid(type) ? type : SensorType.Accelerometer, err, 0, 0, 0, 0, 0, 0, 0,
                                       SensorsAccuracy.Unknown, SystemClock.elapsedRealtimeNanos() * NS, 0));
            cb.release();
        }
        return err.value();
    }

    @Override
    public int sensors_stop(SensorType type) {
        GMFunction cb;
        synchronized (lock) {
            if (!valid(type)) { lastError = "unknown SensorType"; return SensorsError.InvalidArgument.value(); }
            Slot s = slots[type.value()];
            if (!s.running) return SensorsError.NotRunning.value();
            cb = stopSlot(s);
        }
        if (cb != null) cb.release();
        return SensorsError.Ok.value();
    }

    @Override
    public void sensors_stop_all() {
        List<GMFunction> release = new ArrayList<>();
        synchronized (lock) {
            for (Slot s : slots) {
                GMFunction cb = stopSlot(s);
                if (cb != null) release.add(cb);
            }
            for (Gesture g : gestures) {
                GMFunction cb = stopGesture(g);
                if (cb != null) release.add(cb);
            }
        }
        for (GMFunction f : release) f.release();
    }

    @Override
    public boolean sensors_is_running(SensorType type) {
        if (!valid(type)) return false;
        synchronized (lock) { return slots[type.value()].running; }
    }

    @Override
    public double sensors_get_rate(SensorType type) {
        if (!valid(type)) return 0;
        synchronized (lock) {
            Slot s = slots[type.value()];
            if (!s.running || s.lastSampleTime < 0) return 0;
            if (SystemClock.elapsedRealtimeNanos() * NS - s.lastSampleTime > 2) return 0;
            if (s.measuredRate > 0) return s.measuredRate;
            // no full second yet: what the samples so far say
            double span = s.lastDelivered - s.windowStart;
            return s.windowCount > 0 && span > 0 ? s.windowCount / span : 0;
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Reading
    // -----------------------------------------------------------------------------------------------------------------

    @Override
    public SensorsReading sensors_get(SensorType type) {
        if (!valid(type)) return emptyReading(null, SensorsError.InvalidArgument);
        synchronized (lock) { return slots[type.value()].latest; }
    }

    @Override
    public double sensors_get_value(SensorType type, SensorsAxis axis) {
        if (!valid(type) || axis == null) return 0;
        SensorsReading r;
        synchronized (lock) { r = slots[type.value()].latest; }
        switch (axis) {
            case X: return r.x();
            case Y: return r.y();
            case Z: return r.z();
            case W: return r.w();
            case Azimuth: return r.azimuth();
            case Pitch: return r.pitch();
            case Roll: return r.roll();
            case Accuracy: return r.accuracy().value();
            case Timestamp: return r.timestamp();
            case Count: return r.count();
            default: return 0;
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Axes
    // -----------------------------------------------------------------------------------------------------------------

    @Override
    public void sensors_set_axes(SensorsAxes a) {
        synchronized (lock) { axes = a == SensorsAxes.Device ? SensorsAxes.Device : SensorsAxes.Screen; }
    }

    @Override
    public int sensors_get_axes() {
        synchronized (lock) { return axes.value(); }
    }

    @Override
    public void sensors_set_screen_rotation(int degrees) {
        synchronized (lock) {
            forcedRotation = degrees < 0 ? -1 : (((degrees + 45) / 90) % 4) * 90;
        }
    }

    @Override
    public int sensors_get_screen_rotation() {
        synchronized (lock) {
            if (forcedRotation < 0) refreshDisplayRotation();
            return rotationInUse();
        }
    }

    // -----------------------------------------------------------------------------------------------------------------
    // Gestures (the detection is in GMSensorsGestures, made from source/src/shared/gestures.core)
    // -----------------------------------------------------------------------------------------------------------------

    private static SensorsGestureEvent gestureError(SensorsGesture g, SensorsError error) {
        return new SensorsGestureEvent(g != null ? g : SensorsGesture.BackTap, error, false, 0, SensorsDirection.None, 0,
                                       SystemClock.elapsedRealtimeNanos() * NS);
    }

    /** Caller holds the lock. */
    private boolean registerGesture(Gesture g) {
        Sensor sensor = slots[GESTURE_SENSORS[g.index].value()].sensor;
        if (manager == null || sensor == null || handler == null) return false;
        return manager.registerListener(g, sensor, GESTURE_PERIOD_US[g.index], handler);
    }

    private void unregisterGesture(Gesture g) {
        if (g.registered && manager != null) manager.unregisterListener(g);
        g.registered = false;
    }

    /** Stops a gesture and hands back its callback for the caller to release outside the lock. */
    private GMFunction stopGesture(Gesture g) {
        unregisterGesture(g);
        g.running = false;
        GMFunction cb = g.callback;
        g.callback = null;
        return cb;
    }

    /** One sample. Returns the event it completes, or null. Caller holds the lock. */
    private static SensorsGestureEvent stepGesture(Gesture g, double t, double x, double y, double z) {
        double[] o = g.out;
        if (!(GMSensorsGestures.gestureStep(g.index, g.state, o, t, x, y, z) > 0)) return null;
        return new SensorsGestureEvent(SensorsGesture.from(g.index), SensorsError.Ok, o[0] > 0, (int) o[1],
                                       SensorsDirection.from((int) o[2]), o[3], o[4]);
    }

    private void handleGestureSample(Gesture g, SensorEvent e) {
        SensorsGestureEvent event;
        GMFunction cb;
        synchronized (lock) {
            if (!g.running || simulate || e.values == null || e.values.length == 0) return;
            double x = e.values[0], y = 0, z = 0;
            if (g.index == WAVE) {
                Sensor sensor = e.sensor;
                x = x < Math.min(sensor.getMaximumRange(), 5.0) ? 1 : 0;
            }
            else if (g.index != COVER) {
                if (e.values.length < 3) return;
                if (SystemClock.elapsedRealtimeNanos() - displayRotationCheckedNs > 250_000_000L) refreshDisplayRotation();
                double[] v = { e.values[0], e.values[1], e.values[2] };
                remap(v, axes == SensorsAxes.Screen ? rotationInUse() : 0);
                x = v[0]; y = v[1]; z = v[2];
            }
            event = stepGesture(g, e.timestamp * NS, x, y, z);
            cb = g.callback;
        }
        if (event != null && cb != null) cb.call(event);
    }

    @Override
    public int sensors_gesture_start(SensorsGesture gesture, double sensitivity, double cooldown, GMFunction callback) {
        GMFunction old = null;
        SensorsError err = SensorsError.Ok;
        synchronized (lock) {
            if (gesture == null || !(sensitivity >= 0 && sensitivity <= 1)) {
                lastError = gesture == null ? "unknown SensorsGesture" : "sensitivity must be 0 to 1";
                err = SensorsError.InvalidArgument;
            }
            else if (!simulate && !ensureInit()) {
                lastError = "the game activity is not available yet";
                err = SensorsError.NoActivity;
            }
            else if (!simulate && slots[GESTURE_SENSORS[gesture.value()].value()].sensor == null) {
                lastError = gesture.name() + " needs the " + GESTURE_SENSORS[gesture.value()].name() + " sensor: not on this device";
                err = SensorsError.NotAvailable;
            }
            if (gesture != null) {
                Gesture g = gestures[gesture.value()];
                old = stopGesture(g);
                if (err == SensorsError.Ok) {
                    GMSensorsGestures.gestureReset(g.state, g.index, sensitivity, cooldown);
                    g.callback = callback;
                    g.running = true;
                    if (!simulate && !paused) {
                        g.registered = registerGesture(g);
                        if (!g.registered) {
                            stopGesture(g);
                            lastError = "SensorManager refused to start the sensor for " + gesture.name();
                            err = SensorsError.Failed;
                        }
                    }
                }
            }
        }
        if (old != null) old.release();
        if (err != SensorsError.Ok) {
            callback.call(gestureError(gesture, err));
            callback.release();
        }
        return err.value();
    }

    @Override
    public int sensors_gesture_stop(SensorsGesture gesture) {
        GMFunction cb;
        synchronized (lock) {
            if (gesture == null) { lastError = "unknown SensorsGesture"; return SensorsError.InvalidArgument.value(); }
            Gesture g = gestures[gesture.value()];
            if (!g.running) return SensorsError.NotRunning.value();
            cb = stopGesture(g);
        }
        if (cb != null) cb.release();
        return SensorsError.Ok.value();
    }

    @Override
    public boolean sensors_gesture_is_available(SensorsGesture gesture) {
        if (gesture == null) return false;
        synchronized (lock) {
            return ensureInit() && slots[GESTURE_SENSORS[gesture.value()].value()].sensor != null;
        }
    }

    @Override
    public boolean sensors_gesture_is_running(SensorsGesture gesture) {
        if (gesture == null) return false;
        synchronized (lock) { return gestures[gesture.value()].running; }
    }

    @Override
    public void sensors_gesture_recenter() {
        synchronized (lock) { gestures[TILT].state[GMSensorsGestures.S_READY] = 0; }
    }

    @Override
    public void sensors_gesture_touch() {
        synchronized (lock) { gestures[BACK_TAP].state[GMSensorsGestures.T_TOUCHED] = 1; }
    }

    @Override
    public void sensors_gesture_simulate(boolean on) {
        List<GMFunction> release = new ArrayList<>();
        synchronized (lock) {
            if (simulate == on) return;
            for (Gesture g : gestures) {
                GMFunction cb = stopGesture(g);
                if (cb != null) release.add(cb);
            }
            simulate = on;
        }
        for (GMFunction f : release) f.release();
    }

    @Override
    public int sensors_gesture_feed(SensorsGesture gesture, double time, double x, double y, double z) {
        SensorsGestureEvent event;
        GMFunction cb;
        synchronized (lock) {
            if (gesture == null || !simulate) {
                lastError = simulate ? "unknown SensorsGesture" : "call sensors_gesture_simulate(true) first";
                return SensorsError.InvalidArgument.value();
            }
            Gesture g = gestures[gesture.value()];
            if (!g.running) return SensorsError.NotRunning.value();
            event = stepGesture(g, time, x, y, z);
            cb = g.callback;
        }
        if (event != null && cb != null) cb.call(event);
        return SensorsError.Ok.value();
    }
}
