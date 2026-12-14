// GMSensors on Windows, macOS and Linux. Windows laptops and tablets may have an accelerometer, a gyroscope and a light
// sensor (sn_source_windows.cpp); every other sensor, and everything on macOS and Linux, reports NotAvailable. The
// functions behave like the mobile ones (argument checks, one error callback per failed start or permission
// request, axes settings), so a game runs the same code everywhere.

#include "GMSensors_native.h"
#include "../shared/SnGestureSlots.h"
#include "sn_source.h"

#include <algorithm>
#include <chrono>
#include <mutex>
#include <string>

using namespace gm::wire;
using namespace gm_structs;
using namespace gm_enums;

namespace
{
    constexpr int kTypeCount = 11;
#if defined(_WIN32)
    constexpr const char* kVersion = "GMSensors 1.1.0 (Windows)";
    constexpr const char* kNoSensor = "this PC has no such sensor, or Windows does not know it";
#elif defined(__APPLE__)
    constexpr const char* kVersion = "GMSensors 1.1.0 (macOS: no sensors)";
    constexpr const char* kNoSensor = "no sensors on this platform";
#else
    constexpr const char* kVersion = "GMSensors 1.1.0 (Linux: no sensors)";
    constexpr const char* kNoSensor = "no sensors on this platform";
#endif

    struct Slot
    {
        bool running = false;
        double rate = 0;
        GMFunction callback{ nullptr };
        SensorsReading latest{};
        double count = 0;
        double last_delivered = -1;
        double window_start = -1;
        int window_count = 0;
        double measured_rate = 0;
        double last_sample = -1;                    // on our own clock
    };

    // The sources call back on their own threads. g_mutex guards the state; it is never held while a source is started
    // or stopped (g_control keeps those in order, and is always taken first).
    std::mutex g_mutex, g_control;
    Slot g_slots[kTypeCount];
    sn_gestures::Slots g_gestures;
    std::string g_last_error;
    SensorsAxes g_axes = SensorsAxes::Screen;
    std::int32_t g_forced_rotation = -1;
    std::int32_t g_display_rotation = 0;
    double g_rotation_checked = -1;

    double Now() { return std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count(); }

    // A knock lasts a few hundredths of a second: below 50 samples a second most of them fall between two samples, and
    // many laptops stop at 25 or less
    constexpr double kBackTapMinRate = 50;

    bool TooSlow(int gesture)
    {
        if (gesture != sn_gestures::kBackTap) return false;
        const double max = sn_source::GetInfo(static_cast<int>(sn_gestures::SensorOf(gesture))).max_rate;
        return max > 0 && max < kBackTapMinRate;
    }

    bool ValidType(SensorType type)
    {
        const auto t = static_cast<std::int32_t>(type);
        return t >= 0 && t < kTypeCount;
    }
    int Index(SensorType t) { return static_cast<int>(t); }

