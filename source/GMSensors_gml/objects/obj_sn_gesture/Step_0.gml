state.glow = max(0, state.glow - delta_time / 600000);

if (!is_undefined(series))
{
    series_clock += delta_time / 1000000;
    var _p = series.samples;
    while (series_at < array_length(_p) && _p[series_at] - 100 <= series_clock)
    {
        sensors_gesture_feed(gesture, _p[series_at], _p[series_at + 1], _p[series_at + 2], _p[series_at + 3]);
        series_at += 4;
    }
    if (series_at >= array_length(_p))
    {
        // the events of the last samples arrive next frame: a moment before going back to the real sensor
        if (series_clock > _p[array_length(_p) - 4] - 100 + 0.2)
        {
            series = undefined;
            simulating = false;
            sensors_gesture_simulate(false);
            begin_watching();
        }
    }
}

if (!is_undefined(recording) && current_time > recording.until)
{
    sensors_stop(SensorType.Accelerometer);
    var _f = file_text_open_write("gmsensors_knocks.csv");
    if (_f >= 0)
    {
        file_text_write_string(_f, "time,x,y,z"); file_text_writeln(_f);
        for (var _i = 0; _i < array_length(recording.rows); _i++)
        {
            file_text_write_string(_f, recording.rows[_i]); file_text_writeln(_f);
            show_debug_message("GMSN: KNOCK " + recording.rows[_i]);
        }
        file_text_close(_f);
    }
    global.sn_message = "saved " + string(array_length(recording.rows)) + " samples to gmsensors_knocks.csv";
    recording = undefined;
}
