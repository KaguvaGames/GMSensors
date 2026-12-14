// GMSensors demo: a small immediate-mode UI (Draw GUI only) and the demo's shared helpers.

#macro SN_COL_BG       make_colour_rgb(22, 24, 30)
#macro SN_COL_PANEL    make_colour_rgb(34, 38, 48)
#macro SN_COL_BTN      make_colour_rgb(52, 58, 74)
#macro SN_COL_BTN_HOT  make_colour_rgb(72, 82, 104)
#macro SN_COL_BTN_ON   make_colour_rgb(46, 120, 100)
#macro SN_COL_ACCENT   make_colour_rgb(90, 200, 160)
#macro SN_COL_TEXT     make_colour_rgb(230, 232, 238)
#macro SN_COL_DIM      make_colour_rgb(140, 146, 160)
#macro SN_COL_OK       make_colour_rgb(110, 220, 120)
#macro SN_COL_WARN     make_colour_rgb(250, 200, 90)
#macro SN_COL_BAD      make_colour_rgb(255, 100, 90)
#macro SN_COL_X        make_colour_rgb(255, 110, 100)
#macro SN_COL_Y        make_colour_rgb(110, 220, 120)
#macro SN_COL_Z        make_colour_rgb(100, 160, 255)
#macro SN_COL_W        make_colour_rgb(250, 200, 90)

#macro SN_TYPE_COUNT 11

// The Autotest configuration (Igor --config=Autotest) runs the checks at start-up
#macro GMSN_AUTOTEST false
#macro Autotest:GMSN_AUTOTEST true

/// Sizes the GUI layer to the window so the short side is at most 720 units (phones in portrait or landscape,
/// desktop windows, browsers). Call once per step from the app object.
function sn_fit_gui()
{
    var _w = window_get_width(), _h = window_get_height();
    if (os_browser != browser_not_a_browser) { _w = browser_width; _h = browser_height; }
    if (_w <= 0 || _h <= 0) return;
    var _k = max(1, min(_w, _h) / 720);
    var _gw = round(_w / _k), _gh = round(_h / _k);
    if (display_get_gui_width() != _gw || display_get_gui_height() != _gh) display_set_gui_size(_gw, _gh);
    if (os_browser != browser_not_a_browser && (window_get_width() != _w || window_get_height() != _h))
    {
        window_set_size(_w, _h);
        surface_resize(application_surface, _w, _h);
    }
}

/// Mouse / first finger in GUI coordinates
function sn_mx() { return device_mouse_x_to_gui(0); }
function sn_my() { return device_mouse_y_to_gui(0); }

/// A button; returns true on the frame it is released over it
function sn_button(_x, _y, _w, _h, _label, _on = false, _enabled = true)
{
    var _hot = _enabled && point_in_rectangle(sn_mx(), sn_my(), _x, _y, _x + _w, _y + _h);
    var _col = _on ? SN_COL_BTN_ON : (_hot && device_mouse_check_button(0, mb_left) ? SN_COL_BTN_HOT : SN_COL_BTN);
    draw_set_alpha(_enabled ? 1 : 0.4);
    draw_set_colour(_col);
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 10, 10, false);
    draw_set_colour(SN_COL_TEXT);
    draw_set_halign(fa_center); draw_set_valign(fa_middle);
    draw_text(_x + _w / 2, _y + _h / 2, _label);
    draw_set_halign(fa_left); draw_set_valign(fa_top);
    draw_set_alpha(1);
    return _hot && device_mouse_check_button_released(0, mb_left);
}

/// The top bar: title on the left, a Back button on the right (except in the menu). Returns true when Back is used
/// (button, Android back key, Escape).
function sn_header(_title, _back = true)
{
    var _gw = display_get_gui_width();
    draw_set_colour(SN_COL_PANEL);
    draw_rectangle(0, 0, _gw, 56, false);
    draw_set_colour(SN_COL_ACCENT);
    draw_set_valign(fa_middle);
    draw_text_transformed(20, 28, _title, 1.4, 1.4, 0);
    draw_set_valign(fa_top);
    if (!_back) return false;
    var _pressed = sn_button(_gw - 130, 8, 120, 40, "Back");
    return _pressed || keyboard_check_released(vk_escape) || keyboard_check_released(vk_backspace);
}

function sn_type_name(_t)
{
    static _names = ["Accelerometer", "Gyroscope", "Magnetometer", "Gravity", "Linear accel.", "Attitude",
                     "Pressure", "Proximity", "Light", "Step counter", "Step detector"];
    return (_t >= 0 && _t < SN_TYPE_COUNT) ? _names[_t] : "type " + string(_t);
}

