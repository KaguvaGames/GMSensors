// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorType
{
    Accelerometer((int)0),
    Gyroscope((int)1),
    Magnetometer((int)2),
    Gravity((int)3),
    LinearAcceleration((int)4),
    Attitude((int)5),
    Pressure((int)6),
    Proximity((int)7),
    Light((int)8),
    StepCounter((int)9),
    StepDetector((int)10);

    private final int value;
    private SensorType(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorType from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorType.Accelerometer;
            case 1:
                return SensorType.Gyroscope;
            case 2:
                return SensorType.Magnetometer;
            case 3:
                return SensorType.Gravity;
            case 4:
                return SensorType.LinearAcceleration;
            case 5:
                return SensorType.Attitude;
            case 6:
                return SensorType.Pressure;
            case 7:
                return SensorType.Proximity;
            case 8:
                return SensorType.Light;
            case 9:
                return SensorType.StepCounter;
            case 10:
                return SensorType.StepDetector;
            default:
                return null;
        }
    }
}