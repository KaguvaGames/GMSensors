// The running gestures of the C++ platforms (iOS, Windows, macOS, Linux). Include it after the generated header.
// The detection itself is in SnGestures.h (made from gestures.core). The caller holds its own lock around every call
// and calls the callbacks outside it.
#pragma once

#include "SnGestures.h"

#include <utility>

namespace sn_gestures
{
    constexpr int kCount = 4;                       // SensorsGesture
    constexpr int kBackTap = 0, kWave = 1, kCover = 2, kTilt = 3;

    inline bool Valid(gm_enums::SensorsGesture g)
    {
        const int i = static_cast<int>(g);
        return i >= 0 && i < kCount;
    }

    // The sensor a gesture watches, and how fast (samples per second; 0 = it reports changes)
    inline gm_enums::SensorType SensorOf(int g)
    {
        if (g == kWave) return gm_enums::SensorType::Proximity;
        if (g == kCover) return gm_enums::SensorType::Light;
        return gm_enums::SensorType::Accelerometer;
    }
    inline double RateOf(int g) { return g == kBackTap ? 200.0 : g == kTilt ? 50.0 : 0.0; }

    inline gm_structs::SensorsGestureEvent ErrorEvent(gm_enums::SensorsGesture g, gm_enums::SensorsError error, double time)
    {
        gm_structs::SensorsGestureEvent e{};
        e.gesture = Valid(g) ? g : gm_enums::SensorsGesture::BackTap;
        e.error = error;
        e.direction = gm_enums::SensorsDirection::None;
        e.timestamp = time;
        return e;
    }

    class Slots
    {
    public:
        bool simulate = false;

        bool Running(int g) const { return slots_[g].running; }
        // Watching the real sensor
        bool Live(int g) const { return slots_[g].running && !simulate; }

        // Returns the callback it replaces: let it go outside the lock
        gm::wire::GMFunction Start(int g, double sensitivity, double cooldown, const gm::wire::GMFunction& callback)
        {
            Slot& s = slots_[g];
            gm::wire::GMFunction old = s.callback;
            gestureReset(s.state, g, sensitivity, cooldown);
            s.callback = callback;
            s.running = true;
            return old;
        }

        gm::wire::GMFunction Stop(int g)
        {
            gm::wire::GMFunction old = slots_[g].callback;
            slots_[g].callback = gm::wire::GMFunction(nullptr);
            slots_[g].running = false;
            return old;
        }

        void Recenter() { slots_[kTilt].state[S_READY] = 0; }
        void Touch() { slots_[kBackTap].state[T_TOUCHED] = 1; }

        // One sample. True: call callback(event) outside the lock
        bool Feed(int g, double t, double x, double y, double z, gm_structs::SensorsGestureEvent& event, gm::wire::GMFunction& callback)
        {
            Slot& s = slots_[g];
            if (!s.running) return false;
            double o[5] = { 0, 0, 0, 0, 0 };
            if (!(gestureStep(g, s.state, o, t, x, y, z) > 0)) return false;
            event = gm_structs::SensorsGestureEvent{};
            event.gesture = static_cast<gm_enums::SensorsGesture>(g);
            event.error = gm_enums::SensorsError::Ok;
            event.active = o[0] > 0;
            event.count = static_cast<std::int32_t>(o[1]);
            event.direction = static_cast<gm_enums::SensorsDirection>(static_cast<int>(o[2]));
            event.value = o[3];
            event.timestamp = o[4];
            callback = s.callback;
            return true;
        }

    private:
        struct Slot
        {
            bool running = false;
            gm::wire::GMFunction callback{ nullptr };
            double state[GS_SIZE] = {};
        };
        Slot slots_[kCount];
    };
}
