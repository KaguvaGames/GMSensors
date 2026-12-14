/// The demo's persistent controller (first instance of the first room)
global.sn_message = sensors_get_version() ?? "GMSensors is not loaded on this platform";
display_set_gui_size(1280, 720);
started = false;