    void SetError(std::string message)
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        g_last_error = std::move(message);
    }

    SensorsReading EmptyReading(SensorType type, SensorsError error)
    {
        SensorsReading r{};
        r.type = ValidType(type) ? type : SensorType::Accelerometer;
        r.error = error;
        r.accuracy = SensorsAccuracy::Unknown;
        return r;
    }

    std::int32_t NormaliseRotation(std::int32_t degrees)
    {
        if (degrees < 0) return -1;
        const std::int32_t q = (degrees + 45) / 90;
        return (q % 4) * 90;
    }

    // Caller holds g_mutex
    std::int32_t RotationInUse()
    {
        if (g_forced_rotation >= 0) return g_forced_rotation;
        const double now = Now();
        if (g_rotation_checked < 0 || now - g_rotation_checked > 0.5)
        {
            g_rotation_checked = now;
            g_display_rotation = sn_source::DisplayRotation();
        }
        return g_display_rotation;
    }

    // Caller holds g_mutex. Throttles, measures the delivered rate, stores the reading. True: call the callback
    bool Deliver(SensorType type, SensorsReading& r, double ts)
    {
        Slot& s = g_slots[Index(type)];
        if (!s.running) return false;
        if (type != SensorType::Light && s.rate > 0 && s.last_delivered >= 0 && ts - s.last_delivered < 0.9 / s.rate) return false;
        if (s.window_start < 0) s.window_start = ts;
        else s.window_count++;
        if (ts - s.window_start >= 1)
        {
            s.measured_rate = s.window_count / (ts - s.window_start);
            s.window_start = ts;
            s.window_count = 0;
        }
        s.last_delivered = ts;
        s.last_sample = Now();
        s.count += 1;
        r.count = s.count;
        r.timestamp = ts;
        s.latest = r;
        return true;
    }

    void OnSample(int type, double time, double x, double y, double z)
    {
        const auto t = static_cast<SensorType>(type);
        SensorsReading r = EmptyReading(t, SensorsError::Ok);
        r.accuracy = SensorsAccuracy::High;
        GMFunction callback;
        GMFunction gesture_callback[sn_gestures::kCount];
        SensorsGestureEvent event[sn_gestures::kCount]{};
        bool deliver = false;
        bool fire[sn_gestures::kCount] = {};
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            if (t != SensorType::Light && g_axes == SensorsAxes::Screen)
            {
                const double ox = x, oy = y;
                switch (RotationInUse())
                {
                    case 90: x = -oy; y = ox; break;
                    case 180: x = -ox; y = -oy; break;
                    case 270: x = oy; y = -ox; break;
                    default: break;
                }
            }
            r.x = x;
            r.y = y;
            r.z = z;
            deliver = Deliver(t, r, time);
            if (deliver) callback = g_slots[type].callback;
            for (int g = 0; g < sn_gestures::kCount; g++)
            {
                if (sn_gestures::SensorOf(g) == t && g_gestures.Live(g))
                    fire[g] = g_gestures.Feed(g, time, x, y, z, event[g], gesture_callback[g]);
            }
        }
        if (deliver && callback) callback.call(r);
        for (int g = 0; g < sn_gestures::kCount; g++)
        {
            if (fire[g] && gesture_callback[g]) gesture_callback[g].call(event[g]);
        }
    }

    // Starts, re-times or stops the source of a type for whoever needs it now. Caller holds g_control, not g_mutex
    bool UpdateSource(SensorType type)
    {
        bool wanted = false, fastest = false;       // fastest: someone asked for "as fast as it goes"
        double rate = 0;
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            const Slot& s = g_slots[Index(type)];
            if (s.running)
            {
                wanted = true;
                rate = s.rate;
                fastest = s.rate <= 0;
            }
            for (int g = 0; g < sn_gestures::kCount; g++)
            {
                if (sn_gestures::SensorOf(g) != type || !g_gestures.Live(g)) continue;
                wanted = true;
                rate = std::max(rate, sn_gestures::RateOf(g));
                if (sn_gestures::RateOf(g) <= 0) fastest = true;
            }
        }
        if (wanted) return sn_source::Start(Index(type), fastest ? 0 : rate, &OnSample);
        sn_source::Stop(Index(type));
        return true;
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Library, discovery
// ---------------------------------------------------------------------------------------------------------------------

std::string sensors_get_version()
{
    return kVersion;
}

std::string sensors_last_error()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return g_last_error;
}

void sensors_shutdown()
{
    sensors_stop_all();
    std::lock_guard<std::mutex> control(g_control);
    sn_source::Shutdown();
}

bool sensors_is_available(SensorType type)
{
    return ValidType(type) && sn_source::Available(Index(type));
}

SensorsInfo sensors_get_info(SensorType type)
{
    SensorsInfo info{};
    info.type = ValidType(type) ? type : SensorType::Accelerometer;
    info.available = sensors_is_available(type);
    info.permission = info.available ? SensorsPermission::Granted : SensorsPermission::Unavailable;
    if (info.available)
    {
        const sn_source::Info i = sn_source::GetInfo(Index(type));
        info.name = i.name;
        info.source = i.source;
        info.max_rate = i.max_rate;
    }
    return info;
}

std::int32_t sensors_get_permission(SensorType type)
{
    return static_cast<std::int32_t>(sensors_is_available(type) ? SensorsPermission::Granted : SensorsPermission::Unavailable);
}

std::int32_t sensors_request_permission(SensorType type, const GMFunction& callback)
{
    SensorsPermissionResult result{};
    result.type = ValidType(type) ? type : SensorType::Accelerometer;
    result.granted = sensors_is_available(type);
    result.status = result.granted ? SensorsPermission::Granted : SensorsPermission::Unavailable;
    result.error = !ValidType(type) ? SensorsError::InvalidArgument : result.granted ? SensorsError::Ok : SensorsError::NotAvailable;
    if (!result.granted)
    {
        result.message = ValidType(type) ? kNoSensor : "unknown SensorType";
        SetError(result.message);
    }
    callback.call(result);
    return static_cast<std::int32_t>(result.error);
}

