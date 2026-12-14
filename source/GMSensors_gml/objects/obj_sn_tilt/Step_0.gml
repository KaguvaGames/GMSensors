var _gw = display_get_gui_width(), _gh = display_get_gui_height();
var _l = 40, _t = 80, _r = _gw - 40, _b = _gh - 60, _rad = 26;
if (!placed) { bx = (_l + _r) / 2; by = (_t + _b) / 2; placed = true; }

var _dt = delta_time / 1000000;
if (_dt > 0.1) _dt = 0.1;

// Screen axes: x to the right, y up. The ball goes where the device leans: right edge down -> x < 0 -> roll right.
var _gx = sensors_get_value(source, SensorsAxis.X) ?? 0;
var _gy = sensors_get_value(source, SensorsAxis.Y) ?? 0;
var _pixels_per_ms2 = 160;
vx += -_gx * _pixels_per_ms2 * _dt;
vy +=  _gy * _pixels_per_ms2 * _dt;

if (result != SensorsError.Ok && device_mouse_check_button(0, mb_left) && sn_my() > 60)
{
    vx = (sn_mx() - bx) * 6; vy = (sn_my() - by) * 6;
}
vx *= power(0.6, _dt); vy *= power(0.6, _dt);   // rolling friction, the same at any frame rate
bx += vx * _dt; by += vy * _dt;

// walls bounce
if (bx < _l + _rad) { bx = _l + _rad; vx = abs(vx) * 0.6; }
if (bx > _r - _rad) { bx = _r - _rad; vx = -abs(vx) * 0.6; }
if (by < _t + _rad) { by = _t + _rad; vy = abs(vy) * 0.6; }
if (by > _b - _rad) { by = _b - _rad; vy = -abs(vy) * 0.6; }

array_push(trail, [bx, by]);
if (array_length(trail) > 40) array_delete(trail, 0, 1);
