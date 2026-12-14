// Where the desktop build gets its samples: Windows.Devices.Sensors on Windows (sn_source_windows.cpp), nothing on
// macOS and Linux (sn_source.cpp). Types are SensorType numbers; values are already in GMSensors' units and device
// axes. With the environment variable GMSENSORS_FAKE=1, steady made-up samples take their place (tests).
#pragma once

#include <string>

namespace sn_source
{
    // Called on the source's own thread
    using Sink = void (*)(int type, double time, double x, double y, double z);

    struct Info
    {
        std::string name;
        std::string source;
        double max_rate = 0;                        // 0: unknown, or it only reports changes
    };

    bool Available(int type);
    Info GetInfo(int type);
    // rate: samples per second, 0 = as fast as it goes. Starting a running one changes its rate
    bool Start(int type, double rate, Sink sink);
    void Stop(int type);
    // Never call it while holding a lock the sink takes
    void Shutdown();
    // The display's rotation in degrees
    int DisplayRotation();

    // The platform's own part
    namespace platform
    {
        bool Available(int type);
        Info GetInfo(int type);
        bool Start(int type, double rate, Sink sink);
        void Stop(int type);
        int DisplayRotation();
    }
}