// ---------------------------------------------------------------------------------------------------------------------
// Start / stop / read
// ---------------------------------------------------------------------------------------------------------------------

std::int32_t sensors_start(SensorType type, double rate_hz, const std::optional<GMFunction>& callback)
{
    std::lock_guard<std::mutex> control(g_control);
    SensorsError error = SensorsError::Ok;
    std::string message;
    if (!ValidType(type))
    {
        error = SensorsError::InvalidArgument;
        message = "unknown SensorType " + std::to_string(static_cast<std::int32_t>(type));
    }
    else if (!(rate_hz >= 0.0))
    {
        error = SensorsError::InvalidArgument;
        message = "rate_hz must be 0 or more";
    }
    else if (!sn_source::Available(Index(type)))
    {
        error = SensorsError::NotAvailable;
        message = kNoSensor;
    }
    if (ValidType(type))
    {
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            Slot& s = g_slots[Index(type)];
            s.callback = nullptr;
            if (error == SensorsError::Ok)
            {
                if (!s.running)
                {
                    s.latest = EmptyReading(type, SensorsError::Ok);
                    s.count = 0;
                    s.last_sample = -1;
                }
                s.running = true;
                s.rate = rate_hz;
                if (callback) s.callback = *callback;
                s.last_delivered = -1;
                s.window_start = -1;
                s.window_count = 0;
                s.measured_rate = 0;
            }
            else s.running = false;
        }
        if (!UpdateSource(type) && error == SensorsError::Ok)
        {
            error = SensorsError::Failed;
            message = "Windows refused to start the sensor";
            std::lock_guard<std::mutex> lock(g_mutex);
            g_slots[Index(type)].running = false;
            g_slots[Index(type)].callback = nullptr;
        }
    }
    if (error != SensorsError::Ok)
    {
        SetError(message);
        if (callback) callback->call(EmptyReading(type, error));
    }
    return static_cast<std::int32_t>(error);
}

std::int32_t sensors_stop(SensorType type)
{
    if (!ValidType(type))
    {
        SetError("unknown SensorType");
        return static_cast<std::int32_t>(SensorsError::InvalidArgument);
    }
    std::lock_guard<std::mutex> control(g_control);
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        Slot& s = g_slots[Index(type)];
        if (!s.running) return static_cast<std::int32_t>(SensorsError::NotRunning);
        s.callback = nullptr;
        s.running = false;
        s.measured_rate = 0;
    }
    UpdateSource(type);
    return static_cast<std::int32_t>(SensorsError::Ok);
}

void sensors_stop_all()
{
    for (int i = 0; i < kTypeCount; i++) sensors_stop(static_cast<SensorType>(i));
    for (int g = 0; g < sn_gestures::kCount; g++) sensors_gesture_stop(static_cast<SensorsGesture>(g));
}

bool sensors_is_running(SensorType type)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return ValidType(type) && g_slots[Index(type)].running;
}

double sensors_get_rate(SensorType type)
{
    if (!ValidType(type)) return 0.0;
    std::lock_guard<std::mutex> lock(g_mutex);
    const Slot& s = g_slots[Index(type)];
    if (!s.running || s.last_sample < 0 || Now() - s.last_sample > 2) return 0.0;
    if (s.measured_rate > 0) return s.measured_rate;
    const double span = s.last_delivered - s.window_start;
    return s.window_count > 0 && span > 0 ? s.window_count / span : 0.0;
}

SensorsReading sensors_get(SensorType type)
{
    if (!ValidType(type)) return EmptyReading(type, SensorsError::Ok);
    std::lock_guard<std::mutex> lock(g_mutex);
    const Slot& s = g_slots[Index(type)];
    return s.count > 0 ? s.latest : EmptyReading(type, SensorsError::Ok);
}

double sensors_get_value(SensorType type, SensorsAxis axis)
{
    if (!ValidType(type)) return 0.0;
    const SensorsReading r = sensors_get(type);
    switch (axis)
    {
        case SensorsAxis::X: return r.x;
        case SensorsAxis::Y: return r.y;
        case SensorsAxis::Z: return r.z;
        case SensorsAxis::Accuracy: return static_cast<double>(r.accuracy);
        case SensorsAxis::Timestamp: return r.timestamp;
        case SensorsAxis::Count: return r.count;
        default: return 0.0;                        // w and the angles: Attitude only
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Axes
// ---------------------------------------------------------------------------------------------------------------------

void sensors_set_axes(SensorsAxes axes)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_axes = (axes == SensorsAxes::Device) ? SensorsAxes::Device : SensorsAxes::Screen;
}

std::int32_t sensors_get_axes()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return static_cast<std::int32_t>(g_axes);
}

