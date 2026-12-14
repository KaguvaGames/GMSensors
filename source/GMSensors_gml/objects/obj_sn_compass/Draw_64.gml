var _gw = display_get_gui_width(), _gh = display_get_gui_height();
draw_set_colour(SN_COL_BG);
draw_rectangle(0, 0, _gw, _gh, false);
if (sn_header("Compass")) { room_goto(rm_sn_menu); exit; }

var _cx = _gw * 0.33, _cy = (_gh + 56) / 2, _rad = min(_gw * 0.28, (_gh - 140) / 2);
// dial turns so north stays north; the device's top is the top of the screen
draw_set_colour(SN_COL_PANEL);
draw_circle(_cx, _cy, _rad, false);
for (var _a = 0; _a < 360; _a += 15)
{
    var _d = 90 - (_a - shown);   // GameMaker angles: 90 = up, counter-clockwise
    var _len = (_a mod 90 == 0) ? 22 : 10;
    draw_set_colour(_a == 0 ? SN_COL_BAD : SN_COL_DIM);
    draw_line_width(_cx + lengthdir_x(_rad - _len, _d), _cy + lengthdir_y(_rad - _len, _d),
                    _cx + lengthdir_x(_rad, _d), _cy + lengthdir_y(_rad, _d), 2);
}
var _labels = ["N", "E", "S", "W"];
draw_set_halign(fa_center); draw_set_valign(fa_middle);
for (var _k = 0; _k < 4; _k++)
{
    var _d2 = 90 - (_k * 90 - shown);
    draw_set_colour(_k == 0 ? SN_COL_BAD : SN_COL_TEXT);
    draw_text_transformed(_cx + lengthdir_x(_rad - 46, _d2), _cy + lengthdir_y(_rad - 46, _d2), _labels[_k], 1.6, 1.6, 0);
}
draw_set_colour(SN_COL_ACCENT);
draw_triangle(_cx, _cy - _rad + 4, _cx - 12, _cy - _rad + 30, _cx + 12, _cy - _rad + 30, false);
draw_set_colour(SN_COL_TEXT);
draw_text_transformed(_cx, _cy, string(round(att.heading) mod 360) + " deg", 2, 2, 0);
draw_set_halign(fa_left); draw_set_valign(fa_top);

// artificial horizon from pitch and roll
var _hx = _gw * 0.75, _hy = _cy, _hr = _rad * 0.8;
draw_set_colour(SN_COL_PANEL);
draw_circle(_hx, _hy, _hr, false);
var _off = clamp(att.pitch / 90, -1, 1) * _hr;
var _ang = -att.roll;
draw_set_colour(SN_COL_Z);
draw_line_width(_hx - lengthdir_x(_hr, _ang), _hy + _off - lengthdir_y(_hr, _ang),
                _hx + lengthdir_x(_hr, _ang), _hy + _off + lengthdir_y(_hr, _ang), 4);
draw_set_colour(SN_COL_TEXT);
draw_text(_hx - _hr, _hy + _hr + 12, "pitch " + sn_num(att.pitch, 1) + "   roll " + sn_num(att.roll, 1));

draw_set_colour(att.accuracy == SensorsAccuracy.Unreliable ? SN_COL_WARN : SN_COL_DIM);
draw_text(20, 66, "source: " + mode + "   accuracy: " + sn_accuracy_name(att.accuracy)
    + (mode == "attitude" ? "   samples: " + string(att.samples) : "")
    + (att.accuracy == SensorsAccuracy.Unreliable ? "   (move the device in a figure 8 to calibrate)" : ""));
sn_footer();