/// The units of x (and y, z) for a SensorType
function sn_units(_t)
{
    switch (_t)
    {
        case SensorType.Accelerometer: case SensorType.Gravity: case SensorType.LinearAcceleration: return "m/s2";
        case SensorType.Gyroscope: return "rad/s";
        case SensorType.Magnetometer: return "uT";
        case SensorType.Attitude: return "quat";
        case SensorType.Pressure: return "hPa";
        case SensorType.Proximity: return "cm";
        case SensorType.Light: return "lux";
        case SensorType.StepCounter: case SensorType.StepDetector: return "steps";
    }
    return "";
}

/// How many fields of x, y, z, w a SensorType uses
function sn_channels(_t)
{
    switch (_t)
    {
        case SensorType.Attitude: return 4;
        case SensorType.Pressure: case SensorType.Proximity: case SensorType.StepCounter: return 2;
        case SensorType.Light: case SensorType.StepDetector: return 1;
    }
    return 3;
}

function sn_error_name(_e)
{
    switch (_e)
    {
        case SensorsError.Ok: return "Ok";
        case SensorsError.NotAvailable: return "NotAvailable";
        case SensorsError.InvalidArgument: return "InvalidArgument";
        case SensorsError.PermissionDenied: return "PermissionDenied";
        case SensorsError.PermissionNeeded: return "PermissionNeeded";
        case SensorsError.NotRunning: return "NotRunning";
        case SensorsError.Busy: return "Busy";
        case SensorsError.Failed: return "Failed";
        case SensorsError.NoActivity: return "NoActivity";
    }
    return "error " + string(_e);
}

function sn_permission_name(_p)
{
    switch (_p)
    {
        case SensorsPermission.Granted: return "granted";
        case SensorsPermission.Denied: return "denied";
        case SensorsPermission.NotDetermined: return "not asked";
        case SensorsPermission.Restricted: return "restricted";
        case SensorsPermission.Unavailable: return "-";
    }
    return string(_p);
}

function sn_accuracy_name(_a)
{
    switch (_a)
    {
        case SensorsAccuracy.Unreliable: return "unreliable";
        case SensorsAccuracy.Low: return "low";
        case SensorsAccuracy.Medium: return "medium";
        case SensorsAccuracy.High: return "high";
    }
    return "unknown";
}

/// A number with a fixed number of decimals, sign always shown
function sn_num(_v, _dec = 2)
{
    var _s = string_format(abs(_v), 1, _dec);
    return (_v < 0 ? "-" : "+") + _s;
}

/// The platform's name
function sn_platform()
{
    if (os_browser != browser_not_a_browser) return "HTML5";
    switch (os_type)
    {
        case os_android: return "Android";
        case os_ios: return "iOS";
        case os_windows: return "Windows";
        case os_macosx: return "macOS";
        case os_linux: return "Linux";
    }
    return "other";
}

/// Asks for a sensor's permission and shows the answer in the footer
function sn_ask_permission(_t)
{
    var _r = sensors_request_permission(_t, function(_res)
    {
        global.sn_message = "permission " + sn_type_name(_res.type) + ": " + sn_permission_name(_res.status)
            + (_res.error != SensorsError.Ok ? " (" + sn_error_name(_res.error) + " " + _res.message + ")" : "");
    });
    if (_r == SensorsError.Ok && sensors_get_permission(_t) == SensorsPermission.NotDetermined)
        global.sn_message = (sn_platform() == "HTML5") ? "tap the screen once more to see the browser's prompt" : "waiting for the answer...";
}

/// The footer line (last message)
function sn_footer()
{
    var _gh = display_get_gui_height();
    draw_set_colour(SN_COL_DIM);
    draw_text(20, _gh - 30, global.sn_message);
}

/// A gesture event in words
function sn_gesture_text(_e)
{
    static _ways = ["level", "left", "right", "away", "toward"];
    switch (_e.gesture)
    {
        case SensorsGesture.BackTap: return string(_e.count) + (_e.count == 1 ? " knock" : " knocks") + " (" + string_format(abs(_e.value), 1, 1) + " m/s2)";
        case SensorsGesture.Wave: return "wave (" + string_format(_e.value, 1, 2) + " s)";
        case SensorsGesture.Cover: return _e.active ? "covered (" + string(round(_e.value * 100)) + "% of the light left)" : "uncovered";
        case SensorsGesture.Tilt: return _e.active ? "tilt " + _ways[_e.direction] + " (" + string(round(_e.value)) + " degrees)" : "level again";
    }
    return "?";
}
