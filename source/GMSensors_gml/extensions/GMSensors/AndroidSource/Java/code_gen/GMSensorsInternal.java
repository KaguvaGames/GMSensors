// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};

import java.nio.ByteBuffer;
import java.util.*;
import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.records.*;
import ${YYAndroidPackageName}.codecs.*;
import ${YYAndroidPackageName}.enums.*;

public abstract class GMSensorsInternal extends RunnerSocial implements GMSensorsInterface {

    private final GMExtWire.DispatchQueue __dispatch_queue = new GMExtWire.DispatchQueue();
    public double __EXT_NATIVE__GMSensors_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __dispatch_queue.fetch(__ret_buffer);
    }

    public String __EXT_NATIVE__sensors_get_version()
    {
        String __result = sensors_get_version();
        return __result;
    }

    public String __EXT_NATIVE__sensors_last_error()
    {
        String __result = sensors_last_error();
        return __result;
    }

    public double __EXT_NATIVE__sensors_shutdown()
    {
        sensors_shutdown();
        return 0;
    }

    public double __EXT_NATIVE__sensors_is_available(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        boolean __result = sensors_is_available(type);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__sensors_get_info(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        SensorsInfo __result = sensors_get_info(type);

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: struct SensorsInfo
        SensorsInfoCodec.write(__ret_buffer_writer, __result);

        return 0;
    }

    public double __EXT_NATIVE__sensors_get_permission(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        int __result = sensors_get_permission(type);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_request_permission(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = sensors_request_permission(type, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_start(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        // field: rate_hz, type: Float64
        double rate_hz = GMExtWire.readF64(__arg_buffer);

        // field: callback, type: optional<Function>
        java.util.Optional<GMFunction> callback = java.util.Optional.empty();
        if (GMExtWire.readBool(__arg_buffer))
        {
            GMFunction __opt_callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);
            callback = java.util.Optional.of(__opt_callback);
        }

        int __result = sensors_start(type, rate_hz, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_stop(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        int __result = sensors_stop(type);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_stop_all()
    {
        sensors_stop_all();
        return 0;
    }

    public double __EXT_NATIVE__sensors_is_running(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        boolean __result = sensors_is_running(type);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__sensors_get_rate(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        double __result = sensors_get_rate(type);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_get(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        SensorsReading __result = sensors_get(type);

        GMExtWire.order(__ret_buffer);
        GMExtWire.IByteWriter __ret_buffer_writer = new GMExtWire.GMBufferWriter(__ret_buffer);
        // return: __result, type: struct SensorsReading
        SensorsReadingCodec.write(__ret_buffer_writer, __result);

        return 0;
    }

    public double __EXT_NATIVE__sensors_get_value(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: type, type: enum SensorType
        SensorType type = SensorType.from(GMExtWire.readI32(__arg_buffer));

        // field: axis, type: enum SensorsAxis
        SensorsAxis axis = SensorsAxis.from(GMExtWire.readI32(__arg_buffer));

        double __result = sensors_get_value(type, axis);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_set_axes(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: axes, type: enum SensorsAxes
        SensorsAxes axes = SensorsAxes.from(GMExtWire.readI32(__arg_buffer));

        sensors_set_axes(axes);
        return 0;
    }

    public double __EXT_NATIVE__sensors_get_axes()
    {
        int __result = sensors_get_axes();
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_set_screen_rotation(double degrees)
    {
        sensors_set_screen_rotation((int)degrees);
        return 0;
    }

    public double __EXT_NATIVE__sensors_get_screen_rotation()
    {
        int __result = sensors_get_screen_rotation();
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_gesture_start(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: gesture, type: enum SensorsGesture
        SensorsGesture gesture = SensorsGesture.from(GMExtWire.readI32(__arg_buffer));

        // field: sensitivity, type: Float64
        double sensitivity = GMExtWire.readF64(__arg_buffer);

        // field: cooldown, type: Float64
        double cooldown = GMExtWire.readF64(__arg_buffer);

        // field: callback, type: Function
        GMFunction callback = GMExtWire.readGMFunction(__arg_buffer, __dispatch_queue);

        int __result = sensors_gesture_start(gesture, sensitivity, cooldown, callback);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_gesture_stop(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: gesture, type: enum SensorsGesture
        SensorsGesture gesture = SensorsGesture.from(GMExtWire.readI32(__arg_buffer));

        int __result = sensors_gesture_stop(gesture);
        return (double)__result;
    }

    public double __EXT_NATIVE__sensors_gesture_is_available(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: gesture, type: enum SensorsGesture
        SensorsGesture gesture = SensorsGesture.from(GMExtWire.readI32(__arg_buffer));

        boolean __result = sensors_gesture_is_available(gesture);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__sensors_gesture_is_running(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: gesture, type: enum SensorsGesture
        SensorsGesture gesture = SensorsGesture.from(GMExtWire.readI32(__arg_buffer));

        boolean __result = sensors_gesture_is_running(gesture);
        return __result ? 1.0 : 0.0;
    }

    public double __EXT_NATIVE__sensors_gesture_recenter()
    {
        sensors_gesture_recenter();
        return 0;
    }

    public double __EXT_NATIVE__sensors_gesture_touch()
    {
        sensors_gesture_touch();
        return 0;
    }

    public double __EXT_NATIVE__sensors_gesture_simulate(double on)
    {
        sensors_gesture_simulate(on != 0);
        return 0;
    }

    public double __EXT_NATIVE__sensors_gesture_feed(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        GMExtWire.order(__arg_buffer);

        // field: gesture, type: enum SensorsGesture
        SensorsGesture gesture = SensorsGesture.from(GMExtWire.readI32(__arg_buffer));

        // field: time, type: Float64
        double time = GMExtWire.readF64(__arg_buffer);

        // field: x, type: Float64
        double x = GMExtWire.readF64(__arg_buffer);

        // field: y, type: Float64
        double y = GMExtWire.readF64(__arg_buffer);

        // field: z, type: Float64
        double z = GMExtWire.readF64(__arg_buffer);

        int __result = sensors_gesture_feed(gesture, time, x, y, z);
        return (double)__result;
    }

}