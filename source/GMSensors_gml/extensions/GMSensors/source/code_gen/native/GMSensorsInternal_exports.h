// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMSensors_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

GMEXPORT char* __EXT_NATIVE__sensors_get_version();
GMEXPORT char* __EXT_NATIVE__sensors_last_error();
GMEXPORT double __EXT_NATIVE__sensors_shutdown();
GMEXPORT double __EXT_NATIVE__sensors_is_available(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_get_info(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_get_permission(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_request_permission(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_start(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_stop(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_stop_all();
GMEXPORT double __EXT_NATIVE__sensors_is_running(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_get_rate(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_get(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_get_value(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_set_axes(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_get_axes();
GMEXPORT double __EXT_NATIVE__sensors_set_screen_rotation(double degrees);
GMEXPORT double __EXT_NATIVE__sensors_get_screen_rotation();
GMEXPORT double __EXT_NATIVE__sensors_gesture_start(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_gesture_stop(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_gesture_is_available(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_gesture_is_running(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__sensors_gesture_recenter();
GMEXPORT double __EXT_NATIVE__sensors_gesture_touch();
GMEXPORT double __EXT_NATIVE__sensors_gesture_simulate(double on);
GMEXPORT double __EXT_NATIVE__sensors_gesture_feed(char* __arg_buffer, double __arg_buffer_length);

