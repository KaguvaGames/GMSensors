// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#import <Foundation/Foundation.h>

#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class SensorType : std::int32_t
    {
        Accelerometer = 0,
        Gyroscope = 1,
        Magnetometer = 2,
        Gravity = 3,
        LinearAcceleration = 4,
        Attitude = 5,
        Pressure = 6,
        Proximity = 7,
        Light = 8,
        StepCounter = 9,
        StepDetector = 10
    };

    enum class SensorsError : std::int32_t
    {
        Ok = 0,
        NotAvailable = -1,
        InvalidArgument = -2,
        PermissionDenied = -3,
        PermissionNeeded = -4,
        NotRunning = -5,
        Busy = -6,
        Failed = -7,
        NoActivity = -100
    };

    enum class SensorsPermission : std::int32_t
    {
        Granted = 0,
        Denied = 1,
        NotDetermined = 2,
        Restricted = 3,
        Unavailable = 4
    };

    enum class SensorsAccuracy : std::int32_t
    {
        Unknown = -1,
        Unreliable = 0,
        Low = 1,
        Medium = 2,
        High = 3
    };

    enum class SensorsAxes : std::int32_t
    {
        Device = 0,
        Screen = 1
    };

    enum class SensorsAxis : std::int32_t
    {
        X = 0,
        Y = 1,
        Z = 2,
        W = 3,
        Azimuth = 4,
        Pitch = 5,
        Roll = 6,
        Accuracy = 7,
        Timestamp = 8,
        Count = 9
    };

    enum class SensorsRate : std::int32_t
    {
        Fastest = 0,
        Normal = 5,
        UI = 16,
        Game = 50,
        High = 100
    };

    enum class SensorsGesture : std::int32_t
    {
        BackTap = 0,
        Wave = 1,
        Cover = 2,
        Tilt = 3
    };

    enum class SensorsDirection : std::int32_t
    {
        None = 0,
        Left = 1,
        Right = 2,
        Away = 3,
        Toward = 4
    };

}


namespace gm_structs
{
    struct SensorsReading;
    struct SensorsInfo;
    struct SensorsPermissionResult;
    struct SensorsGestureEvent;

    struct SensorsReading
    {
        gm_enums::SensorType type;
        gm_enums::SensorsError error;
        double x;
        double y;
        double z;
        double w;
        double azimuth;
        double pitch;
        double roll;
        gm_enums::SensorsAccuracy accuracy;
        double timestamp;
        double count;
    };

    struct SensorsInfo
    {
        gm_enums::SensorType type;
        bool available;
        std::string name;
        std::string vendor;
        std::string source;
        double max_range;
        double resolution;
        double max_rate;
        double power;
        gm_enums::SensorsPermission permission;
    };

    struct SensorsPermissionResult
    {
        gm_enums::SensorType type;
        bool granted;
        gm_enums::SensorsPermission status;
        gm_enums::SensorsError error;
        std::string message;
    };

    struct SensorsGestureEvent
    {
        gm_enums::SensorsGesture gesture;
        gm_enums::SensorsError error;
        bool active;
        std::int32_t count;
        gm_enums::SensorsDirection direction;
        double value;
        double timestamp;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::SensorsReading>(gm::byteio::IByteWriter& _buf, const gm_structs::SensorsReading& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.x);
        gm::wire::codec::writeValue(_buf, obj.y);
        gm::wire::codec::writeValue(_buf, obj.z);
        gm::wire::codec::writeValue(_buf, obj.w);
        gm::wire::codec::writeValue(_buf, obj.azimuth);
        gm::wire::codec::writeValue(_buf, obj.pitch);
        gm::wire::codec::writeValue(_buf, obj.roll);
        gm::wire::codec::writeValue(_buf, obj.accuracy);
        gm::wire::codec::writeValue(_buf, obj.timestamp);
        gm::wire::codec::writeValue(_buf, obj.count);
    }

