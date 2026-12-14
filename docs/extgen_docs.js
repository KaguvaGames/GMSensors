/**
 * @function_partial sensors_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial sensors_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial sensors_shutdown
 * @function_end
 */

/**
 * @function_partial sensors_is_available
 * @param {Enum.SensorType} type
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial sensors_get_info
 * @param {Enum.SensorType} type
 * @returns {Struct.SensorsInfo}
 * @function_end
 */

/**
 * @function_partial sensors_get_permission
 * @param {Enum.SensorType} type
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_request_permission
 * @param {Enum.SensorType} type
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_start
 * @param {Enum.SensorType} type
 * @param {Real} rate_hz
 * @param {Function} [callback]
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_stop
 * @param {Enum.SensorType} type
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_stop_all
 * @function_end
 */

/**
 * @function_partial sensors_is_running
 * @param {Enum.SensorType} type
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial sensors_get_rate
 * @param {Enum.SensorType} type
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_get
 * @param {Enum.SensorType} type
 * @returns {Struct.SensorsReading}
 * @function_end
 */

/**
 * @function_partial sensors_get_value
 * @param {Enum.SensorType} type
 * @param {Enum.SensorsAxis} axis
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_set_axes
 * @param {Enum.SensorsAxes} axes
 * @function_end
 */

/**
 * @function_partial sensors_get_axes
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_set_screen_rotation
 * @param {Real} degrees
 * @function_end
 */

/**
 * @function_partial sensors_get_screen_rotation
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_gesture_start
 * @param {Enum.SensorsGesture} gesture
 * @param {Real} sensitivity
 * @param {Real} cooldown
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_gesture_stop
 * @param {Enum.SensorsGesture} gesture
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial sensors_gesture_is_available
 * @param {Enum.SensorsGesture} gesture
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial sensors_gesture_is_running
 * @param {Enum.SensorsGesture} gesture
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial sensors_gesture_recenter
 * @function_end
 */

/**
 * @function_partial sensors_gesture_touch
 * @function_end
 */

/**
 * @function_partial sensors_gesture_simulate
 * @param {Bool} on
 * @function_end
 */

/**
 * @function_partial sensors_gesture_feed
 * @param {Enum.SensorsGesture} gesture
 * @param {Real} time
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @returns {Real}
 * @function_end
 */

/**
 * @struct_partial SensorsReading
 * @member {Enum.SensorType} type
 * @member {Enum.SensorsError} error
 * @member {Real} x
 * @member {Real} y
 * @member {Real} z
 * @member {Real} w
 * @member {Real} azimuth
 * @member {Real} pitch
 * @member {Real} roll
 * @member {Enum.SensorsAccuracy} accuracy
 * @member {Real} timestamp
 * @member {Real} count
 * @struct_end
 */

/**
 * @struct_partial SensorsInfo
 * @member {Enum.SensorType} type
 * @member {Bool} available
 * @member {String} name
 * @member {String} vendor
 * @member {String} source
 * @member {Real} max_range
 * @member {Real} resolution
 * @member {Real} max_rate
 * @member {Real} power
 * @member {Enum.SensorsPermission} permission
 * @struct_end
 */

/**
 * @struct_partial SensorsPermissionResult
 * @member {Enum.SensorType} type
 * @member {Bool} granted
 * @member {Enum.SensorsPermission} status
 * @member {Enum.SensorsError} error
 * @member {String} message
 * @struct_end
 */

/**
 * @struct_partial SensorsGestureEvent
 * @member {Enum.SensorsGesture} gesture
 * @member {Enum.SensorsError} error
 * @member {Bool} active
 * @member {Real} count
 * @member {Enum.SensorsDirection} direction
 * @member {Real} value
 * @member {Real} timestamp
 * @struct_end
 */

/**
 * @enum_partial SensorType
 * @member Accelerometer
 * @member Gyroscope
 * @member Magnetometer
 * @member Gravity
 * @member LinearAcceleration
 * @member Attitude
 * @member Pressure
 * @member Proximity
 * @member Light
 * @member StepCounter
 * @member StepDetector
 * @enum_end
 */

/**
 * @enum_partial SensorsError
 * @member Ok
 * @member NotAvailable
 * @member InvalidArgument
 * @member PermissionDenied
 * @member PermissionNeeded
 * @member NotRunning
 * @member Busy
 * @member Failed
 * @member NoActivity
 * @enum_end
 */

/**
 * @enum_partial SensorsPermission
 * @member Granted
 * @member Denied
 * @member NotDetermined
 * @member Restricted
 * @member Unavailable
 * @enum_end
 */

/**
 * @enum_partial SensorsAccuracy
 * @member Unknown
 * @member Unreliable
 * @member Low
 * @member Medium
 * @member High
 * @enum_end
 */

/**
 * @enum_partial SensorsAxes
 * @member Device
 * @member Screen
 * @enum_end
 */

/**
 * @enum_partial SensorsAxis
 * @member X
 * @member Y
 * @member Z
 * @member W
 * @member Azimuth
 * @member Pitch
 * @member Roll
 * @member Accuracy
 * @member Timestamp
 * @member Count
 * @enum_end
 */

/**
 * @enum_partial SensorsRate
 * @member Fastest
 * @member Normal
 * @member UI
 * @member Game
 * @member High
 * @enum_end
 */

/**
 * @enum_partial SensorsGesture
 * @member BackTap
 * @member Wave
 * @member Cover
 * @member Tilt
 * @enum_end
 */

/**
 * @enum_partial SensorsDirection
 * @member None
 * @member Left
 * @member Right
 * @member Away
 * @member Toward
 * @enum_end
 */

