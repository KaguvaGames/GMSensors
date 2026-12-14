var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(SN_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
sn_header("GMSensors", false);

draw_set_colour(SN_COL_DIM);
draw_text(20, 66, (sensors_get_version() ?? "extension not loaded") + "   |   " + sn_platform()
    + "   |   screen rotation " + string(sensors_get_screen_rotation() ?? 0));

// Sensor table
var _y = 96, _row = min(38, (_gh - 96 - 232) / SN_TYPE_COUNT);
var _cName = 20, _cAv = 230, _cPerm = 330, _cSrc = 470, _cRange = 760;
draw_set_colour(SN_COL_DIM);
draw_text(_cName, _y, "Sensor"); draw_text(_cAv, _y, "Here"); draw_text(_cPerm, _y, "Permission");
draw_text(_cSrc, _y, "Source / hardware"); draw_text(_cRange, _y, "Range, max rate");
_y += 26;
for (var _t = 0; _t < SN_TYPE_COUNT; _t++)
{
    var _i = infos[_t];
    if (is_undefined(_i)) break;
    var _ry = _y + _t * _row;
    draw_set_colour(SN_COL_TEXT);
    draw_text(_cName, _ry, sn_type_name(_t));
    draw_set_colour(_i.available ? SN_COL_OK : SN_COL_BAD);
    draw_text(_cAv, _ry, _i.available ? "yes" : "no");
    draw_set_colour(_i.permission == SensorsPermission.Granted ? SN_COL_TEXT : SN_COL_WARN);
    draw_text(_cPerm, _ry, sn_permission_name(_i.permission));
    if (_i.permission == SensorsPermission.NotDetermined || _i.permission == SensorsPermission.Denied)
    {
        if (sn_button(_cPerm + 100, _ry - 4, 70, _row - 6, "Ask")) sn_ask_permission(_t);
    }
    draw_set_colour(SN_COL_DIM);
    var _src = _i.source + ((_i.name != "") ? ": " + _i.name : "");
    if (string_length(_src) > 34) _src = string_copy(_src, 1, 33) + "...";
    draw_text(_cSrc, _ry, _src);
    if (_i.available)
        draw_text(_cRange, _ry, (_i.max_range > 0 ? string_format(_i.max_range, 1, 1) + " " + sn_units(_t) : "-")
            + ", " + (_i.max_rate > 0 ? string(round(_i.max_rate)) + " Hz" : "on change"));
}

// Pages
var _by = _gh - 212, _bw = min(220, (_gw - 100) / 4);
if (sn_button(20, _by, _bw, 52, "Back tap")) room_goto(rm_sn_tap);
if (sn_button(40 + _bw, _by, _bw, 52, "Wave")) room_goto(rm_sn_wave);
if (sn_button(60 + _bw * 2, _by, _bw, 52, "Cover")) room_goto(rm_sn_cover);
if (sn_button(80 + _bw * 3, _by, _bw, 52, "Tilt events")) room_goto(rm_sn_lean);
_by += 62;
if (sn_button(20, _by, _bw, 60, "Tilt ball")) room_goto(rm_sn_tilt);
if (sn_button(40 + _bw, _by, _bw, 60, "Compass")) room_goto(rm_sn_compass);
if (sn_button(60 + _bw * 2, _by, _bw, 60, "Live graphs")) room_goto(rm_sn_graph);
if (sn_button(80 + _bw * 3, _by, _bw, 60, "Run tests")) room_goto(rm_sn_tests);

// Axes
var _screen = (sensors_get_axes() ?? 1) == SensorsAxes.Screen;
if (sn_button(20, _by + 70, 260, 40, "Axes: " + (_screen ? "follow the screen" : "device"), _screen))
    sensors_set_axes(_screen ? SensorsAxes.Device : SensorsAxes.Screen);
sn_footer();
