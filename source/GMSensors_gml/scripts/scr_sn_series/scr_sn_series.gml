// Made-up sensor series with known answers, for the gesture detectors: what must fire, and what must not.
//
// This file is also run as JavaScript by tools/test_gestures.mjs (a quick check without GameMaker), so it only uses
// the part of GML that is also JavaScript: var, function, for, if, arrays, and sin / exp / array_push.
// Phone axes: x right, y up, z out of the screen, m/s2. Every series is the same on every platform (own dice).

/// A series: { name, gesture (0 back tap, 1 wave, 2 cover, 3 tilt), sens, cool, samples: [t, x, y, z] flat,
/// touch: [times the screen is touched], want: ["count:direction:active", ...] in order }
function sn_series_new(_name, _gesture, _sens, _cool, _want)
{
    return { name: _name, gesture: _gesture, sens: _sens, cool: _cool, samples: [], touch: [], want: _want };
}

/// One knock's push, _age seconds after it started, averaged over the _span seconds before the sample as a motion
/// sensor does. A fingertip of a few grams hits for some 4 ms and leaves the phone moving (_power 15: 0.06 m/s), and
/// the phone's body rings for a few hundredths of a second.
function sn_knock(_age, _power, _span)
{
    if (_age < 0 || _age > 0.15) return 0;
    var _sum = 0;
    for (var _i = 0; _i < 8; _i++)
    {
        var _a = _age - _span * (_i + 0.5) / 8;
        if (_a >= 0) _sum += exp(-_a / 0.004) + 0.5 * exp(-_a / 0.011) * cos(_a * 270);
    }
    return _power * _sum / 8;
}

/// A phone in a hand. _knocks: [time, power along z, power along x, ...]. _walk: steps a second (0 = standing), with
/// _stride m/s2 of movement and _heel m/s2 of jolt at each step. _shake / _shake_hz: shaken along all axes.
function sn_hand(_s, _hz, _secs, _knocks, _walk, _stride, _heel, _shake, _shake_hz)
{
    var _seed = 7;
    var _n = _secs * _hz;
    for (var _i = 0; _i < _n; _i++)
    {
        _seed = (_seed * 16807) % 2147483647;
        var _r1 = _seed / 2147483647 - 0.5;
        _seed = (_seed * 16807) % 2147483647;
        var _r2 = _seed / 2147483647 - 0.5;
        _seed = (_seed * 16807) % 2147483647;
        var _r3 = _seed / 2147483647 - 0.5;
        var _t = 100 + (_i + _r1 * 0.2) / _hz;         // real clocks jitter
        var _at = _t - 100;
        var _sway = sin(_at * 2.9) * 0.25;
        var _x = 0.4 + _sway + _r1 * 0.2;
        var _y = 6.3 + _sway * 0.6 + _r2 * 0.2;
        var _z = 7.5 - _sway * 0.5 + _r3 * 0.2;
        for (var _k = 0; _k < array_length(_knocks); _k += 3)
        {
            _z += sn_knock(_at - _knocks[_k], _knocks[_k + 1], 1 / _hz);
            _x += sn_knock(_at - _knocks[_k], _knocks[_k + 2], 1 / _hz);
        }
        if (_walk > 0)
        {
            var _w = _at * _walk * 6.283185;
            _x += sin(_w * 0.5) * _stride * 0.5;
            _y += sin(_w) * _stride;
            _z += sin(_w + 1) * _stride * 0.8 + sin(_w * 2) * _stride * 0.4;
            var _step = floor(_at * _walk) / _walk;
            var _age = _at - _step;
            var _jolt = _heel * exp(-_age / 0.03) * cos(_age * 120);
            _y += _jolt;
            _z += _jolt * 0.7;
        }
        if (_shake > 0)
        {
            _x += sin(_at * _shake_hz * 6.283185) * _shake * 0.6;
            _y += sin(_at * _shake_hz * 6.283185 + 2) * _shake * 0.4;
            _z += sin(_at * _shake_hz * 6.283185 + 1) * _shake;
        }
        array_push(_s.samples, _t, _x, _y, _z);
    }
    return _s;
}

/// Readings that only come when they change: _list: [time, value, ...]
function sn_changes(_s, _list)
{
    for (var _i = 0; _i < array_length(_list); _i += 2) array_push(_s.samples, 100 + _list[_i], _list[_i + 1], 0, 0);
    return _s;
}