void sensors_set_screen_rotation(std::int32_t degrees)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_forced_rotation = NormaliseRotation(degrees);
}

std::int32_t sensors_get_screen_rotation()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return RotationInUse();
}

// ---------------------------------------------------------------------------------------------------------------------
// Gestures
// ---------------------------------------------------------------------------------------------------------------------

std::int32_t sensors_gesture_start(SensorsGesture gesture, double sensitivity, double cooldown, const GMFunction& callback)
{
    std::lock_guard<std::mutex> control(g_control);
    SensorsError error = SensorsError::Ok;
    std::string message;
    const int g = static_cast<int>(gesture);
    bool simulate = false;
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        simulate = g_gestures.simulate;
    }
    if (!sn_gestures::Valid(gesture))
    {
        error = SensorsError::InvalidArgument;
        message = "unknown SensorsGesture " + std::to_string(g);
    }
    else if (!(sensitivity >= 0.0 && sensitivity <= 1.0))
    {
        error = SensorsError::InvalidArgument;
        message = "sensitivity must be 0 to 1";
    }
    else if (!simulate && !sn_source::Available(Index(sn_gestures::SensorOf(g))))
    {
        error = SensorsError::NotAvailable;
        message = kNoSensor;
    }
    else if (!simulate && TooSlow(g))
    {
        error = SensorsError::NotAvailable;
        message = "this PC's accelerometer is too slow to see a knock (BackTap needs 50 samples a second)";
    }
    if (sn_gestures::Valid(gesture))
    {
        {
            std::lock_guard<std::mutex> lock(g_mutex);
            if (error == SensorsError::Ok) g_gestures.Start(g, sensitivity, cooldown, callback);
            else g_gestures.Stop(g);
        }
        if (!UpdateSource(sn_gestures::SensorOf(g)) && error == SensorsError::Ok)
        {
            error = SensorsError::Failed;
            message = "Windows refused to start the sensor";
            std::lock_guard<std::mutex> lock(g_mutex);
            g_gestures.Stop(g);
        }
    }
    if (error != SensorsError::Ok)
    {
        SetError(message);
        callback.call(sn_gestures::ErrorEvent(gesture, error, Now()));
    }
    return static_cast<std::int32_t>(error);
}

std::int32_t sensors_gesture_stop(SensorsGesture gesture)
{
    if (!sn_gestures::Valid(gesture))
    {
        SetError("unknown SensorsGesture");
        return static_cast<std::int32_t>(SensorsError::InvalidArgument);
    }
    std::lock_guard<std::mutex> control(g_control);
    const int g = static_cast<int>(gesture);
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (!g_gestures.Running(g)) return static_cast<std::int32_t>(SensorsError::NotRunning);
        g_gestures.Stop(g);
    }
    UpdateSource(sn_gestures::SensorOf(g));
    return static_cast<std::int32_t>(SensorsError::Ok);
}

bool sensors_gesture_is_available(SensorsGesture gesture)
{
    if (!sn_gestures::Valid(gesture)) return false;
    const int g = static_cast<int>(gesture);
    return sn_source::Available(Index(sn_gestures::SensorOf(g))) && !TooSlow(g);
}

bool sensors_gesture_is_running(SensorsGesture gesture)
{
    std::lock_guard<std::mutex> lock(g_mutex);
    return sn_gestures::Valid(gesture) && g_gestures.Running(static_cast<int>(gesture));
}

void sensors_gesture_recenter()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_gestures.Recenter();
}

void sensors_gesture_touch()
{
    std::lock_guard<std::mutex> lock(g_mutex);
    g_gestures.Touch();
}

void sensors_gesture_simulate(bool on)
{
    {
        std::lock_guard<std::mutex> lock(g_mutex);
        if (g_gestures.simulate == on) return;
    }
    for (int g = 0; g < sn_gestures::kCount; g++) sensors_gesture_stop(static_cast<SensorsGesture>(g));
    std::lock_guard<std::mutex> lock(g_mutex);
    g_gestures.simulate = on;
}

std::int32_t sensors_gesture_feed(SensorsGesture gesture, double time, double x, double y, double z)
{
    SensorsGestureEvent event{};
    GMFunction callback;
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
        fire = g_gestures.Feed(g, time, x, y, z, event, callback);
    }
    if (fire && callback) callback.call(event);
    return static_cast<std::int32_t>(SensorsError::Ok);
}
