// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMSensorsInternal_native.h"
#include "GMSensorsInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMSensors_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

GMEXPORT char* __EXT_NATIVE__sensors_get_version()
{
    static std::string __result;
    __result = sensors_get_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__sensors_last_error()
{
    static std::string __result;
    __result = sensors_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__sensors_shutdown()
{
    sensors_shutdown();
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_is_available(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    auto&& __result = sensors_is_available(type);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_get_info(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    auto&& __result = sensors_get_info(type);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct SensorsInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_get_permission(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    auto&& __result = sensors_get_permission(type);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_request_permission(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = sensors_request_permission(type, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_start(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    // field: rate_hz, type: Float64
    double rate_hz = gm::wire::codec::readValue<double>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    auto&& __result = sensors_start(type, rate_hz, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_stop(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    auto&& __result = sensors_stop(type);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_stop_all()
{
    sensors_stop_all();
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_is_running(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    auto&& __result = sensors_is_running(type);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_get_rate(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    auto&& __result = sensors_get_rate(type);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_get(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    auto&& __result = sensors_get(type);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct SensorsReading
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_get_value(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    // field: axis, type: enum SensorsAxis
    gm_enums::SensorsAxis axis = gm::wire::codec::readValue<gm_enums::SensorsAxis>(__br);

    auto&& __result = sensors_get_value(type, axis);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_set_axes(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: axes, type: enum SensorsAxes
    gm_enums::SensorsAxes axes = gm::wire::codec::readValue<gm_enums::SensorsAxes>(__br);

    sensors_set_axes(axes);
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_get_axes()
{
    auto&& __result = sensors_get_axes();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_set_screen_rotation(double degrees)
{
    sensors_set_screen_rotation(static_cast<std::int32_t>(degrees));
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_get_screen_rotation()
{
    auto&& __result = sensors_get_screen_rotation();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_start(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    // field: sensitivity, type: Float64
    double sensitivity = gm::wire::codec::readValue<double>(__br);

    // field: cooldown, type: Float64
    double cooldown = gm::wire::codec::readValue<double>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = sensors_gesture_start(gesture, sensitivity, cooldown, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_stop(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    auto&& __result = sensors_gesture_stop(gesture);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_is_available(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    auto&& __result = sensors_gesture_is_available(gesture);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_is_running(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    auto&& __result = sensors_gesture_is_running(gesture);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_recenter()
{
    sensors_gesture_recenter();
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_touch()
{
    sensors_gesture_touch();
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_simulate(double on)
{
    sensors_gesture_simulate(static_cast<bool>(on));
    return 0;
}

GMEXPORT double __EXT_NATIVE__sensors_gesture_feed(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    // field: time, type: Float64
    double time = gm::wire::codec::readValue<double>(__br);

    // field: x, type: Float64
    double x = gm::wire::codec::readValue<double>(__br);

    // field: y, type: Float64
    double y = gm::wire::codec::readValue<double>(__br);

    // field: z, type: Float64
    double z = gm::wire::codec::readValue<double>(__br);

    auto&& __result = sensors_gesture_feed(gesture, time, x, y, z);
    return static_cast<double>(__result);
}

