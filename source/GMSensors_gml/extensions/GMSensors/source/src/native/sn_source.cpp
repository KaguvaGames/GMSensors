#if defined(_MSC_VER) && !defined(_CRT_SECURE_NO_WARNINGS)
#define _CRT_SECURE_NO_WARNINGS
#endif
#include "sn_source.h"

#include <atomic>
#include <chrono>
#include <cstdlib>
#include <mutex>
#include <thread>

namespace
{
    constexpr int kTypes = 11, kAccelerometer = 0, kGyroscope = 1, kLight = 8;

    bool Fake()
    {
        static const bool on = [] { const char* v = std::getenv("GMSENSORS_FAKE"); return v && v[0] == '1'; }();
        return on;
    }
    bool FakeHas(int type) { return type == kAccelerometer || type == kGyroscope || type == kLight; }

    std::atomic<bool> g_on[kTypes];
    std::atomic<bool> g_quit{ false };
    std::atomic<sn_source::Sink> g_sink{ nullptr };
    std::mutex g_thread_mutex;
    std::thread g_thread;

    // Accelerometer 1 / 9 / 3.5 and gyroscope 0.1 / 0.2 / 0.3, about 100 times a second; light 123 once
    void FakeLoop()
    {
        bool light_told = false;
        while (!g_quit)
        {
            const double t = std::chrono::duration<double>(std::chrono::steady_clock::now().time_since_epoch()).count();
            if (const auto sink = g_sink.load())
            {
                if (g_on[kAccelerometer]) sink(kAccelerometer, t, 1.0, 9.0, 3.5);
                if (g_on[kGyroscope]) sink(kGyroscope, t, 0.1, 0.2, 0.3);
                const bool light = g_on[kLight];
                if (light && !light_told) sink(kLight, t, 123.0, 0.0, 0.0);
                light_told = light;
            }
            std::this_thread::sleep_for(std::chrono::milliseconds(10));
        }
    }
}

namespace sn_source
{
    bool Available(int type) { return Fake() ? FakeHas(type) : platform::Available(type); }

    Info GetInfo(int type)
    {
        if (!Fake()) return platform::GetInfo(type);
        Info i;
        if (FakeHas(type))
        {
            i.name = "made-up sensor";
            i.source = "GMSENSORS_FAKE";
            i.max_rate = type == kLight ? 0 : 100;
        }
        return i;
    }

    bool Start(int type, double rate, Sink sink)
    {
        if (!Fake()) return platform::Start(type, rate, sink);
        if (!FakeHas(type)) return false;
        std::lock_guard<std::mutex> lock(g_thread_mutex);
        g_sink = sink;
        g_on[type] = true;
        if (!g_thread.joinable())
        {
            g_quit = false;
            g_thread = std::thread(FakeLoop);
        }
        return true;
    }

    void Stop(int type)
    {
        if (!Fake()) platform::Stop(type);
        else if (type >= 0 && type < kTypes) g_on[type] = false;
    }

    void Shutdown()
    {
        for (int i = 0; i < kTypes; i++) Stop(i);
        std::lock_guard<std::mutex> lock(g_thread_mutex);
        g_quit = true;
        if (g_thread.joinable()) g_thread.join();
    }

    int DisplayRotation() { return platform::DisplayRotation(); }
}

#ifndef _WIN32
// macOS and Linux: Apple has no public API for a Mac's motion, lid or light sensors, and Linux is not done
namespace sn_source::platform
{
    bool Available(int) { return false; }
    Info GetInfo(int) { return {}; }
    bool Start(int, double, Sink) { return false; }
    void Stop(int) {}
    int DisplayRotation() { return 0; }
}
#endif
