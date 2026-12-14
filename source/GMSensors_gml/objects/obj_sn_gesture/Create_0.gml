/// One page per gesture: the room says which. Where the sensor is missing, "Try it" plays made-up samples instead.
gesture = SensorsGesture.BackTap;
if (room == rm_sn_wave) gesture = SensorsGesture.Wave;
if (room == rm_sn_cover) gesture = SensorsGesture.Cover;
if (room == rm_sn_lean) gesture = SensorsGesture.Tilt;
titles = ["Back tap", "Wave", "Cover the light", "Tilt events"];
hints = ["Knock on the back of the phone: one, two or three times",
         "Pass a hand over the top of the phone, without touching it",
         "Cover the light sensor (at the top of the phone, or beside a laptop's camera), then let go",
         "Lean the phone or laptop to a side, away or towards you"];
sensitivity = 0.5;
available = sensors_gesture_is_available(gesture) ?? false;
simulating = false;

// What the callback tells the page. Bound to a struct: an event can still arrive after the page is gone
state = { total: 0, last: undefined, glow: 0, active: false, log: [], error: "" };
on_event = method(state, function(_e)
{
    if (_e.error != SensorsError.Ok) { error = sn_error_name(_e.error) + ": " + (sensors_last_error() ?? ""); return; }
    last = _e;
    active = _e.active;
    glow = 1;
    if (_e.active) total++;
    array_insert(log, 0, sn_gesture_text(_e));
    show_debug_message("GMSN: GESTURE " + string(_e.gesture) + " " + sn_gesture_text(_e));
    if (array_length(log) > 8) array_pop(log);
});
begin_watching = function()
{
    state.error = "";
    state.active = false;
    sensors_gesture_start(gesture, sensitivity, -1, on_event);
};

// "Try it": one series, played in real time
series = undefined;
series_at = 0;
series_clock = 0;
make_series = function()
{
    var _s = sn_series_new("demo", gesture, sensitivity, -1, []);
    switch (gesture)
    {
        case SensorsGesture.BackTap: return sn_hand(_s, 100, 2.5, [0.8, 16, 1, 1.05, 15, 0], 0, 0, 0, 0, 0);
        case SensorsGesture.Wave: return sn_changes(_s, [0, 0, 0.8, 1, 1.05, 0, 1.3, 0]);
        case SensorsGesture.Cover: return sn_changes(_s, [0, 300, 0.8, 4, 2.3, 290, 2.5, 290]);
    }
    return sn_lean(_s, 60, 60, [0, 0, 0, 0.7, 0, 0, 1.2, 30, 0, 1.8, 30, 0, 2.3, 0, 0, 3, 0, 0]);
};

// Back tap: ten seconds of raw accelerometer into a file, to tune the detector with real knocks
recording = undefined;
begin_watching();
