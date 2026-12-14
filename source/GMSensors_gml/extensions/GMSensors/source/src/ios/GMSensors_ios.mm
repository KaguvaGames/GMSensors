// GMSensors on iOS: CoreMotion (CMMotionManager, CMAltimeter, CMPedometer) and UIDevice proximity.
//
// CoreMotion handlers run on one serial NSOperationQueue; every field they share with the game thread is guarded by
// g_mutex. Callbacks go through GMFunction::call (queued, run by GML next frame); a GMFunction is released when its
// last copy goes away, so dropping a slot's callback (= nullptr) releases it.
//
// Axes: iOS and Android agree on the device axes (x right, y up, z out of the screen), but CoreMotion reports
// acceleration in g with the opposite sign (a device lying flat reads z = -1 g), so accelerometer, gravity and user
// acceleration are multiplied by -9.80665. Attitude uses the xMagneticNorthZVertical frame (x north, y west, z up)
// and is turned into Android's world (x east, y north, z up): R_android = Rz(90) * R_ios.

#import "GMSensors_ios.h"

#import <CoreMotion/CoreMotion.h>
#import <UIKit/UIKit.h>
#import <UIKit/UIGestureRecognizerSubclass.h>

#include <algorithm>
#include <cmath>
#include <initializer_list>
#include <mutex>
#include "../shared/SnGestureSlots.h"
#include <string>
#include <utility>
#include <vector>

using namespace gm_enums;
using namespace gm_structs;
using gm::wire::GMFunction;

namespace
{
    constexpr int kTypeCount = 11;
    constexpr double kG = 9.80665;
    constexpr double kMaxMotionRate = 100.0;       // CoreMotion's practical top speed
    constexpr const char* kVersion = "GMSensors 1.1.0 (iOS)";

    struct Slot
    {
        bool running = false;
        double rate = 0;
        GMFunction callback;
        SensorsReading latest{};
        double count = 0;
        double lastDelivered = -1;
        double windowStart = -1;
        int windowCount = 0;
        double measuredRate = 0;
        double lastSampleTime = -1;
        double baseSteps = -1;                      // pedometer total when this slot started
        double lastSteps = -1;                      // step detector: last total seen
    };

    struct PermissionWaiter
    {
        SensorType type;
        GMFunction callback;
    };

    std::mutex g_mutex;
    Slot g_slots[kTypeCount];
    sn_gestures::Slots g_gestures;
    std::string g_last_error;
    SensorsAxes g_axes = SensorsAxes::Screen;
    int g_forced_rotation = -1;
    int g_interface_rotation = 0;                   // degrees, refreshed on the main thread
    double g_pedometer_total = 0;                   // steps since the pedometer started
    bool g_pedometer_running = false;
    std::vector<PermissionWaiter> g_permission_waiting;
    bool g_attitude_transpose_known = false;
    bool g_attitude_transpose = false;

    bool ValidType(SensorType t)
    {
        const auto v = static_cast<std::int32_t>(t);
        return v >= 0 && v < kTypeCount;
    }

    int Index(SensorType t) { return static_cast<int>(t); }

    SensorsReading EmptyReading(SensorType t, SensorsError error)
    {
        SensorsReading r{};
        r.type = ValidType(t) ? t : SensorType::Accelerometer;
        r.error = error;
        r.accuracy = SensorsAccuracy::Unknown;
        return r;
    }

    double Now() { return [NSProcessInfo processInfo].systemUptime; }

    const char* Name(SensorType t)
    {
        static const char* names[kTypeCount] = { "Accelerometer", "Gyroscope", "Magnetometer", "Gravity",
            "LinearAcceleration", "Attitude", "Pressure", "Proximity", "Light", "StepCounter", "StepDetector" };
        return ValidType(t) ? names[Index(t)] : "?";
    }

    bool Continuous(SensorType t) { return Index(t) <= Index(SensorType::Pressure); }

    bool UsesDeviceMotion(int i)
    {
        return i == Index(SensorType::Gyroscope) || i == Index(SensorType::Magnetometer) || i == Index(SensorType::Gravity) ||
               i == Index(SensorType::LinearAcceleration) || i == Index(SensorType::Attitude);
    }

    void RunOnMain(void (^block)(void))
    {
        if ([NSThread isMainThread]) block();
        else dispatch_sync(dispatch_get_main_queue(), block);
    }

    // Main thread only
    int ReadInterfaceRotation()
    {
        UIInterfaceOrientation o = UIInterfaceOrientationUnknown;
        if (@available(iOS 13.0, *))
        {
            for (UIScene* scene in [UIApplication sharedApplication].connectedScenes)
            {
                if ([scene isKindOfClass:[UIWindowScene class]])
                {
                    UIWindowScene* ws = (UIWindowScene*)scene;
                    if (@available(iOS 26.0, *)) o = ws.effectiveGeometry.interfaceOrientation;
                    else
                    {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
                        o = ws.interfaceOrientation;
#pragma clang diagnostic pop
                    }
                    if (scene.activationState == UISceneActivationStateForegroundActive) break;
                }
            }
        }
        else
        {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
            o = [UIApplication sharedApplication].statusBarOrientation;
#pragma clang diagnostic pop
        }
        switch (o)
        {
            case UIInterfaceOrientationLandscapeRight: return 90;    // top of the device to the left (counter-clockwise)
            case UIInterfaceOrientationPortraitUpsideDown: return 180;
            case UIInterfaceOrientationLandscapeLeft: return 270;
            default: return 0;
        }
    }

    // Caller holds g_mutex
    int RotationInUse() { return g_forced_rotation >= 0 ? g_forced_rotation : g_interface_rotation; }

    // Device axes -> screen axes: v_screen = Rz(theta) v_device
    void Remap(double& x, double& y, int th)
    {
        const double ox = x, oy = y;
        switch (th)
        {
            case 90: x = -oy; y = ox; break;
            case 180: x = -ox; y = -oy; break;
            case 270: x = oy; y = -ox; break;
            default: break;
        }
    }