/// Gravity turning: _list: [time, sideways degrees (left down +), lean degrees (towards the player +), ...], straight
/// lines between them. _upright: how far the screen stands up at the start (0 flat, 110 an open laptop)
function sn_lean(_s, _hz, _upright, _list)
{
    var _seed = 11;
    var _last = array_length(_list) - 3;
    var _n = _list[_last] * _hz;
    var _p = 0;
    for (var _i = 0; _i < _n; _i++)
    {
        _seed = (_seed * 16807) % 2147483647;
        var _r = _seed / 2147483647 - 0.5;
        var _t = _i / _hz;
        while (_p < _last - 3 && _t >= _list[_p + 3]) _p += 3;
        var _f = (_t - _list[_p]) / (_list[_p + 3] - _list[_p]);
        var _side = (_list[_p + 1] + (_list[_p + 4] - _list[_p + 1]) * _f) / 57.29578;
        var _lean = (_upright + _list[_p + 2] + (_list[_p + 5] - _list[_p + 2]) * _f) / 57.29578;
        array_push(_s.samples, 100 + _t, 9.81 * sin(_side) + _r * 0.2, 9.81 * cos(_side) * sin(_lean) - _r * 0.2,
                   9.81 * cos(_side) * cos(_lean) + _r * 0.1);
    }
    return _s;
}

