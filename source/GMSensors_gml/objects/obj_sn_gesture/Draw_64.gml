var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(SN_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (sn_header(titles[gesture])) { room_goto(rm_sn_menu); exit; }

draw_set_colour(SN_COL_DIM);
draw_text_ext(20, 68, hints[gesture], -1, _gw - 40);
draw_set_colour(available || simulating ? SN_COL_OK : SN_COL_WARN);
draw_text_ext(20, 116, simulating ? "playing made-up samples..."
    : (state.error != "" ? state.error + "   (Try it plays made-up samples)" : "watching the sensor"), -1, _gw - 40);

// The picture
var _cx = _gw / 2, _cy = 150 + (_gh - 150 - 250) / 2, _r = clamp((_gh - 420) / 2, 60, 150), _g = state.glow;
switch (gesture)
{
    case SensorsGesture.BackTap:
        draw_set_colour(merge_colour(SN_COL_PANEL, SN_COL_ACCENT, _g * 0.4));
        draw_roundrect_ext(_cx - _r * 0.55, _cy - _r, _cx + _r * 0.55, _cy + _r, 24, 24, false);
        if (_g > 0) { draw_set_alpha(_g); draw_set_colour(SN_COL_ACCENT); draw_circle(_cx, _cy, _r * (1.6 - _g), true); draw_set_alpha(1); }
        var _n = is_undefined(state.last) ? 0 : state.last.count;
        for (var _i = 0; _i < 3; _i++)
        {
            draw_set_colour(_i < _n ? SN_COL_ACCENT : SN_COL_BTN);
            draw_circle(_cx + (_i - 1) * _r * 0.32, _cy, _r * 0.1, false);
        }
        break;
    case SensorsGesture.Wave:
        draw_set_colour(SN_COL_PANEL);
        draw_roundrect_ext(_cx - _r * 0.55, _cy - _r * 0.6, _cx + _r * 0.55, _cy + _r, 24, 24, false);
        draw_set_colour(merge_colour(SN_COL_BTN, SN_COL_ACCENT, _g));
        var _hx = _cx + (0.5 - _g) * _r * 2.4;
        draw_roundrect_ext(_hx - _r * 0.3, _cy - _r, _hx + _r * 0.3, _cy - _r * 0.65, 20, 20, false);
        break;
    case SensorsGesture.Cover:
        draw_set_colour(state.active ? SN_COL_BTN : SN_COL_WARN);
        draw_circle(_cx, _cy, _r * 0.5, false);
        if (!state.active)
            for (var _a = 0; _a < 360; _a += 45)
                draw_line_width(_cx + lengthdir_x(_r * 0.65, _a), _cy + lengthdir_y(_r * 0.65, _a),
                                _cx + lengthdir_x(_r * 0.9, _a), _cy + lengthdir_y(_r * 0.9, _a), 6);
        break;
    case SensorsGesture.Tilt:
        var _d = (state.active && !is_undefined(state.last)) ? state.last.direction : SensorsDirection.None;
        var _turn = _d == SensorsDirection.Left ? 15 : (_d == SensorsDirection.Right ? -15 : 0);
        var _tall = _d == SensorsDirection.Away ? 0.5 : (_d == SensorsDirection.Toward ? 1.15 : 0.85);
        draw_set_colour(merge_colour(SN_COL_BTN, SN_COL_ACCENT, _d != SensorsDirection.None ? 0.7 : 0));
        var _ax = lengthdir_x(_r, _turn), _ay = lengthdir_y(_r, _turn);
        var _ux = lengthdir_x(_r * _tall, _turn + 90), _uy = lengthdir_y(_r * _tall, _turn + 90);
        draw_triangle(_cx - _ax, _cy - _ay, _cx + _ax, _cy + _ay, _cx - _ax + _ux, _cy - _ay + _uy, false);
        draw_triangle(_cx + _ax, _cy + _ay, _cx + _ax + _ux, _cy + _ay + _uy, _cx - _ax + _ux, _cy - _ay + _uy, false);
        draw_line_width(_cx - _ax * 1.15, _cy - _ay * 1.15 + 6, _cx + _ax * 1.15, _cy + _ay * 1.15 + 6, 12);
        break;
}

// What happened
draw_set_colour(SN_COL_TEXT);
draw_text(20, 166, "Events: " + string(state.total));
for (var _l = 0; _l < array_length(state.log); _l++)
{
    draw_set_colour(_l == 0 ? SN_COL_ACCENT : SN_COL_DIM);
    draw_text(20, 192 + _l * 22, state.log[_l]);
}

// Controls
var _y = _gh - 220, _w = min(220, (_gw - 80) / 3);
draw_set_colour(SN_COL_DIM);
draw_text(20, _y - 26, "Sensitivity");
var _names = ["low", "usual", "high"], _values = [0.15, 0.5, 0.9];
for (var _s = 0; _s < 3; _s++)
{
    if (sn_button(20 + _s * (_w + 20), _y, _w, 48, _names[_s], sensitivity == _values[_s], !simulating))
    {
        sensitivity = _values[_s];
        begin_watching();
    }
}
_y += 64;
if (sn_button(20, _y, _w, 48, "Try it", simulating, !simulating))
{
    sensors_gesture_simulate(true);
    simulating = true;
    begin_watching();
    series = make_series();
    series_at = 0;
    series_clock = 0;
}
if (gesture == SensorsGesture.Tilt && sn_button(40 + _w, _y, _w, 48, "Level is here", false, !simulating)) sensors_gesture_recenter();
if (gesture == SensorsGesture.BackTap && sn_button(40 + _w, _y, _w, 48, is_undefined(recording) ? "Record 10 s" : "recording...",
                                                   !is_undefined(recording), is_undefined(recording) && available))
{
    recording = { until: current_time + 10000, rows: [] };
    sensors_start(SensorType.Accelerometer, SensorsRate.Fastest, method(recording, function(_r)
    {
        if (_r.error == SensorsError.Ok) array_push(rows, string_format(_r.timestamp, 1, 4) + "," + string_format(_r.x, 1, 3) + "," + string_format(_r.y, 1, 3) + "," + string_format(_r.z, 1, 3));
    }));
}
if (gesture != SensorsGesture.Wave && gesture != SensorsGesture.Cover && sensors_get_permission(SensorType.Accelerometer) == SensorsPermission.NotDetermined)
{
    if (sn_button(60 + _w * 2, _y, _w, 48, "Ask permission"))
        sensors_request_permission(SensorType.Accelerometer, method(self, function(_p) { if (_p.granted) begin_watching(); }));
}
sn_footer();