    // m: device -> world (x east, y north, z up), row major. Same maths as the Android and HTML5 sides.
    void FinishAttitude(double m[9], int th, SensorsReading& r)
    {
        if (th != 0)
        {
            const double c = std::cos(-th * M_PI / 180.0), s = std::sin(-th * M_PI / 180.0);
            for (int i = 0; i < 3; i++)
            {
                const double a = m[i * 3], b = m[i * 3 + 1];
                m[i * 3] = a * c + b * s;
                m[i * 3 + 1] = -a * s + b * c;
            }
        }
        double qw, qx, qy, qz, S;
        const double tr = m[0] + m[4] + m[8];
        if (tr > 0) { S = std::sqrt(tr + 1) * 2; qw = 0.25 * S; qx = (m[7] - m[5]) / S; qy = (m[2] - m[6]) / S; qz = (m[3] - m[1]) / S; }
        else if (m[0] > m[4] && m[0] > m[8]) { S = std::sqrt(1 + m[0] - m[4] - m[8]) * 2; qw = (m[7] - m[5]) / S; qx = 0.25 * S; qy = (m[1] + m[3]) / S; qz = (m[2] + m[6]) / S; }
        else if (m[4] > m[8]) { S = std::sqrt(1 + m[4] - m[0] - m[8]) * 2; qw = (m[2] - m[6]) / S; qx = (m[1] + m[3]) / S; qy = 0.25 * S; qz = (m[5] + m[7]) / S; }
        else { S = std::sqrt(1 + m[8] - m[0] - m[4]) * 2; qw = (m[3] - m[1]) / S; qx = (m[2] + m[6]) / S; qy = (m[5] + m[7]) / S; qz = 0.25 * S; }
        if (qw < 0) { qw = -qw; qx = -qx; qy = -qy; qz = -qz; }
        r.x = qx; r.y = qy; r.z = qz; r.w = qw;
        const double az = std::atan2(m[1], m[4]) * 180.0 / M_PI;
        r.azimuth = std::fmod(std::fmod(az, 360.0) + 360.0, 360.0);
        r.pitch = std::asin(std::max(-1.0, std::min(1.0, -m[7]))) * 180.0 / M_PI;
        r.roll = std::atan2(-m[6], m[8]) * 180.0 / M_PI;
    }

    SensorsAccuracy MagneticAccuracy(CMMagneticFieldCalibrationAccuracy a)
    {
        switch (a)
        {
            case CMMagneticFieldCalibrationAccuracyUncalibrated: return SensorsAccuracy::Unreliable;
            case CMMagneticFieldCalibrationAccuracyLow: return SensorsAccuracy::Low;
            case CMMagneticFieldCalibrationAccuracyMedium: return SensorsAccuracy::Medium;
            case CMMagneticFieldCalibrationAccuracyHigh: return SensorsAccuracy::High;
            default: return SensorsAccuracy::Unknown;
        }
    }

    // Motion & Fitness: one switch for the pedometer, the altimeter and motion activity
    SensorsPermission MotionPermission()
    {
        if (@available(iOS 11.0, *))
        {
            switch ([CMPedometer authorizationStatus])
            {
                case CMAuthorizationStatusAuthorized: return SensorsPermission::Granted;
                case CMAuthorizationStatusDenied: return SensorsPermission::Denied;
                case CMAuthorizationStatusRestricted: return SensorsPermission::Restricted;
                default: return SensorsPermission::NotDetermined;
            }
        }
        return SensorsPermission::Granted;
    }

    SensorsPermissionResult PermissionResult(SensorType t, SensorsPermission status, SensorsError error, const std::string& message)
    {
        SensorsPermissionResult r{};
        r.type = ValidType(t) ? t : SensorType::Accelerometer;
        r.granted = status == SensorsPermission::Granted;
        r.status = status;
        r.error = error;
        r.message = message;
        return r;
    }

    // Caller holds g_mutex. Throttles to the requested rate, measures the delivered rate and stores the reading;
    // returns the callback to call outside the lock (empty when the sample is dropped or nobody listens).
    GMFunction Deliver(SensorType t, SensorsReading& r, double ts, bool* deliver)
    {
        Slot& s = g_slots[Index(t)];
        *deliver = false;
        if (!s.running) return GMFunction(nullptr);
        if (Continuous(t) && s.rate > 0 && s.lastDelivered >= 0 && ts - s.lastDelivered < 0.9 / s.rate) return GMFunction(nullptr);
        if (s.windowStart < 0) s.windowStart = ts;      // the first sample opens the window, it isn't in it
        else s.windowCount++;
        if (ts - s.windowStart >= 1)
        {
            s.measuredRate = s.windowCount / (ts - s.windowStart);
            s.windowStart = ts;
            s.windowCount = 0;
        }
        s.lastDelivered = ts;
        s.lastSampleTime = Now();
        s.count += 1;
        r.type = t;
        r.error = SensorsError::Ok;
        r.timestamp = ts;
        r.count = s.count;
        s.latest = r;
        *deliver = true;
        return s.callback;
    }
}

// Sees every touch on the game's window without taking any: BackTap must not count the shake of a finger on the glass
@interface GMSensorsTouchWatcher : UIGestureRecognizer
@end

@implementation GMSensorsTouchWatcher
- (void)tell
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_gestures.Touch();
}
- (void)leave:(UIEvent*)event
{
    for (UITouch* t in event.allTouches)
    {
        if (t.phase != UITouchPhaseEnded && t.phase != UITouchPhaseCancelled) return;
    }
    self.state = UIGestureRecognizerStateFailed;        // ready for the next touch
}
- (void)touchesBegan:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event { [self tell]; }
- (void)touchesEnded:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event { [self tell]; [self leave:event]; }
- (void)touchesCancelled:(NSSet<UITouch*>*)touches withEvent:(UIEvent*)event { [self tell]; [self leave:event]; }
@end

@interface GMSensors ()
{
    GMSensorsTouchWatcher* _touchWatcher;           // main thread only
    CMMotionManager* _motion;
    CMAltimeter* _altimeter;
    CMPedometer* _pedometer;
    NSOperationQueue* _queue;
    CMAttitudeReferenceFrame _frame;
    BOOL _deviceMotionOn;
    BOOL _proximityOn;
    BOOL _proximityChecked;
    BOOL _proximityAvailable;
    id _proximityObserver;
    id _orientationObserver;
}
@end

@implementation GMSensors