    template<>
    inline gm_structs::SensorsReading readValue<gm_structs::SensorsReading>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::SensorsReading obj;
        obj.type = gm::wire::codec::readValue<gm_enums::SensorType>(_buf);
        obj.error = gm::wire::codec::readValue<gm_enums::SensorsError>(_buf);
        obj.x = gm::wire::codec::readValue<double>(_buf);
        obj.y = gm::wire::codec::readValue<double>(_buf);
        obj.z = gm::wire::codec::readValue<double>(_buf);
        obj.w = gm::wire::codec::readValue<double>(_buf);
        obj.azimuth = gm::wire::codec::readValue<double>(_buf);
        obj.pitch = gm::wire::codec::readValue<double>(_buf);
        obj.roll = gm::wire::codec::readValue<double>(_buf);
        obj.accuracy = gm::wire::codec::readValue<gm_enums::SensorsAccuracy>(_buf);
        obj.timestamp = gm::wire::codec::readValue<double>(_buf);
        obj.count = gm::wire::codec::readValue<double>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::SensorsInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::SensorsInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.available);
        gm::wire::codec::writeValue(_buf, obj.name);
        gm::wire::codec::writeValue(_buf, obj.vendor);
        gm::wire::codec::writeValue(_buf, obj.source);
        gm::wire::codec::writeValue(_buf, obj.max_range);
        gm::wire::codec::writeValue(_buf, obj.resolution);
        gm::wire::codec::writeValue(_buf, obj.max_rate);
        gm::wire::codec::writeValue(_buf, obj.power);
        gm::wire::codec::writeValue(_buf, obj.permission);
    }

    template<>
    inline gm_structs::SensorsInfo readValue<gm_structs::SensorsInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::SensorsInfo obj;
        obj.type = gm::wire::codec::readValue<gm_enums::SensorType>(_buf);
        obj.available = gm::wire::codec::readValue<bool>(_buf);
        obj.name = gm::wire::codec::readValue<std::string>(_buf);
        obj.vendor = gm::wire::codec::readValue<std::string>(_buf);
        obj.source = gm::wire::codec::readValue<std::string>(_buf);
        obj.max_range = gm::wire::codec::readValue<double>(_buf);
        obj.resolution = gm::wire::codec::readValue<double>(_buf);
        obj.max_rate = gm::wire::codec::readValue<double>(_buf);
        obj.power = gm::wire::codec::readValue<double>(_buf);
        obj.permission = gm::wire::codec::readValue<gm_enums::SensorsPermission>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::SensorsPermissionResult>(gm::byteio::IByteWriter& _buf, const gm_structs::SensorsPermissionResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.granted);
        gm::wire::codec::writeValue(_buf, obj.status);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.message);
    }

    template<>
    inline gm_structs::SensorsPermissionResult readValue<gm_structs::SensorsPermissionResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::SensorsPermissionResult obj;
        obj.type = gm::wire::codec::readValue<gm_enums::SensorType>(_buf);
        obj.granted = gm::wire::codec::readValue<bool>(_buf);
        obj.status = gm::wire::codec::readValue<gm_enums::SensorsPermission>(_buf);
        obj.error = gm::wire::codec::readValue<gm_enums::SensorsError>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::SensorsGestureEvent>(gm::byteio::IByteWriter& _buf, const gm_structs::SensorsGestureEvent& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.gesture);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.active);
        gm::wire::codec::writeValue(_buf, obj.count);
        gm::wire::codec::writeValue(_buf, obj.direction);
        gm::wire::codec::writeValue(_buf, obj.value);
        gm::wire::codec::writeValue(_buf, obj.timestamp);
    }

    template<>
    inline gm_structs::SensorsGestureEvent readValue<gm_structs::SensorsGestureEvent>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::SensorsGestureEvent obj;
        obj.gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(_buf);
        obj.error = gm::wire::codec::readValue<gm_enums::SensorsError>(_buf);
        obj.active = gm::wire::codec::readValue<bool>(_buf);
        obj.count = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.direction = gm::wire::codec::readValue<gm_enums::SensorsDirection>(_buf);
        obj.value = gm::wire::codec::readValue<double>(_buf);
        obj.timestamp = gm::wire::codec::readValue<double>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::SensorsReading>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::SensorsInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::SensorsPermissionResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

    template<>
    struct gm_struct_traits<gm_structs::SensorsGestureEvent>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 3;
    };

}

