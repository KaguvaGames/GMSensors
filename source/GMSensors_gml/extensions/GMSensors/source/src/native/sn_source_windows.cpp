// Windows: the accelerometer, gyroscope and light sensor of laptops and tablets that have them, through
// Windows.Devices.Sensors. Most plain laptops have only a light sensor or none; 2-in-1s usually have them all.
#ifdef _WIN32

#include "sn_source.h"

#include <algorithm>
#include <mutex>

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#include <combaseapi.h>
#include <winrt/Windows.Devices.Sensors.h>
#include <winrt/Windows.Foundation.h>

#pragma comment(lib, "windowsapp")

namespace
{
    namespace sensors = winrt::Windows::Devices::Sensors;

    constexpr int kAccelerometer = 0, kGyroscope = 1, kLight = 8;
    constexpr double kG = 9.80665, kRad = 0.017453292519943295;

    template <class Sensor>
    struct Device
    {
        Sensor sensor{ nullptr };
        winrt::event_token token{};
        bool on = false;
    };

    struct Devices
    {
        std::mutex mutex;
        bool looked = false;
        Device<sensors::Accelerometer> accelerometer;
        Device<sensors::Gyrometer> gyroscope;
        Device<sensors::LightSensor> light;
    };

    // Never destroyed: releasing WinRT objects while the process unloads its DLLs can hang
    Devices& All()
    {
        static Devices* d = new Devices();
        return *d;
    }

    template <class Sensor>
    void Find(Device<Sensor>& d)
    {
        try { d.sensor = Sensor::GetDefault(); }
        catch (const winrt::hresult_error&) { d.sensor = nullptr; }
    }

    // Caller holds the mutex
    Devices& Look()
    {
        Devices& d = All();
        if (!d.looked)
        {
            d.looked = true;
            CO_MTA_USAGE_COOKIE cookie = nullptr;
            (void)CoIncrementMTAUsage(&cookie);     // so the game's thread needs no COM set-up of its own
            Find(d.accelerometer);
            Find(d.gyroscope);
            Find(d.light);
        }
        return d;
    }

    double Seconds(const winrt::Windows::Foundation::DateTime& t)
    {
        return static_cast<double>(t.time_since_epoch().count()) * 1e-7;
    }

    template <class Sensor, class Handler>
    bool StartDevice(Device<Sensor>& d, double rate, Handler handler)
    {
        if (!d.sensor) return false;
        try
        {
            const std::uint32_t wanted = rate > 0 ? static_cast<std::uint32_t>(std::min(1000.0 / rate, 10000.0)) : 0;
            const std::uint32_t least = d.sensor.MinimumReportInterval();
            d.sensor.ReportInterval(std::max(wanted, least));
            if (!d.on)
            {
                d.token = d.sensor.ReadingChanged(handler);
                d.on = true;
            }
            return true;
        }
        catch (const winrt::hresult_error&) { return false; }
    }

    template <class Sensor>
    void StopDevice(Device<Sensor>& d)
    {
        if (!d.on) return;
        d.on = false;
        try
        {
            d.sensor.ReadingChanged(d.token);
            d.sensor.ReportInterval(0);
        }
        catch (const winrt::hresult_error&) {}
    }

    template <class Sensor>
    sn_source::Info Describe(const Device<Sensor>& d, const char* name, bool streams)
    {
        sn_source::Info i;
        if (!d.sensor) return i;
        i.name = name;
        i.source = "Windows.Devices.Sensors";
        try
        {
            const double ms = d.sensor.MinimumReportInterval();
            if (streams && ms > 0) i.max_rate = 1000.0 / ms;
        }
        catch (const winrt::hresult_error&) {}
        return i;
    }
}

namespace sn_source::platform
{
    bool Available(int type)
    {
        std::lock_guard<std::mutex> lock(All().mutex);
        const Devices& d = Look();
        if (type == kAccelerometer) return d.accelerometer.sensor != nullptr;
        if (type == kGyroscope) return d.gyroscope.sensor != nullptr;
        if (type == kLight) return d.light.sensor != nullptr;
        return false;
    }

    Info GetInfo(int type)
    {
        std::lock_guard<std::mutex> lock(All().mutex);
        const Devices& d = Look();
        if (type == kAccelerometer) return Describe(d.accelerometer, "Accelerometer", true);
        if (type == kGyroscope) return Describe(d.gyroscope, "Gyrometer", true);
        if (type == kLight) return Describe(d.light, "LightSensor", false);
        return {};
    }

    bool Start(int type, double rate, Sink sink)
    {
        std::lock_guard<std::mutex> lock(All().mutex);
        Devices& d = Look();
        // Windows gives acceleration in g and as the pull of gravity (flat, screen up: z = -1): the other sign here
        if (type == kAccelerometer)
            return StartDevice(d.accelerometer, rate, [sink](const sensors::Accelerometer&, const sensors::AccelerometerReadingChangedEventArgs& e) {
                const auto r = e.Reading();
                sink(kAccelerometer, Seconds(r.Timestamp()), -r.AccelerationX() * kG, -r.AccelerationY() * kG, -r.AccelerationZ() * kG);
            });
        if (type == kGyroscope)
            return StartDevice(d.gyroscope, rate, [sink](const sensors::Gyrometer&, const sensors::GyrometerReadingChangedEventArgs& e) {
                const auto r = e.Reading();
                sink(kGyroscope, Seconds(r.Timestamp()), r.AngularVelocityX() * kRad, r.AngularVelocityY() * kRad, r.AngularVelocityZ() * kRad);
            });
        if (type == kLight)
            return StartDevice(d.light, rate, [sink](const sensors::LightSensor&, const sensors::LightSensorReadingChangedEventArgs& e) {
                const auto r = e.Reading();
                sink(kLight, Seconds(r.Timestamp()), r.IlluminanceInLux(), 0, 0);
            });
        return false;
    }

    void Stop(int type)
    {
        std::lock_guard<std::mutex> lock(All().mutex);
        Devices& d = All();
        if (type == kAccelerometer) StopDevice(d.accelerometer);
        if (type == kGyroscope) StopDevice(d.gyroscope);
        if (type == kLight) StopDevice(d.light);
    }

    int DisplayRotation()
    {
        DEVMODEW mode{};
        mode.dmSize = sizeof(mode);
        if (!EnumDisplaySettingsW(nullptr, ENUM_CURRENT_SETTINGS, &mode)) return 0;
        return static_cast<int>(mode.dmDisplayOrientation % 4) * 90;
    }
}

#endif
