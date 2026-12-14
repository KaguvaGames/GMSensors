sensors_gesture_simulate(false);
sensors_gesture_stop(gesture);
if (!is_undefined(recording)) sensors_stop(SensorType.Accelerometer);