@protocol GMSensorsInterface <NSObject>
- (std::string)sensors_get_version;
- (std::string)sensors_last_error;
- (void)sensors_shutdown;
- (bool)sensors_is_available:(gm_enums::SensorType)type;
- (gm_structs::SensorsInfo)sensors_get_info:(gm_enums::SensorType)type;
- (std::int32_t)sensors_get_permission:(gm_enums::SensorType)type;
- (std::int32_t)sensors_request_permission:(gm_enums::SensorType)type callback:(gm::wire::GMFunction)callback;
- (std::int32_t)sensors_start:(gm_enums::SensorType)type rate_hz:(double)rate_hz callback:(std::optional<gm::wire::GMFunction>)callback;
- (std::int32_t)sensors_stop:(gm_enums::SensorType)type;
- (void)sensors_stop_all;
- (bool)sensors_is_running:(gm_enums::SensorType)type;
- (double)sensors_get_rate:(gm_enums::SensorType)type;
- (gm_structs::SensorsReading)sensors_get:(gm_enums::SensorType)type;
- (double)sensors_get_value:(gm_enums::SensorType)type axis:(gm_enums::SensorsAxis)axis;
- (void)sensors_set_axes:(gm_enums::SensorsAxes)axes;
- (std::int32_t)sensors_get_axes;
- (void)sensors_set_screen_rotation:(std::int32_t)degrees;
- (std::int32_t)sensors_get_screen_rotation;
- (std::int32_t)sensors_gesture_start:(gm_enums::SensorsGesture)gesture sensitivity:(double)sensitivity cooldown:(double)cooldown callback:(gm::wire::GMFunction)callback;
- (std::int32_t)sensors_gesture_stop:(gm_enums::SensorsGesture)gesture;
- (bool)sensors_gesture_is_available:(gm_enums::SensorsGesture)gesture;
- (bool)sensors_gesture_is_running:(gm_enums::SensorsGesture)gesture;
- (void)sensors_gesture_recenter;
- (void)sensors_gesture_touch;
- (void)sensors_gesture_simulate:(bool)on;
- (std::int32_t)sensors_gesture_feed:(gm_enums::SensorsGesture)gesture time:(double)time x:(double)x y:(double)y z:(double)z;
@end


@interface GMSensorsInternal : NSObject
- (char*)__EXT_NATIVE__sensors_get_version;
- (char*)__EXT_NATIVE__sensors_last_error;
- (double)__EXT_NATIVE__sensors_shutdown;
- (double)__EXT_NATIVE__sensors_is_available:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_get_info:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__sensors_get_permission:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_request_permission:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_start:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_stop:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_stop_all;
- (double)__EXT_NATIVE__sensors_is_running:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_get_rate:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_get:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__sensors_get_value:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_set_axes:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_get_axes;
- (double)__EXT_NATIVE__sensors_set_screen_rotation:(double)degrees;
- (double)__EXT_NATIVE__sensors_get_screen_rotation;
- (double)__EXT_NATIVE__sensors_gesture_start:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_gesture_stop:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_gesture_is_available:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_gesture_is_running:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__sensors_gesture_recenter;
- (double)__EXT_NATIVE__sensors_gesture_touch;
- (double)__EXT_NATIVE__sensors_gesture_simulate:(double)on;
- (double)__EXT_NATIVE__sensors_gesture_feed:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__GMSensors_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
@end


