/// Live graphs: one sensor at a time, every sample through the callback into a ring of the last 300 samples.
#macro SN_GRAPH_LEN 300
sel = SensorType.Accelerometer;
rate = SensorsRate.Game;
graph = { data: array_create(4 * SN_GRAPH_LEN, 0), head: 0, filled: 0, samples: 0, last: undefined };
result = SensorsError.Ok;

/// (Re)starts the selected sensor; the callback is bound to the graph struct (see the compass page)
start_selected = function()
{
    sensors_stop_all();
    graph.head = 0; graph.filled = 0; graph.samples = 0; graph.last = undefined;
    result = sensors_start(sel, rate, method(graph, function(_r)
    {
        last = _r;
        if (_r.error != SensorsError.Ok) return;
        var _base = head * 4;
        data[_base] = _r.x; data[_base + 1] = _r.y; data[_base + 2] = _r.z; data[_base + 3] = _r.w;
        head = (head + 1) mod SN_GRAPH_LEN;
        filled = min(filled + 1, SN_GRAPH_LEN);
        samples++;
    })) ?? SensorsError.NotAvailable;
    global.sn_message = sn_type_name(sel) + ": " + sn_error_name(result) + ((result != SensorsError.Ok) ? " " + (sensors_last_error() ?? "") : "");
};
start_selected();