- (instancetype)init
{
    self = [super init];
    if (self)
    {
        _motion = [[CMMotionManager alloc] init];
        _queue = [[NSOperationQueue alloc] init];
        _queue.maxConcurrentOperationCount = 1;
        _queue.name = @"GMSensors";
        if ([CMAltimeter isRelativeAltitudeAvailable]) _altimeter = [[CMAltimeter alloc] init];
        if ([CMPedometer isStepCountingAvailable]) _pedometer = [[CMPedometer alloc] init];
        for (int i = 0; i < kTypeCount; i++) g_slots[i].latest = EmptyReading(static_cast<SensorType>(i), SensorsError::Ok);
        __weak GMSensors* weakSelf = self;
        RunOnMain(^{
            const int rot = ReadInterfaceRotation();
            {
                std::lock_guard<std::mutex> lock(g_mutex);
                g_interface_rotation = rot;
            }
            GMSensors* me = weakSelf;
            if (!me) return;
            me->_orientationObserver = [[NSNotificationCenter defaultCenter]
                addObserverForName:UIDeviceOrientationDidChangeNotification object:nil queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification*) {
                    const int now = ReadInterfaceRotation();
                    std::lock_guard<std::mutex> lock(g_mutex);
                    g_interface_rotation = now;
                }];
            [[UIDevice currentDevice] beginGeneratingDeviceOrientationNotifications];
        });
    }
    return self;
}

- (void)setError:(const std::string&)message
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_last_error = message;
}

// ---------------------------------------------------------------------------------------------------------------------
// Availability
// ---------------------------------------------------------------------------------------------------------------------

- (BOOL)proximityAvailable
{
    if (!_proximityChecked)
    {
        __block BOOL ok = NO;
        RunOnMain(^{
            UIDevice* d = [UIDevice currentDevice];
            const BOOL was = d.proximityMonitoringEnabled;
            d.proximityMonitoringEnabled = YES;
            ok = d.proximityMonitoringEnabled;          // stays NO on devices without the sensor
            d.proximityMonitoringEnabled = was;
        });
        _proximityAvailable = ok;
        _proximityChecked = YES;
    }
    return _proximityAvailable;
}

- (BOOL)available:(SensorType)t
{
    switch (t)
    {
        case SensorType::Accelerometer: return _motion.accelerometerAvailable;
        case SensorType::Gyroscope: return _motion.gyroAvailable && _motion.deviceMotionAvailable;
        case SensorType::Magnetometer: return _motion.magnetometerAvailable && _motion.deviceMotionAvailable;
        case SensorType::Gravity:
        case SensorType::LinearAcceleration:
        case SensorType::Attitude: return _motion.deviceMotionAvailable;
        case SensorType::Pressure: return _altimeter != nil;
        case SensorType::Proximity: return [self proximityAvailable];
        case SensorType::Light: return NO;                      // iOS has no public ambient light API
        case SensorType::StepCounter:
        case SensorType::StepDetector: return _pedometer != nil;
        default: return NO;
    }
}

- (SensorsPermission)permissionOf:(SensorType)t
{
    if (![self available:t]) return SensorsPermission::Unavailable;
    if (t == SensorType::Pressure || t == SensorType::StepCounter || t == SensorType::StepDetector) return MotionPermission();
    return SensorsPermission::Granted;
}

// ---------------------------------------------------------------------------------------------------------------------
// Sample handlers (CoreMotion queue or main thread)
// ---------------------------------------------------------------------------------------------------------------------

- (void)emit:(SensorType)t reading:(SensorsReading&)r time:(double)ts
{
    GMFunction cb;
    bool deliver = false;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        cb = Deliver(t, r, ts, &deliver);
    }
    if (deliver && cb) cb.call(r);
}

- (void)handleAccelerometer:(CMAccelerometerData*)d
{
    if (!d) return;
    SensorsReading r = EmptyReading(SensorType::Accelerometer, SensorsError::Ok);
    r.x = -d.acceleration.x * kG; r.y = -d.acceleration.y * kG; r.z = -d.acceleration.z * kG;
    r.accuracy = SensorsAccuracy::High;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (g_axes == SensorsAxes::Screen) Remap(r.x, r.y, RotationInUse());
    }
    [self emit:SensorType::Accelerometer reading:r time:d.timestamp];
    [self sampleFor:sn_gestures::kBackTap time:d.timestamp x:r.x y:r.y z:r.z];
    [self sampleFor:sn_gestures::kTilt time:d.timestamp x:r.x y:r.y z:r.z];
}

// A sample of the real sensor for a gesture (nothing happens when it isn't running)
- (void)sampleFor:(int)g time:(double)t x:(double)x y:(double)y z:(double)z
{
    SensorsGestureEvent event{};
    GMFunction cb;
    bool fire = false;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (g_gestures.Live(g)) fire = g_gestures.Feed(g, t, x, y, z, event, cb);
    }
    if (fire && cb) cb.call(event);
}

