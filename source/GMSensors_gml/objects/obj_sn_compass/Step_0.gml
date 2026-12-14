if (mode == "magnetometer")
{
    // device lying flat, screen up: the field's horizontal part points to magnetic north
    var _mx = sensors_get_value(SensorType.Magnetometer, SensorsAxis.X);
    var _my = sensors_get_value(SensorType.Magnetometer, SensorsAxis.Y);
    if (_mx != 0 || _my != 0) att.heading = (radtodeg(arctan2(-_mx, _my)) + 360) mod 360;
    att.accuracy = sensors_get_value(SensorType.Magnetometer, SensorsAxis.Accuracy);
}
// smooth the needle along the shortest way round, the same at any frame rate
shown += angle_difference(att.heading, shown) * min(1, 12 * delta_time / 1000000);
shown = (shown + 360) mod 360;