/// Every series
function sn_series_all()
{
    var _a = [];
    var _s = 0;
    var _rates = [60, 100, 200];
    // ---- back tap: must fire
    for (var _i = 0; _i < 3; _i++)
    {
        var _hz = _rates[_i];
        _s = sn_series_new("one knock", 0, 0.5, -1, ["1:0:1"]);
        array_push(_a, sn_hand(_s, _hz, 3, [1.203, 15, 2], 0, 0, 0, 0, 0));
        _s = sn_series_new("two knocks", 0, 0.5, -1, ["2:0:1"]);
        array_push(_a, sn_hand(_s, _hz, 3, [1.203, 16, 2, 1.447, 14, -1], 0, 0, 0, 0, 0));
        _s = sn_series_new("three knocks", 0, 0.5, -1, ["3:0:1"]);
        array_push(_a, sn_hand(_s, _hz, 4, [1.203, 16, 2, 1.431, 14, 1, 1.668, 15, -2], 0, 0, 0, 0, 0));
    }
    _s = sn_series_new("two pairs", 0, 0.5, -1, ["2:0:1", "2:0:1"]);
    array_push(_a, sn_hand(_s, 100, 5, [1.2, 15, 2, 1.45, 13, 0, 3.1, 14, 1, 3.33, 16, 0], 0, 0, 0, 0, 0));
    _s = sn_series_new("soft knocks, high sensitivity", 0, 1, -1, ["2:0:1"]);
    array_push(_a, sn_hand(_s, 100, 3, [1.2, 7, 0.5, 1.45, 7, 0], 0, 0, 0, 0, 0));
    _s = sn_series_new("hard knocks while strolling", 0, 0.5, -1, ["2:0:1"]);
    array_push(_a, sn_hand(_s, 100, 6, [3.2, 30, 3, 3.45, 28, 0], 1.6, 0.8, 0.8, 0, 0));
    // ---- back tap: must stay quiet
    _s = sn_series_new("soft knocks, low sensitivity", 0, 0, -1, []);
    array_push(_a, sn_hand(_s, 100, 3, [1.2, 7, 0.5, 1.45, 7, 0], 0, 0, 0, 0, 0));
    _s = sn_series_new("a second pair inside the cool-down", 0, 0.5, 2.5, ["2:0:1"]);
    array_push(_a, sn_hand(_s, 100, 5, [1.2, 15, 2, 1.45, 13, 0, 3.1, 14, 1, 3.33, 16, 0], 0, 0, 0, 0, 0));
    for (var _j = 0; _j < 3; _j++)
    {
        var _hz2 = _rates[_j];
        array_push(_a, sn_hand(sn_series_new("held still", 0, 0.5, -1, []), _hz2, 10, [], 0, 0, 0, 0, 0));
        array_push(_a, sn_hand(sn_series_new("walking", 0, 0.5, -1, []), _hz2, 15, [], 1.9, 2.5, 4, 0, 0));
        array_push(_a, sn_hand(sn_series_new("stamping along", 0, 0.5, -1, []), _hz2, 15, [], 1.7, 2, 9, 0, 0));
        array_push(_a, sn_hand(sn_series_new("running", 0, 0.5, -1, []), _hz2, 10, [], 2.8, 8, 14, 0, 0));
        array_push(_a, sn_hand(sn_series_new("shaken", 0, 0.5, -1, []), _hz2, 5, [], 0, 0, 0, 18, 4.5));
    }
    array_push(_a, sn_hand(sn_series_new("walking, high sensitivity", 0, 1, -1, []), 100, 15, [], 1.9, 2.5, 4, 0, 0));
    array_push(_a, sn_hand(sn_series_new("engine humming", 0, 0.5, -1, []), 100, 10, [], 0, 0, 0, 0.9, 23));
    array_push(_a, sn_hand(sn_series_new("knocks on the side", 0, 0.5, -1, []), 100, 4, [1.2, 3, 12, 1.45, 2, 11], 0, 0, 0, 0, 0));
    array_push(_a, sn_hand(sn_series_new("drumming", 0, 0.5, -1, []), 100, 5,
                           [1.2, 11, 1, 1.4, 11, 1, 1.6, 11, 1, 1.8, 11, 1, 2.0, 11, 1, 2.2, 11, 1, 2.4, 11, 1], 0, 0, 0, 0, 0));
    _s = sn_hand(sn_series_new("tapping the screen", 0, 0.5, -1, []), 100, 5,
                 [1.2, -8, 1, 1.45, -9, 1, 2.6, -8, 0, 3.9, -10, 2], 0, 0, 0, 0, 0);
    _s.touch = [1.21, 1.29, 1.46, 1.53, 2.61, 2.7, 3.91, 3.99];
    array_push(_a, _s);
    // ---- wave
    _s = sn_series_new("two waves", 1, 0.5, -1, ["1:0:1", "1:0:1"]);
    array_push(_a, sn_changes(_s, [0, 0, 1, 1, 1.25, 0, 2, 1, 2.1, 0]));
    _s = sn_series_new("a hand that stays, a pocket", 1, 0.5, -1, []);
    array_push(_a, sn_changes(_s, [0, 0, 1, 1, 2.5, 0, 4, 1, 30, 0]));
    _s = sn_series_new("near at the start", 1, 0.5, -1, []);
    array_push(_a, sn_changes(_s, [0, 1, 0.2, 0]));
    _s = sn_series_new("fingers fluttering", 1, 0.5, 1, ["1:0:1"]);
    array_push(_a, sn_changes(_s, [0, 0, 1, 1, 1.1, 0, 1.2, 1, 1.3, 0, 1.4, 1, 1.5, 0]));
    // ---- cover
    _s = sn_series_new("covered and uncovered", 2, 0.5, -1, ["1:0:1", "0:0:0"]);
    array_push(_a, sn_changes(_s, [0, 300, 1, 310, 2, 295, 2.4, 60, 2.6, 3, 4, 280]));
    _s = sn_series_new("sunset, then a dark room", 2, 0.5, -1, []);
    array_push(_a, sn_changes(_s, [0, 300, 5, 240, 10, 190, 15, 140, 20, 100, 25, 70, 30, 45, 35, 28, 40, 17, 45, 11, 50, 6, 55, 1, 56, 5, 57, 0]));
    _s = sn_series_new("a shadow passes", 2, 0.5, -1, []);
    array_push(_a, sn_changes(_s, [0, 300, 2, 170, 2.5, 150, 3, 290]));
    _s = sn_series_new("dark for long, weaker light after", 2, 0.5, -1, ["1:0:1", "0:0:0", "1:0:1"]);
    array_push(_a, sn_changes(_s, [0, 500, 2, 2, 60, 3, 90, 100, 95, 110, 98, 2]));
    _s = sn_series_new("covered twice inside the cool-down", 2, 0.5, 2, ["1:0:1", "0:0:0"]);
    array_push(_a, sn_changes(_s, [0, 300, 2, 2, 2.3, 300, 2.6, 2, 2.9, 300]));
    // ---- tilt
    _s = sn_series_new("flat: left, right, away, back", 3, 0.5, -1,
                       ["1:1:1", "0:1:0", "1:2:1", "0:2:0", "1:3:1", "0:3:0", "1:4:1", "0:4:0"]);
    array_push(_a, sn_lean(_s, 60, 35, [0, 0, 0, 1, 0, 0, 1.5, 30, 0, 2, 30, 0, 2.5, 0, 0, 3, 0, 0, 3.5, -30, 0, 4, -30, 0,
                                        4.5, 0, 0, 5, 0, 0, 5.5, 0, -30, 6, 0, -30, 6.5, 0, 0, 7, 0, 0, 7.5, 0, 30, 8, 0, 30, 8.5, 0, 0, 10, 0, 0]));
    _s = sn_series_new("laptop screen: left, tipped back", 3, 0.5, -1, ["1:1:1", "0:1:0", "1:3:1", "0:3:0"]);
    array_push(_a, sn_lean(_s, 30, 80, [0, 0, 0, 1, 0, 0, 1.5, 28, 0, 2, 28, 0, 2.5, 0, 0, 3, 0, 0, 3.5, 0, -28, 4, 0, -28, 4.5, 0, 0, 6, 0, 0]));
    _s = sn_series_new("an unsteady hand", 3, 0.5, -1, []);
    array_push(_a, sn_lean(_s, 60, 40, [0, 0, 0, 1, 8, -6, 2, -9, 7, 3, 10, 8, 4, -8, -9, 5, 0, 0]));
    _s = sn_series_new("hovering at the edge", 3, 0.5, -1, ["1:1:1"]);
    array_push(_a, sn_lean(_s, 60, 40, [0, 0, 0, 1, 0, 0, 1.5, 21, 0, 2, 16, 0, 2.5, 21, 0, 3, 16, 0, 3.5, 21, 0, 4, 16, 0]));
    _s = sn_series_new("walking is not a tilt", 3, 0.5, -1, []);
    array_push(_a, sn_hand(_s, 60, 10, [], 1.9, 2.5, 4, 0, 0));
    return _a;
}