- (void)handleDeviceMotion:(CMDeviceMotion*)m
{
    if (!m) return;
    const double ts = m.timestamp;
    int th;
    bool want[kTypeCount];
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        th = g_axes == SensorsAxes::Screen ? RotationInUse() : 0;
        for (int i = 0; i < kTypeCount; i++) want[i] = g_slots[i].running;
    }
    if (want[Index(SensorType::Gyroscope)])
    {
        SensorsReading r = EmptyReading(SensorType::Gyroscope, SensorsError::Ok);
        r.x = m.rotationRate.x; r.y = m.rotationRate.y; r.z = m.rotationRate.z;   // bias-corrected, rad/s
        r.accuracy = SensorsAccuracy::High;
        Remap(r.x, r.y, th);
        [self emit:SensorType::Gyroscope reading:r time:ts];
    }
    if (want[Index(SensorType::Gravity)])
    {
        SensorsReading r = EmptyReading(SensorType::Gravity, SensorsError::Ok);
        r.x = -m.gravity.x * kG; r.y = -m.gravity.y * kG; r.z = -m.gravity.z * kG;
        r.accuracy = SensorsAccuracy::High;
        Remap(r.x, r.y, th);
        [self emit:SensorType::Gravity reading:r time:ts];
    }
    if (want[Index(SensorType::LinearAcceleration)])
    {
        SensorsReading r = EmptyReading(SensorType::LinearAcceleration, SensorsError::Ok);
        r.x = -m.userAcceleration.x * kG; r.y = -m.userAcceleration.y * kG; r.z = -m.userAcceleration.z * kG;
        r.accuracy = SensorsAccuracy::High;
        Remap(r.x, r.y, th);
        [self emit:SensorType::LinearAcceleration reading:r time:ts];
    }
    if (want[Index(SensorType::Magnetometer)] && _frame != CMAttitudeReferenceFrameXArbitraryZVertical)
    {
        SensorsReading r = EmptyReading(SensorType::Magnetometer, SensorsError::Ok);
        r.x = m.magneticField.field.x; r.y = m.magneticField.field.y; r.z = m.magneticField.field.z;   // calibrated, uT
        r.accuracy = MagneticAccuracy(m.magneticField.accuracy);
        Remap(r.x, r.y, th);
        [self emit:SensorType::Magnetometer reading:r time:ts];
    }
    if (want[Index(SensorType::Attitude)])
    {
        const CMRotationMatrix c = m.attitude.rotationMatrix;
        double R[9] = { c.m11, c.m12, c.m13, c.m21, c.m22, c.m23, c.m31, c.m32, c.m33 };
        {
            // Which way does CMRotationMatrix go? Device -> world sends gravity (down, in device axes) to (0, 0, -1).
            // Decided once, from a sample where the two readings differ clearly and the device is still enough.
            std::lock_guard<std::mutex> lock(g_mutex);
            if (!g_attitude_transpose_known)
            {
                const double gx = m.gravity.x, gy = m.gravity.y, gz = m.gravity.z;
                const double ua = std::fabs(m.userAcceleration.x) + std::fabs(m.userAcceleration.y) + std::fabs(m.userAcceleration.z);
                const double dz = R[6] * gx + R[7] * gy + R[8] * gz;               // (R g).z
                const double tz = R[2] * gx + R[5] * gy + R[8] * gz;               // (R^T g).z
                const double dErr = std::fabs(dz + 1), tErr = std::fabs(tz + 1);
                if (ua < 0.2 && std::fabs(dErr - tErr) > 0.2)
                {
                    g_attitude_transpose = tErr < dErr;
                    g_attitude_transpose_known = true;
                }
            }
            if (g_attitude_transpose)
            {
                std::swap(R[1], R[3]); std::swap(R[2], R[6]); std::swap(R[5], R[7]);
            }
        }
        double A[9];
        const bool compass = _frame == CMAttitudeReferenceFrameXMagneticNorthZVertical || _frame == CMAttitudeReferenceFrameXTrueNorthZVertical;
        if (compass)
        {
            // iOS world (x north, y west, z up) -> Android world (x east, y north, z up): row0 = -row1, row1 = row0
            const double T[9] = { -R[3], -R[4], -R[5], R[0], R[1], R[2], R[6], R[7], R[8] };
            std::copy(T, T + 9, A);
        }
        else std::copy(R, R + 9, A);                    // no compass: heading relative to where updates started
        SensorsReading r = EmptyReading(SensorType::Attitude, SensorsError::Ok);
        FinishAttitude(A, th, r);
        r.accuracy = compass ? MagneticAccuracy(m.magneticField.accuracy) : SensorsAccuracy::Low;
        if (r.accuracy == SensorsAccuracy::Unknown) r.accuracy = SensorsAccuracy::Low;
        [self emit:SensorType::Attitude reading:r time:ts];
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Starting and stopping the sources (caller holds g_mutex)
// ---------------------------------------------------------------------------------------------------------------------

- (NSTimeInterval)intervalFor:(std::initializer_list<int>)types
{
    double fastest = 0;                              // Hz; 0 = none running
    for (int i : types)
    {
        const Slot& s = g_slots[i];
        if (!s.running) continue;
        const double hz = s.rate <= 0 ? kMaxMotionRate : std::min(s.rate, kMaxMotionRate);
        fastest = std::max(fastest, hz);
    }
    return fastest > 0 ? 1.0 / fastest : 0;
}

// Turns each CMMotionManager source on or off and sets its speed for the running slots.
- (void)updateSourcesLocked
{
    const bool backTap = g_gestures.Live(sn_gestures::kBackTap), tilt = g_gestures.Live(sn_gestures::kTilt);
    if (g_slots[Index(SensorType::Accelerometer)].running || backTap || tilt)
    {
        NSTimeInterval interval = [self intervalFor:{ Index(SensorType::Accelerometer) }];
        const NSTimeInterval need = 1.0 / (backTap ? kMaxMotionRate : sn_gestures::RateOf(sn_gestures::kTilt));
        if ((backTap || tilt) && (interval <= 0 || need < interval)) interval = need;
        _motion.accelerometerUpdateInterval = interval;
        if (!_motion.accelerometerActive)
        {
            __weak GMSensors* weakSelf = self;
            [_motion startAccelerometerUpdatesToQueue:_queue withHandler:^(CMAccelerometerData* d, NSError*) {
                [weakSelf handleAccelerometer:d];
            }];
        }
    }
    else if (_motion.accelerometerActive) [_motion stopAccelerometerUpdates];

    bool anyMotion = false;
    for (int i = 0; i < kTypeCount; i++)
    {
        if (UsesDeviceMotion(i) && g_slots[i].running) anyMotion = true;
    }
    const bool needCompass = g_slots[Index(SensorType::Attitude)].running || g_slots[Index(SensorType::Magnetometer)].running;
    if (anyMotion)
    {
        const CMAttitudeReferenceFrame avail = [CMMotionManager availableAttitudeReferenceFrames];
        CMAttitudeReferenceFrame frame = CMAttitudeReferenceFrameXArbitraryZVertical;
        if (needCompass)
        {
            if (avail & CMAttitudeReferenceFrameXMagneticNorthZVertical) frame = CMAttitudeReferenceFrameXMagneticNorthZVertical;
            else if (avail & CMAttitudeReferenceFrameXArbitraryCorrectedZVertical) frame = CMAttitudeReferenceFrameXArbitraryCorrectedZVertical;
        }
        _motion.deviceMotionUpdateInterval = [self intervalFor:{ Index(SensorType::Gyroscope), Index(SensorType::Magnetometer),
                                                                 Index(SensorType::Gravity), Index(SensorType::LinearAcceleration),
                                                                 Index(SensorType::Attitude) }];
        if (_deviceMotionOn && frame != _frame)
        {
            [_motion stopDeviceMotionUpdates];
            _deviceMotionOn = NO;
        }
        if (!_deviceMotionOn)
        {
            _frame = frame;
            __weak GMSensors* weakSelf = self;
            [_motion startDeviceMotionUpdatesUsingReferenceFrame:frame toQueue:_queue withHandler:^(CMDeviceMotion* m, NSError*) {
                [weakSelf handleDeviceMotion:m];
            }];
            _deviceMotionOn = YES;
        }
    }
    else if (_deviceMotionOn)
    {
        [_motion stopDeviceMotionUpdates];
        _deviceMotionOn = NO;
    }
}

- (void)startAltimeterLocked
{
    if (!_altimeter) return;
    [_altimeter stopRelativeAltitudeUpdates];
    __weak GMSensors* weakSelf = self;
    [_altimeter startRelativeAltitudeUpdatesToQueue:_queue withHandler:^(CMAltitudeData* d, NSError* e) {
        GMSensors* me = weakSelf;
        if (!me) return;
        if (e)
        {
            const SensorsError err = e.code == CMErrorMotionActivityNotAuthorized ? SensorsError::PermissionDenied : SensorsError::Failed;
            [me failSensor:SensorType::Pressure error:err message:std::string("CMAltimeter: ") + e.localizedDescription.UTF8String];
            return;
        }
        if (!d) return;
        SensorsReading r = EmptyReading(SensorType::Pressure, SensorsError::Ok);
        r.x = d.pressure.doubleValue * 10.0;           // kPa -> hPa
        r.y = d.relativeAltitude.doubleValue;          // metres since the updates started
        r.accuracy = SensorsAccuracy::High;
        [me emit:SensorType::Pressure reading:r time:d.timestamp];
    }];
}

- (void)handlePedometer:(CMPedometerData*)d
{
    if (!d) return;
    const double total = d.numberOfSteps.doubleValue;
    const double distance = d.distance ? d.distance.doubleValue : 0;
    const double ts = Now();
    SensorsReading counter = EmptyReading(SensorType::StepCounter, SensorsError::Ok);
    SensorsReading detector = EmptyReading(SensorType::StepDetector, SensorsError::Ok);
    bool sendCounter = false, sendDetector = false;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        g_pedometer_total = total;
        Slot& c = g_slots[Index(SensorType::StepCounter)];
        if (c.running)
        {
            if (c.baseSteps < 0) c.baseSteps = 0;
            counter.x = total - c.baseSteps;
            counter.y = distance;
            counter.accuracy = SensorsAccuracy::High;
            sendCounter = true;
        }
        Slot& s = g_slots[Index(SensorType::StepDetector)];
        if (s.running && total > s.lastSteps)
        {
            if (s.baseSteps < 0) s.baseSteps = 0;
            s.lastSteps = total;
            detector.x = total - s.baseSteps;            // iOS batches steps: one sample per update
            detector.accuracy = SensorsAccuracy::High;
            sendDetector = true;
        }
    }
    if (sendCounter) [self emit:SensorType::StepCounter reading:counter time:ts];
    if (sendDetector) [self emit:SensorType::StepDetector reading:detector time:ts];
}

