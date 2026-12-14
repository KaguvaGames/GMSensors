// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsGesture
{
    BackTap((int)0),
    Wave((int)1),
    Cover((int)2),
    Tilt((int)3);

    private final int value;
    private SensorsGesture(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsGesture from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorsGesture.BackTap;
            case 1:
                return SensorsGesture.Wave;
            case 2:
                return SensorsGesture.Cover;
            case 3:
                return SensorsGesture.Tilt;
            default:
                return null;
        }
    }
}