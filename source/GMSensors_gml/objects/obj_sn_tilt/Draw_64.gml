var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(SN_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (sn_header("Tilt ball")) { room_goto(rm_sn_menu); exit; }
var _l = 40, _t = 80, _r = _gw - 40, _b = _gh - 60;
draw_set_colour(SN_COL_PANEL);
draw_roundrect_ext(_l, _t, _r, _b, 24, 24, false);

var _n = array_length(trail);
for (var _i = 0; _i < _n; _i++)
{
    draw_set_alpha(_i / _n * 0.35);
    draw_circle_colour(trail[_i][0], trail[_i][1], 8 + 14 * _i / _n, SN_COL_ACCENT, SN_COL_ACCENT, false);
}
draw_set_alpha(1);
draw_circle_colour(bx, by, 26, c_white, SN_COL_ACCENT, false);

draw_set_colour(SN_COL_TEXT);
var _r0 = sensors_get(source);
if (!is_undefined(_r0) && _r0.count > 0)
    draw_text(_l + 16, _t + 12, sn_type_name(source) + "  x " + sn_num(_r0.x) + "  y " + sn_num(_r0.y) + "  z " + sn_num(_r0.z)
        + " m/s2   " + string(round(sensors_get_rate(source))) + " Hz");
else
    draw_text(_l + 16, _t + 12, result == SensorsError.Ok ? "waiting for the first sample..." : "no " + sn_type_name(source) + " here: drag the ball");
sn_footer();
