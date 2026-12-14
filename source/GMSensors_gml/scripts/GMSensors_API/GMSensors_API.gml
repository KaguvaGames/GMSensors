// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum SensorType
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
}

enum SensorsError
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
}

enum SensorsPermission
{
    Granted = 0,
    Denied = 1,
    NotDetermined = 2,
    Restricted = 3,
    Unavailable = 4
}

enum SensorsAccuracy
{
    Unknown = -1,
    Unreliable = 0,
    Low = 1,
    Medium = 2,
    High = 3
}

enum SensorsAxes
{
    Device = 0,
    Screen = 1
}

enum SensorsAxis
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
}

enum SensorsRate
{
    Fastest = 0,
    Normal = 5,
    UI = 16,
    Game = 50,
    High = 100
}

enum SensorsGesture
{
    BackTap = 0,
    Wave = 1,
    Cover = 2,
    Tilt = 3
}

enum SensorsDirection
{
    None = 0,
    Left = 1,
    Right = 2,
    Away = 3,
    Toward = 4
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.SensorsReading}
 */
function SensorsReading() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1847307148;

    self.type = undefined;
    self.error = undefined;
    self.x = undefined;
    self.y = undefined;
    self.z = undefined;
    self.w = undefined;
    self.azimuth = undefined;
    self.pitch = undefined;
    self.roll = undefined;
    self.accuracy = undefined;
    self.timestamp = undefined;
    self.count = undefined;

}

/**
 * @returns {Struct.SensorsInfo}
 */
function SensorsInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 4167499332;

    self.type = undefined;
    self.available = undefined;
    self.name = undefined;
    self.vendor = undefined;
    self.source = undefined;
    self.max_range = undefined;
    self.resolution = undefined;
    self.max_rate = undefined;
    self.power = undefined;
    self.permission = undefined;

}

/**
 * @returns {Struct.SensorsPermissionResult}
 */
function SensorsPermissionResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2657138870;

    self.type = undefined;
    self.granted = undefined;
    self.status = undefined;
    self.error = undefined;
    self.message = undefined;

}

/**
 * @returns {Struct.SensorsGestureEvent}
 */
function SensorsGestureEvent() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3587012065;

    self.gesture = undefined;
    self.error = undefined;
    self.active = undefined;
    self.count = undefined;
    self.direction = undefined;
    self.value = undefined;
    self.timestamp = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __SensorsReading_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.SensorsReading} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __SensorsReading_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: enum SensorType

        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: error, type: enum SensorsError

        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: x, type: Float64
        if (!is_numeric(self.x)) show_error($"{_where} :: self.x expected number", true);
        buffer_write(_buffer, buffer_f64, self.x);

        // field: y, type: Float64
        if (!is_numeric(self.y)) show_error($"{_where} :: self.y expected number", true);
        buffer_write(_buffer, buffer_f64, self.y);

        // field: z, type: Float64
        if (!is_numeric(self.z)) show_error($"{_where} :: self.z expected number", true);
        buffer_write(_buffer, buffer_f64, self.z);

        // field: w, type: Float64
        if (!is_numeric(self.w)) show_error($"{_where} :: self.w expected number", true);
        buffer_write(_buffer, buffer_f64, self.w);

        // field: azimuth, type: Float64
        if (!is_numeric(self.azimuth)) show_error($"{_where} :: self.azimuth expected number", true);
        buffer_write(_buffer, buffer_f64, self.azimuth);

        // field: pitch, type: Float64
        if (!is_numeric(self.pitch)) show_error($"{_where} :: self.pitch expected number", true);
        buffer_write(_buffer, buffer_f64, self.pitch);

        // field: roll, type: Float64
        if (!is_numeric(self.roll)) show_error($"{_where} :: self.roll expected number", true);
        buffer_write(_buffer, buffer_f64, self.roll);

        // field: accuracy, type: enum SensorsAccuracy

        if (!is_numeric(self.accuracy)) show_error($"{_where} :: self.accuracy expected number", true);
        buffer_write(_buffer, buffer_s32, self.accuracy);

        // field: timestamp, type: Float64
        if (!is_numeric(self.timestamp)) show_error($"{_where} :: self.timestamp expected number", true);
        buffer_write(_buffer, buffer_f64, self.timestamp);

        // field: count, type: Float64
        if (!is_numeric(self.count)) show_error($"{_where} :: self.count expected number", true);
        buffer_write(_buffer, buffer_f64, self.count);

    }
}

