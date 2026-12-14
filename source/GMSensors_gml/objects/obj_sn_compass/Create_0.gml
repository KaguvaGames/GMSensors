/// Compass: the attitude sensor delivers every sample to a callback, which keeps the newest one. Where there is no
/// attitude sensor, a flat-device heading comes from the magnetometer.
/// The callback is bound to a struct, not to this instance: samples already queued can still arrive in the frame
/// after sensors_stop (when the room has changed and this instance is gone).
att = { heading: 0, pitch: 0, roll: 0, accuracy: SensorsAccuracy.Unknown, samples: 0 };
shown = 0;
mode = "none";
var _on_attitude = method(att, function(_r)
{
    if (_r.error != SensorsError.Ok)
    {
        global.sn_message = "Attitude stopped: " + sn_error_name(_r.error) + " " + (sensors_last_error() ?? "");
        return;
    }
    heading = _r.azimuth; pitch = _r.pitch; roll = _r.roll; accuracy = _r.accuracy; samples++;
});
if (sensors_is_available(SensorType.Attitude) ?? false)
{
    var _res = sensors_start(SensorType.Attitude, SensorsRate.Game, _on_attitude);
    if (_res == SensorsError.Ok) mode = "attitude";
    else global.sn_message = "Attitude: " + sn_error_name(_res) + " " + sensors_last_error();
}
if (mode == "none" && (sensors_is_available(SensorType.Magnetometer) ?? false))
{
    if (sensors_start(SensorType.Magnetometer, SensorsRate.Game, undefined) == SensorsError.Ok) mode = "magnetometer";
}
if (mode == "none") global.sn_message = "no attitude sensor or magnetometer here";