- (void)updatePedometerLocked
{
    if (!_pedometer) return;
    const bool want = g_slots[Index(SensorType::StepCounter)].running || g_slots[Index(SensorType::StepDetector)].running;
    if (want && !g_pedometer_running)
    {
        g_pedometer_total = 0;
        g_pedometer_running = true;
        __weak GMSensors* weakSelf = self;
        [_pedometer startPedometerUpdatesFromDate:[NSDate date] withHandler:^(CMPedometerData* d, NSError* e) {
            GMSensors* me = weakSelf;
            if (!me) return;
            if (e)
            {
                const SensorsError err = e.code == CMErrorMotionActivityNotAuthorized ? SensorsError::PermissionDenied : SensorsError::Failed;
                const std::string msg = std::string("CMPedometer: ") + e.localizedDescription.UTF8String;
                [me failSensor:SensorType::StepCounter error:err message:msg];
                [me failSensor:SensorType::StepDetector error:err message:msg];
                return;
            }
            [me handlePedometer:d];
        }];
    }
    else if (!want && g_pedometer_running)
    {
        [_pedometer stopPedometerUpdates];
        g_pedometer_running = false;
    }
}

- (void)setProximity:(BOOL)on
{
    if (on == _proximityOn) return;
    _proximityOn = on;
    __weak GMSensors* weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        GMSensors* me = weakSelf;
        if (!me) return;
        UIDevice* d = [UIDevice currentDevice];
        if (on)
        {
            d.proximityMonitoringEnabled = YES;         // iOS also turns the screen off while something is near
            if (!me->_proximityObserver)
            {
                me->_proximityObserver = [[NSNotificationCenter defaultCenter]
                    addObserverForName:UIDeviceProximityStateDidChangeNotification object:nil queue:[NSOperationQueue mainQueue]
                    usingBlock:^(NSNotification*) { [weakSelf emitProximity]; }];
            }
            [me emitProximity];                         // the state now, so sensors_get has a value at once
        }
        else
        {
            d.proximityMonitoringEnabled = NO;
            if (me->_proximityObserver) [[NSNotificationCenter defaultCenter] removeObserver:me->_proximityObserver];
            me->_proximityObserver = nil;
        }
    });
}

- (void)emitProximity
{
    const BOOL near = [UIDevice currentDevice].proximityState;
    SensorsReading r = EmptyReading(SensorType::Proximity, SensorsError::Ok);
    r.x = near ? 0 : 5;
    r.y = near ? 1 : 0;
    r.accuracy = SensorsAccuracy::High;
    const double now = Now();
    [self emit:SensorType::Proximity reading:r time:now];
    [self sampleFor:sn_gestures::kWave time:now x:r.y y:0 z:0];
}

// Proximity runs for the sensor, for Wave, or for both. Caller holds g_mutex
- (void)updateProximityLocked:(BOOL)tellState
{
    const BOOL want = g_slots[Index(SensorType::Proximity)].running || g_gestures.Live(sn_gestures::kWave);
    const BOOL was = _proximityOn;
    [self setProximity:want];
    if (!want || !was || !tellState) return;
    __weak GMSensors* weakSelf = self;                  // it was on already: whoever joins needs the state now
    dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf emitProximity]; });
}