/**
 * @func __SensorsReading_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.SensorsReading}
 * @ignore
 */
function __SensorsReading_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new SensorsReading();
    with (_inst)
    {
        // field: type, type: enum SensorType
        self.type = buffer_read(_buffer, buffer_s32);

        // field: error, type: enum SensorsError
        self.error = buffer_read(_buffer, buffer_s32);

        // field: x, type: Float64
        self.x = buffer_read(_buffer, buffer_f64);

        // field: y, type: Float64
        self.y = buffer_read(_buffer, buffer_f64);

        // field: z, type: Float64
        self.z = buffer_read(_buffer, buffer_f64);

        // field: w, type: Float64
        self.w = buffer_read(_buffer, buffer_f64);

        // field: azimuth, type: Float64
        self.azimuth = buffer_read(_buffer, buffer_f64);

        // field: pitch, type: Float64
        self.pitch = buffer_read(_buffer, buffer_f64);

        // field: roll, type: Float64
        self.roll = buffer_read(_buffer, buffer_f64);

        // field: accuracy, type: enum SensorsAccuracy
        self.accuracy = buffer_read(_buffer, buffer_s32);

        // field: timestamp, type: Float64
        self.timestamp = buffer_read(_buffer, buffer_f64);

        // field: count, type: Float64
        self.count = buffer_read(_buffer, buffer_f64);

    }

    return _inst;
}

/**
 * @func __SensorsInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.SensorsInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __SensorsInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: enum SensorType

        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: available, type: Bool
        if (!is_bool(self.available)) show_error($"{_where} :: self.available expected bool", true);
        buffer_write(_buffer, buffer_bool, self.available);

        // field: name, type: String
        if (!is_string(self.name)) show_error($"{_where} :: self.name expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.name));
        buffer_write(_buffer, buffer_string, self.name);

        // field: vendor, type: String
        if (!is_string(self.vendor)) show_error($"{_where} :: self.vendor expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.vendor));
        buffer_write(_buffer, buffer_string, self.vendor);

        // field: source, type: String
        if (!is_string(self.source)) show_error($"{_where} :: self.source expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.source));
        buffer_write(_buffer, buffer_string, self.source);

        // field: max_range, type: Float64
        if (!is_numeric(self.max_range)) show_error($"{_where} :: self.max_range expected number", true);
        buffer_write(_buffer, buffer_f64, self.max_range);

        // field: resolution, type: Float64
        if (!is_numeric(self.resolution)) show_error($"{_where} :: self.resolution expected number", true);
        buffer_write(_buffer, buffer_f64, self.resolution);

        // field: max_rate, type: Float64
        if (!is_numeric(self.max_rate)) show_error($"{_where} :: self.max_rate expected number", true);
        buffer_write(_buffer, buffer_f64, self.max_rate);

        // field: power, type: Float64
        if (!is_numeric(self.power)) show_error($"{_where} :: self.power expected number", true);
        buffer_write(_buffer, buffer_f64, self.power);

        // field: permission, type: enum SensorsPermission

        if (!is_numeric(self.permission)) show_error($"{_where} :: self.permission expected number", true);
        buffer_write(_buffer, buffer_s32, self.permission);

    }
}

/**
 * @func __SensorsInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.SensorsInfo}
 * @ignore
 */
