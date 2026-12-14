/// Tilt ball: reads the latest gravity vector every step (no callback), so the ball rolls the way the device tilts.
/// Gravity is the accelerometer without the shakes; the accelerometer stands in where there is no gravity sensor.
source = sensors_is_available(SensorType.Gravity) ? SensorType.Gravity : SensorType.Accelerometer;
result = sensors_start(source, SensorsRate.Game, undefined) ?? SensorsError.NotAvailable;
if (result != SensorsError.Ok) global.sn_message = sn_type_name(source) + ": " + sn_error_name(result) + " " + (sensors_last_error() ?? "");
bx = 0; by = 0; vx = 0; vy = 0;
placed = false;
trail = [];
// No sensor (desktop): drag the ball with the mouse instead
dragging = false;
