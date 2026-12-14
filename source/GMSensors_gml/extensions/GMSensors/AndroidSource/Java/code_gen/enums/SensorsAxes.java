// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsAxes
{
    Device((int)0),
    Screen((int)1);

    private final int value;
    private SensorsAxes(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsAxes from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorsAxes.Device;
            case 1:
                return SensorsAxes.Screen;
            default:
                return null;
        }
    }
}