function __SensorsInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new SensorsInfo();
    with (_inst)
    {
        // field: type, type: enum SensorType
        self.type = buffer_read(_buffer, buffer_s32);

        // field: available, type: Bool
        self.available = bool(buffer_read(_buffer, buffer_bool));

        // field: name, type: String
        buffer_read(_buffer, buffer_u32);
        self.name = buffer_read(_buffer, buffer_string);

        // field: vendor, type: String
        buffer_read(_buffer, buffer_u32);
        self.vendor = buffer_read(_buffer, buffer_string);

        // field: source, type: String
        buffer_read(_buffer, buffer_u32);
        self.source = buffer_read(_buffer, buffer_string);

        // field: max_range, type: Float64
        self.max_range = buffer_read(_buffer, buffer_f64);

        // field: resolution, type: Float64
        self.resolution = buffer_read(_buffer, buffer_f64);

        // field: max_rate, type: Float64
        self.max_rate = buffer_read(_buffer, buffer_f64);

        // field: power, type: Float64
        self.power = buffer_read(_buffer, buffer_f64);

        // field: permission, type: enum SensorsPermission
        self.permission = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __SensorsPermissionResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.SensorsPermissionResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __SensorsPermissionResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: enum SensorType

        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: granted, type: Bool
        if (!is_bool(self.granted)) show_error($"{_where} :: self.granted expected bool", true);
        buffer_write(_buffer, buffer_bool, self.granted);

        // field: status, type: enum SensorsPermission

        if (!is_numeric(self.status)) show_error($"{_where} :: self.status expected number", true);
        buffer_write(_buffer, buffer_s32, self.status);

        // field: error, type: enum SensorsError

        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

    }
}

/**
 * @func __SensorsPermissionResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.SensorsPermissionResult}
 * @ignore
 */
function __SensorsPermissionResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new SensorsPermissionResult();
    with (_inst)
    {
        // field: type, type: enum SensorType
        self.type = buffer_read(_buffer, buffer_s32);

        // field: granted, type: Bool
        self.granted = bool(buffer_read(_buffer, buffer_bool));

        // field: status, type: enum SensorsPermission
        self.status = buffer_read(_buffer, buffer_s32);

        // field: error, type: enum SensorsError
        self.error = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

    }

    return _inst;
}

/**
 * @func __SensorsGestureEvent_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.SensorsGestureEvent} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __SensorsGestureEvent_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: gesture, type: enum SensorsGesture

        if (!is_numeric(self.gesture)) show_error($"{_where} :: self.gesture expected number", true);
        buffer_write(_buffer, buffer_s32, self.gesture);

        // field: error, type: enum SensorsError

        if (!is_numeric(self.error)) show_error($"{_where} :: self.error expected number", true);
        buffer_write(_buffer, buffer_s32, self.error);

        // field: active, type: Bool
        if (!is_bool(self.active)) show_error($"{_where} :: self.active expected bool", true);
        buffer_write(_buffer, buffer_bool, self.active);

        // field: count, type: Int32
        if (!is_numeric(self.count)) show_error($"{_where} :: self.count expected number", true);
        buffer_write(_buffer, buffer_s32, self.count);

        // field: direction, type: enum SensorsDirection

        if (!is_numeric(self.direction)) show_error($"{_where} :: self.direction expected number", true);
        buffer_write(_buffer, buffer_s32, self.direction);

        // field: value, type: Float64
        if (!is_numeric(self.value)) show_error($"{_where} :: self.value expected number", true);
        buffer_write(_buffer, buffer_f64, self.value);

        // field: timestamp, type: Float64
        if (!is_numeric(self.timestamp)) show_error($"{_where} :: self.timestamp expected number", true);
        buffer_write(_buffer, buffer_f64, self.timestamp);

    }
}

/**
 * @func __SensorsGestureEvent_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.SensorsGestureEvent}
 * @ignore
 */
