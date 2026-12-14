// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName};
import ${YYAndroidPackageName}.GMExtWire.GMFunction;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

import java.util.Optional;

public interface GMSensorsInterface {
    public String sensors_get_version();
    public String sensors_last_error();
    public void sensors_shutdown();
    public boolean sensors_is_available(SensorType type);
    public SensorsInfo sensors_get_info(SensorType type);
    public int sensors_get_permission(SensorType type);
    public int sensors_request_permission(SensorType type, GMFunction callback);
    public int sensors_start(SensorType type, double rate_hz, java.util.Optional<GMFunction> callback);
    public int sensors_stop(SensorType type);
    public void sensors_stop_all();
    public boolean sensors_is_running(SensorType type);
    public double sensors_get_rate(SensorType type);
    public SensorsReading sensors_get(SensorType type);
    public double sensors_get_value(SensorType type, SensorsAxis axis);
    public void sensors_set_axes(SensorsAxes axes);
    public int sensors_get_axes();
    public void sensors_set_screen_rotation(int degrees);
    public int sensors_get_screen_rotation();
    public int sensors_gesture_start(SensorsGesture gesture, double sensitivity, double cooldown, GMFunction callback);
    public int sensors_gesture_stop(SensorsGesture gesture);
    public boolean sensors_gesture_is_available(SensorsGesture gesture);
    public boolean sensors_gesture_is_running(SensorsGesture gesture);
    public void sensors_gesture_recenter();
    public void sensors_gesture_touch();
    public void sensors_gesture_simulate(boolean on);
    public int sensors_gesture_feed(SensorsGesture gesture, double time, double x, double y, double z);
}