- (void)setTouchWatcher:(BOOL)on
{
    __weak GMSensors* weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
        GMSensors* me = weakSelf;
        if (!me) return;
        if (!on)
        {
            [me->_touchWatcher.view removeGestureRecognizer:me->_touchWatcher];
            me->_touchWatcher = nil;
            return;
        }
        if (me->_touchWatcher) return;
        UIWindow* window = nil;
        for (UIScene* scene in [UIApplication sharedApplication].connectedScenes)
        {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            for (UIWindow* w in ((UIWindowScene*)scene).windows)
            {
                if (!window || w.isKeyWindow) window = w;
            }
        }
        if (!window) return;
        GMSensorsTouchWatcher* watcher = [[GMSensorsTouchWatcher alloc] initWithTarget:nil action:nil];
        watcher.cancelsTouchesInView = NO;
        watcher.delaysTouchesBegan = NO;
        watcher.delaysTouchesEnded = NO;
        [window addGestureRecognizer:watcher];
        me->_touchWatcher = watcher;
    });
}

// The sensor behind a gesture, after the gesture started or stopped. Caller holds g_mutex
- (void)updateGestureSourceLocked:(int)g
{
    if (g == sn_gestures::kWave) [self updateProximityLocked:YES];
    else if (g == sn_gestures::kBackTap || g == sn_gestures::kTilt) [self updateSourcesLocked];
    if (g == sn_gestures::kBackTap) [self setTouchWatcher:g_gestures.Live(g)];
}

// The platform stopped a sensor: one error reading, then its callback is dropped.
- (void)failSensor:(SensorType)t error:(SensorsError)err message:(const std::string&)msg
{
    GMFunction cb;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        Slot& s = g_slots[Index(t)];
        if (!s.running) return;
        g_last_error = msg;
        cb = s.callback;
        [self stopSlotLocked:t];
    }
    if (cb)
    {
        SensorsReading r = EmptyReading(t, err);
        r.timestamp = Now();
        cb.call(r);
    }
}

- (void)stopSlotLocked:(SensorType)t
{
    Slot& s = g_slots[Index(t)];
    s.running = false;
    s.measuredRate = 0;
    s.callback = nullptr;
    switch (t)
    {
        case SensorType::Pressure: [_altimeter stopRelativeAltitudeUpdates]; break;
        case SensorType::Proximity: [self updateProximityLocked:NO]; break;
        case SensorType::StepCounter:
        case SensorType::StepDetector: [self updatePedometerLocked]; break;
        case SensorType::Light: break;
        default: [self updateSourcesLocked]; break;
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Library
// ---------------------------------------------------------------------------------------------------------------------

- (std::string)sensors_get_version { return kVersion; }

- (std::string)sensors_last_error
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_last_error;
}

- (void)sensors_shutdown
{
    std::vector<PermissionWaiter> waiting;
    std::vector<GMFunction> old;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        for (int i = 0; i < kTypeCount; i++)
        {
            if (g_slots[i].callback) old.push_back(g_slots[i].callback);
            if (g_slots[i].running) [self stopSlotLocked:static_cast<SensorType>(i)];
            g_slots[i].callback = nullptr;
        }
        for (int g = 0; g < sn_gestures::kCount; g++)
        {
            if (!g_gestures.Running(g)) continue;
            old.push_back(g_gestures.Stop(g));
            [self updateGestureSourceLocked:g];
        }
        waiting.swap(g_permission_waiting);
    }
    for (auto& w : waiting)
    {
        w.callback.call(PermissionResult(w.type, SensorsPermission::NotDetermined, SensorsError::Failed, "GMSensors shut down"));
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Discovery and permissions
// ---------------------------------------------------------------------------------------------------------------------

- (bool)sensors_is_available:(SensorType)type
{
    return ValidType(type) && [self available:type];
}

- (SensorsInfo)sensors_get_info:(SensorType)type
{
    SensorsInfo info{};
    info.type = ValidType(type) ? type : SensorType::Accelerometer;
    info.permission = SensorsPermission::Unavailable;
    if (!ValidType(type) || ![self available:type]) return info;
    info.available = true;
    info.name = Name(type);
    info.vendor = "Apple";
    switch (type)
    {
        case SensorType::Pressure: info.source = "CMAltimeter"; break;
        case SensorType::Proximity: info.source = "UIDevice"; break;
        case SensorType::StepCounter:
        case SensorType::StepDetector: info.source = "CMPedometer"; break;
        default: info.source = "CoreMotion"; info.max_rate = kMaxMotionRate; break;
    }
    info.permission = [self permissionOf:type];
    return info;
}

- (std::int32_t)sensors_get_permission:(SensorType)type
{
    if (!ValidType(type)) return static_cast<std::int32_t>(SensorsPermission::Unavailable);
    return static_cast<std::int32_t>([self permissionOf:type]);
}

- (void)finishPermissionRequest
{
    const SensorsPermission st = MotionPermission();
    const bool ok = st == SensorsPermission::Granted;
    const std::string msg = ok ? "" : "the player did not allow Motion & Fitness access";
    std::vector<PermissionWaiter> waiting;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        waiting.swap(g_permission_waiting);
        if (!ok) g_last_error = msg;
    }
    const SensorsPermission reported = ok ? st : (st == SensorsPermission::NotDetermined ? SensorsPermission::Denied : st);
    for (auto& w : waiting)
    {
        w.callback.call(PermissionResult(w.type, reported, ok ? SensorsError::Ok : SensorsError::PermissionDenied, msg));
    }
}

- (std::int32_t)sensors_request_permission:(SensorType)type callback:(GMFunction)callback
{
    if (!ValidType(type))
    {
        [self setError:"unknown SensorType"];
        callback.call(PermissionResult(type, SensorsPermission::Unavailable, SensorsError::InvalidArgument, "unknown SensorType"));
        return static_cast<std::int32_t>(SensorsError::InvalidArgument);
    }
    const SensorsPermission st = [self permissionOf:type];
    if (st == SensorsPermission::Unavailable)
    {
        const std::string msg = std::string(Name(type)) + " is not available on this device";
        [self setError:msg];
        callback.call(PermissionResult(type, st, SensorsError::NotAvailable, msg));
        return static_cast<std::int32_t>(SensorsError::NotAvailable);
    }
    if (st != SensorsPermission::NotDetermined)
    {
        // iOS asks once; after a "no" only the Settings app can change it
        const bool ok = st == SensorsPermission::Granted;
        const SensorsError err = ok ? SensorsError::Ok : SensorsError::PermissionDenied;
        const std::string msg = ok ? "" : "Motion & Fitness access is off for this game (Settings > Privacy > Motion & Fitness)";
        if (!ok) [self setError:msg];
        callback.call(PermissionResult(type, st, err, msg));
        return static_cast<std::int32_t>(err);
    }
    bool ask;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        for (auto& w : g_permission_waiting)
        {
            if (w.type == type)
            {
                g_last_error = std::string("a permission request for ") + Name(type) + " is already waiting";
                callback.call(PermissionResult(type, st, SensorsError::Busy, g_last_error));
                return static_cast<std::int32_t>(SensorsError::Busy);
            }
        }
        ask = g_permission_waiting.empty();
        g_permission_waiting.push_back({ type, callback });
    }
    if (ask)
    {
        // iOS shows the Motion & Fitness prompt the first time the app reads motion activity data
        __weak GMSensors* weakSelf = self;
        void (^done)(void) = ^{ dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf finishPermissionRequest]; }); };
        if (_pedometer)
        {
            NSDate* now = [NSDate date];
            [_pedometer queryPedometerDataFromDate:[now dateByAddingTimeInterval:-60] toDate:now
                                       withHandler:^(CMPedometerData*, NSError*) { done(); }];
        }
        else if (_altimeter)
        {
            CMAltimeter* probe = [[CMAltimeter alloc] init];
            __block BOOL finished = NO;
            [probe startRelativeAltitudeUpdatesToQueue:_queue withHandler:^(CMAltitudeData*, NSError*) {
                if (finished) return;
                finished = YES;
                [probe stopRelativeAltitudeUpdates];
                done();
            }];
        }
        else done();
    }
    return static_cast<std::int32_t>(SensorsError::Ok);
}