function __SensorsGestureEvent_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new SensorsGestureEvent();
    with (_inst)
    {
        // field: gesture, type: enum SensorsGesture
        self.gesture = buffer_read(_buffer, buffer_s32);

        // field: error, type: enum SensorsError
        self.error = buffer_read(_buffer, buffer_s32);

        // field: active, type: Bool
        self.active = bool(buffer_read(_buffer, buffer_bool));

        // field: count, type: Int32
        self.count = buffer_read(_buffer, buffer_s32);

        // field: direction, type: enum SensorsDirection
        self.direction = buffer_read(_buffer, buffer_s32);

        // field: value, type: Float64
        self.value = buffer_read(_buffer, buffer_f64);

        // field: timestamp, type: Float64
        self.timestamp = buffer_read(_buffer, buffer_f64);

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function sensors_get_version (no wrapper is required)


// Skipping function sensors_last_error (no wrapper is required)


// Skipping function sensors_shutdown (no wrapper is required)


/**
 * @param {Enum.SensorType} _type
 * @returns {Bool}
 */
function sensors_is_available(_type)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    var __return_value__ = __sensors_is_available(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return bool(__return_value__);
}

/**
 * @param {Enum.SensorType} _type
 * @returns {Struct.SensorsInfo}
 */
function sensors_get_info(_type)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __sensors_get_info(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __SensorsInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

/**
 * @param {Enum.SensorType} _type
 * @returns {Real}
 */
function sensors_get_permission(_type)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    var __return_value__ = __sensors_get_permission(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Enum.SensorType} _type
 * @param {Function} _callback
 * @returns {Real}
 */
function sensors_request_permission(_type, _callback)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMSensors_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __sensors_request_permission(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Enum.SensorType} _type
 * @param {Real} _rate_hz
 * @param {Function} _callback
 * @returns {Real}
 */
function sensors_start(_type, _rate_hz, _callback)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMSensors_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    // param: _rate_hz, type: Float64
    if (!is_numeric(_rate_hz)) show_error($"{_GMFUNCTION_} :: _rate_hz expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _rate_hz);

    // param: _callback, type: optional<Function>
    if (is_undefined(_callback))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
        var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
        buffer_write(__args_buffer__, buffer_u64, _callback_handle);
    }

    var __return_value__ = __sensors_start(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Enum.SensorType} _type
 * @returns {Real}
 */
function sensors_stop(_type)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    var __return_value__ = __sensors_stop(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function sensors_stop_all (no wrapper is required)


/**
 * @param {Enum.SensorType} _type
 * @returns {Bool}
 */
function sensors_is_running(_type)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    var __return_value__ = __sensors_is_running(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return bool(__return_value__);
}

/**
 * @param {Enum.SensorType} _type
 * @returns {Real}
 */
function sensors_get_rate(_type)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    var __return_value__ = __sensors_get_rate(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Enum.SensorType} _type
 * @returns {Struct.SensorsReading}
 */
function sensors_get(_type)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __sensors_get(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __SensorsReading_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

/**
 * @param {Enum.SensorType} _type
 * @param {Enum.SensorsAxis} _axis
 * @returns {Real}
 */
function sensors_get_value(_type, _axis)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _type, type: enum SensorType

    if (!is_numeric(_type)) show_error($"{_GMFUNCTION_} :: _type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _type);

    // param: _axis, type: enum SensorsAxis

    if (!is_numeric(_axis)) show_error($"{_GMFUNCTION_} :: _axis expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _axis);

    var __return_value__ = __sensors_get_value(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Enum.SensorsAxes} _axes
 */
function sensors_set_axes(_axes)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _axes, type: enum SensorsAxes

    if (!is_numeric(_axes)) show_error($"{_GMFUNCTION_} :: _axes expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _axes);

    var __return_value__ = __sensors_set_axes(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function sensors_get_axes (no wrapper is required)


// Skipping function sensors_set_screen_rotation (no wrapper is required)


// Skipping function sensors_get_screen_rotation (no wrapper is required)


/**
 * @param {Enum.SensorsGesture} _gesture
 * @param {Real} _sensitivity
 * @param {Real} _cooldown
 * @param {Function} _callback
 * @returns {Real}
 */
function sensors_gesture_start(_gesture, _sensitivity, _cooldown, _callback)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMSensors_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _gesture, type: enum SensorsGesture

    if (!is_numeric(_gesture)) show_error($"{_GMFUNCTION_} :: _gesture expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _gesture);

    // param: _sensitivity, type: Float64
    if (!is_numeric(_sensitivity)) show_error($"{_GMFUNCTION_} :: _sensitivity expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _sensitivity);

    // param: _cooldown, type: Float64
    if (!is_numeric(_cooldown)) show_error($"{_GMFUNCTION_} :: _cooldown expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _cooldown);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __sensors_gesture_start(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Enum.SensorsGesture} _gesture
 * @returns {Real}
 */
function sensors_gesture_stop(_gesture)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _gesture, type: enum SensorsGesture

    if (!is_numeric(_gesture)) show_error($"{_GMFUNCTION_} :: _gesture expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _gesture);

    var __return_value__ = __sensors_gesture_stop(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Enum.SensorsGesture} _gesture
 * @returns {Bool}
 */
function sensors_gesture_is_available(_gesture)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _gesture, type: enum SensorsGesture

    if (!is_numeric(_gesture)) show_error($"{_GMFUNCTION_} :: _gesture expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _gesture);

    var __return_value__ = __sensors_gesture_is_available(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return bool(__return_value__);
}

/**
 * @param {Enum.SensorsGesture} _gesture
 * @returns {Bool}
 */
function sensors_gesture_is_running(_gesture)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _gesture, type: enum SensorsGesture

    if (!is_numeric(_gesture)) show_error($"{_GMFUNCTION_} :: _gesture expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _gesture);

    var __return_value__ = __sensors_gesture_is_running(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return bool(__return_value__);
}

// Skipping function sensors_gesture_recenter (no wrapper is required)


// Skipping function sensors_gesture_touch (no wrapper is required)


// Skipping function sensors_gesture_simulate (no wrapper is required)


/**
 * @param {Enum.SensorsGesture} _gesture
 * @param {Real} _time
 * @param {Real} _x
 * @param {Real} _y
 * @param {Real} _z
 * @returns {Real}
 */
function sensors_gesture_feed(_gesture, _time, _x, _y, _z)
{
    var __available__ = __GMSensors_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _gesture, type: enum SensorsGesture

    if (!is_numeric(_gesture)) show_error($"{_GMFUNCTION_} :: _gesture expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _gesture);

    // param: _time, type: Float64
    if (!is_numeric(_time)) show_error($"{_GMFUNCTION_} :: _time expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _time);

    // param: _x, type: Float64
    if (!is_numeric(_x)) show_error($"{_GMFUNCTION_} :: _x expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _x);

    // param: _y, type: Float64
    if (!is_numeric(_y)) show_error($"{_GMFUNCTION_} :: _y expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _y);

    // param: _z, type: Float64
    if (!is_numeric(_z)) show_error($"{_GMFUNCTION_} :: _z expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _z);

    var __return_value__ = __sensors_gesture_feed(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/// @ignore
function __GMSensors_get_decoders()
{
    static __decoders__ = [
        __SensorsReading_decode,
        __SensorsInfo_decode,
        __SensorsPermissionResult_decode,
        __SensorsGestureEvent_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMSensors_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMSensors_invocation_handler, __GMSensors_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMSensors_is_available()
{
    static __available__ = extension_exists("GMSensors");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export SensorType, SensorsError, SensorsPermission, SensorsAccuracy, SensorsAxes, SensorsAxis, SensorsRate, SensorsGesture, SensorsDirection, SensorsReading, SensorsInfo, SensorsPermissionResult, SensorsGestureEvent, sensors_is_available, sensors_get_info, sensors_get_permission, sensors_request_permission, sensors_start, sensors_stop, sensors_is_running, sensors_get_rate, sensors_get, sensors_get_value, sensors_set_axes, sensors_gesture_start, sensors_gesture_stop, sensors_gesture_is_available, sensors_gesture_is_running, sensors_gesture_feed
