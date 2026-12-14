var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(SN_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (sn_header("Live graphs")) { room_goto(rm_sn_menu); exit; }

// sensor tabs (two rows)
var _per = 6, _tw = (_gw - 40 - 8 * (_per - 1)) / _per;
for (var _t = 0; _t < SN_TYPE_COUNT; _t++)
{
    var _x = 20 + (_t mod _per) * (_tw + 8), _y = 66 + (_t div _per) * 44;
    var _av = sensors_is_available(_t) ?? false;
    if (sn_button(_x, _y, _tw, 38, sn_type_name(_t), _t == sel, true) && _t != sel) { sel = _t; start_selected(); }
    if (!_av) { draw_set_colour(SN_COL_BAD); draw_text(_x + 6, _y + 2, "x"); }
}
// rates
var _rates = [SensorsRate.Normal, SensorsRate.UI, SensorsRate.Game, SensorsRate.High, SensorsRate.Fastest];
var _rnames = ["5 Hz", "16 Hz", "50 Hz", "100 Hz", "fastest"];
for (var _i = 0; _i < 5; _i++)
{
    if (sn_button(20 + _i * 110, 160, 100, 36, _rnames[_i], rate == _rates[_i]) && rate != _rates[_i]) { rate = _rates[_i]; start_selected(); }
}

// the graph
var _gx = 20, _gy = 210, _gw2 = _gw - 40, _gh2 = _gh - _gy - 90;
draw_set_colour(SN_COL_PANEL);
draw_rectangle(_gx, _gy, _gx + _gw2, _gy + _gh2, false);
var _ch = sn_channels(sel);
var _n = graph.filled;
if (_n > 1)
{
    // scale to the largest value shown
    var _m = 0.001;
    for (var _k = 0; _k < _n * 4; _k++) if ((_k mod 4) < _ch) _m = max(_m, abs(graph.data[_k]));
    var _cols = [SN_COL_X, SN_COL_Y, SN_COL_Z, SN_COL_W];
    var _mid = _gy + _gh2 / 2, _sy = (_gh2 / 2 - 8) / _m, _sx = _gw2 / (SN_GRAPH_LEN - 1);
    draw_set_colour(SN_COL_DIM);
    draw_line(_gx, _mid, _gx + _gw2, _mid);
    for (var _c = 0; _c < _ch; _c++)
    {
        draw_set_colour(_cols[_c]);
        var _start = (graph.head - _n + SN_GRAPH_LEN) mod SN_GRAPH_LEN;
        var _px = 0, _py = 0;
        for (var _j = 0; _j < _n; _j++)
        {
            var _v = graph.data[((_start + _j) mod SN_GRAPH_LEN) * 4 + _c];
            var _qx = _gx + (SN_GRAPH_LEN - _n + _j) * _sx, _qy = _mid - _v * _sy;
            if (_j > 0) draw_line_width(_px, _py, _qx, _qy, 2);
            _px = _qx; _py = _qy;
        }
    }
    draw_set_colour(SN_COL_DIM);
    draw_text(_gx + 6, _gy + 4, "+" + string_format(_m, 1, 3) + " " + sn_units(sel));
    draw_text(_gx + 6, _gy + _gh2 - 24, "-" + string_format(_m, 1, 3));
}
else
{
    draw_set_colour(SN_COL_DIM);
    draw_text(_gx + 20, _gy + 20, result == SensorsError.Ok ? "waiting for samples (on-change sensors only send when the value changes)" : "not running: " + sn_error_name(result));
}

// values
var _r = graph.last;
draw_set_colour(SN_COL_TEXT);
if (!is_undefined(_r) && _r.error == SensorsError.Ok)
{
    var _names = ["x", "y", "z", "w"], _cols2 = [SN_COL_X, SN_COL_Y, SN_COL_Z, SN_COL_W];
    for (var _c2 = 0; _c2 < _ch; _c2++)
    {
        draw_set_colour(_cols2[_c2]);
        draw_text(20 + _c2 * 170, _gh - 80, _names[_c2] + " " + sn_num([_r.x, _r.y, _r.z, _r.w][_c2], 3));
    }
    draw_set_colour(SN_COL_DIM);
    var _extra = (sel == SensorType.Attitude) ? "azimuth " + sn_num(_r.azimuth, 1) + "  pitch " + sn_num(_r.pitch, 1) + "  roll " + sn_num(_r.roll, 1) + "   " : "";
    draw_text(20 + _ch * 170, _gh - 80, _extra + string(round(sensors_get_rate(sel))) + " Hz   " + string(graph.samples) + " samples   accuracy " + sn_accuracy_name(_r.accuracy));
}
sn_footer();