// ---------------------------------------------------------------------------------------------------------------------
// Start / stop
// ---------------------------------------------------------------------------------------------------------------------

- (std::int32_t)sensors_start:(SensorType)type rate_hz:(double)rate_hz callback:(std::optional<GMFunction>)callback
{
    SensorsError err = SensorsError::Ok;
    std::string msg;
    if (!ValidType(type) || !(rate_hz >= 0))
    {
        err = SensorsError::InvalidArgument;
        msg = !ValidType(type) ? "unknown SensorType" : "rate_hz must be 0 or more";
    }
    else if (![self available:type])
    {
        err = SensorsError::NotAvailable;
        msg = std::string(Name(type)) + " is not available on this device";
    }
    else
    {
        const SensorsPermission p = [self permissionOf:type];
        if (p == SensorsPermission::Denied || p == SensorsPermission::Restricted)
        {
            err = SensorsError::PermissionDenied;
            msg = "Motion & Fitness access is off for this game";
        }
        else if (p == SensorsPermission::NotDetermined)
        {
            err = SensorsError::PermissionNeeded;
            msg = "call sensors_request_permission first (Motion & Fitness)";
        }
    }
    if (err != SensorsError::Ok)
    {
        GMFunction old;
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            g_last_error = msg;
            if (ValidType(type))
            {
                old = g_slots[Index(type)].callback;
                if (g_slots[Index(type)].running) [self stopSlotLocked:type];
                g_slots[Index(type)].callback = nullptr;
            }
        }
        if (callback && *callback)
        {
            SensorsReading r = EmptyReading(type, err);
            r.timestamp = Now();
            callback->call(r);
        }
        return static_cast<std::int32_t>(err);
    }

    GMFunction old;
    std::lock_guard<std::mutex> lock(g_mutex);
    Slot& s = g_slots[Index(type)];
    const bool wasRunning = s.running;
    old = s.callback;                                   // released after the lock (declared before it)
    s.rate = rate_hz;
    s.callback = callback ? *callback : GMFunction(nullptr);
    s.running = true;
    s.lastDelivered = -1; s.windowStart = -1; s.windowCount = 0; s.measuredRate = 0;
    if (!wasRunning)
    {
        s.latest = EmptyReading(type, SensorsError::Ok);
        s.count = 0;
        s.lastSampleTime = -1;
        s.baseSteps = g_pedometer_running ? g_pedometer_total : 0;
        s.lastSteps = s.baseSteps;
    }
    switch (type)
    {
        case SensorType::Pressure: if (!wasRunning) [self startAltimeterLocked]; break;
        case SensorType::Proximity: [self updateProximityLocked:YES]; break;
        case SensorType::StepCounter:
        case SensorType::StepDetector: [self updatePedometerLocked]; break;
        default: [self updateSourcesLocked]; break;
    }
    return static_cast<std::int32_t>(SensorsError::Ok);
}

- (std::int32_t)sensors_stop:(SensorType)type
{
    if (!ValidType(type))
    {
        [self setError:"unknown SensorType"];
        return static_cast<std::int32_t>(SensorsError::InvalidArgument);
    }
    GMFunction old;
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_slots[Index(type)].running) return static_cast<std::int32_t>(SensorsError::NotRunning);
    old = g_slots[Index(type)].callback;                // released after the lock
    [self stopSlotLocked:type];
    return static_cast<std::int32_t>(SensorsError::Ok);
}

- (void)sensors_stop_all
{
    std::vector<GMFunction> old;
    std::lock_guard<std::mutex> lock(g_mutex);
    for (int i = 0; i < kTypeCount; i++)
    {
        if (g_slots[i].callback) old.push_back(g_slots[i].callback);
        if (g_slots[i].running) [self stopSlotLocked:static_cast<SensorType>(i)];
        g_slots[i].callback = nullptr;
    }
    for (int g = 0; g < sn_gestures::kCount; g++)
    {
        if (!g_gestures.Running(g)) continue;
        old.push_back(g_gestures.Stop(g));
        [self updateGestureSourceLocked:g];
    }
}

- (bool)sensors_is_running:(SensorType)type
{
    if (!ValidType(type)) return false;
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_slots[Index(type)].running;
}

- (double)sensors_get_rate:(SensorType)type
{
    if (!ValidType(type)) return 0;
    std::lock_guard<std::mutex> lock(g_mutex);
    const Slot& s = g_slots[Index(type)];
    if (!s.running || s.lastSampleTime < 0 || Now() - s.lastSampleTime > 2) return 0;
    if (s.measuredRate > 0) return s.measuredRate;
    // no full second yet: what the samples so far say
    const double span = s.lastDelivered - s.windowStart;
    return s.windowCount > 0 && span > 0 ? s.windowCount / span : 0;
}

// ---------------------------------------------------------------------------------------------------------------------
// Reading
// ---------------------------------------------------------------------------------------------------------------------

- (SensorsReading)sensors_get:(SensorType)type
{
    if (!ValidType(type)) return EmptyReading(type, SensorsError::InvalidArgument);
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_slots[Index(type)].latest;
}

- (double)sensors_get_value:(SensorType)type axis:(SensorsAxis)axis
{
    if (!ValidType(type)) return 0;
    SensorsReading r;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        r = g_slots[Index(type)].latest;
    }
    switch (axis)
    {
        case SensorsAxis::X: return r.x;
        case SensorsAxis::Y: return r.y;
        case SensorsAxis::Z: return r.z;
        case SensorsAxis::W: return r.w;
        case SensorsAxis::Azimuth: return r.azimuth;
        case SensorsAxis::Pitch: return r.pitch;
        case SensorsAxis::Roll: return r.roll;
        case SensorsAxis::Accuracy: return static_cast<double>(r.accuracy);
        case SensorsAxis::Timestamp: return r.timestamp;
        case SensorsAxis::Count: return r.count;
        default: return 0;
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Axes
// ---------------------------------------------------------------------------------------------------------------------

- (void)sensors_set_axes:(SensorsAxes)axes
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_axes = axes == SensorsAxes::Device ? SensorsAxes::Device : SensorsAxes::Screen;
}

- (std::int32_t)sensors_get_axes
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return static_cast<std::int32_t>(g_axes);
}

- (void)sensors_set_screen_rotation:(std::int32_t)degrees
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_forced_rotation = degrees < 0 ? -1 : (((degrees + 45) / 90) % 4) * 90;
}

- (std::int32_t)sensors_get_screen_rotation
{
    if ([NSThread isMainThread])
    {
        const int rot = ReadInterfaceRotation();
        std::lock_guard<std::mutex> lock(g_mutex);
        g_interface_rotation = rot;
    }
    std::lock_guard<std::mutex> lock(g_mutex);
    return RotationInUse();
}

// ---------------------------------------------------------------------------------------------------------------------
// Gestures (the detection is in shared/SnGestures.h, made from gestures.core)
// ---------------------------------------------------------------------------------------------------------------------

- (std::int32_t)sensors_gesture_start:(SensorsGesture)gesture sensitivity:(double)sensitivity cooldown:(double)cooldown callback:(GMFunction)callback
{
    SensorsError err = SensorsError::Ok;
    std::string msg;
    const int g = static_cast<int>(gesture);
    bool simulate;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        simulate = g_gestures.simulate;
    }
    if (!sn_gestures::Valid(gesture))
    {
        err = SensorsError::InvalidArgument;
        msg = "unknown SensorsGesture";
    }
    else if (!(sensitivity >= 0 && sensitivity <= 1))
    {
        err = SensorsError::InvalidArgument;
        msg = "sensitivity must be 0 to 1";
    }
    else if (!simulate && ![self available:sn_gestures::SensorOf(g)])
    {
        err = SensorsError::NotAvailable;
        msg = g == sn_gestures::kCover ? "iOS gives apps no light sensor" : std::string("this device has no ") + Name(sn_gestures::SensorOf(g));
    }
    GMFunction old;                                     // released after the lock
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (err != SensorsError::Ok) g_last_error = msg;
        if (sn_gestures::Valid(gesture))
        {
            old = err == SensorsError::Ok ? g_gestures.Start(g, sensitivity, cooldown, callback) : g_gestures.Stop(g);
            [self updateGestureSourceLocked:g];
        }
    }
    if (err != SensorsError::Ok && callback) callback.call(sn_gestures::ErrorEvent(gesture, err, Now()));
    return static_cast<std::int32_t>(err);
}

- (std::int32_t)sensors_gesture_stop:(SensorsGesture)gesture
{
    if (!sn_gestures::Valid(gesture))
    {
        [self setError:"unknown SensorsGesture"];
        return static_cast<std::int32_t>(SensorsError::InvalidArgument);
    }
    const int g = static_cast<int>(gesture);
    GMFunction old;
    std::lock_guard<std::mutex> lock(g_mutex);
    if (!g_gestures.Running(g)) return static_cast<std::int32_t>(SensorsError::NotRunning);
    old = g_gestures.Stop(g);
    [self updateGestureSourceLocked:g];
    return static_cast<std::int32_t>(SensorsError::Ok);
}

- (bool)sensors_gesture_is_available:(SensorsGesture)gesture
{
    return sn_gestures::Valid(gesture) && [self available:sn_gestures::SensorOf(static_cast<int>(gesture))];
}

- (bool)sensors_gesture_is_running:(SensorsGesture)gesture
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return sn_gestures::Valid(gesture) && g_gestures.Running(static_cast<int>(gesture));
}

- (void)sensors_gesture_recenter
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_gestures.Recenter();
}

- (void)sensors_gesture_touch
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_gestures.Touch();
}

- (void)sensors_gesture_simulate:(bool)on
{
    std::vector<GMFunction> old;
    std::lock_guard<std::mutex> lock(g_mutex);
    if (g_gestures.simulate == on) return;
    for (int g = 0; g < sn_gestures::kCount; g++)
    {
        if (!g_gestures.Running(g)) continue;
        old.push_back(g_gestures.Stop(g));
        [self updateGestureSourceLocked:g];
    }
    g_gestures.simulate = on;
}

- (std::int32_t)sensors_gesture_feed:(SensorsGesture)gesture time:(double)time x:(double)x y:(double)y z:(double)z
{
    SensorsGestureEvent event{};
    GMFunction cb;
    bool fire = false;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (!sn_gestures::Valid(gesture) || !g_gestures.simulate)
        {
            g_last_error = g_gestures.simulate ? "unknown SensorsGesture" : "call sensors_gesture_simulate(true) first";
            return static_cast<std::int32_t>(SensorsError::InvalidArgument);
        }
        const int g = static_cast<int>(gesture);
        if (!g_gestures.Running(g)) return static_cast<std::int32_t>(SensorsError::NotRunning);
        fire = g_gestures.Feed(g, time, x, y, z, event, cb);
    }
    if (fire && cb) cb.call(event);
    return static_cast<std::int32_t>(SensorsError::Ok);
}

@end
