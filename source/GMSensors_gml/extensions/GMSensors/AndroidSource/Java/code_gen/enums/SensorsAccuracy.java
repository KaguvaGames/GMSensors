// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsAccuracy
{
    Unknown((int)-1),
    Unreliable((int)0),
    Low((int)1),
    Medium((int)2),
    High((int)3);

    private final int value;
    private SensorsAccuracy(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsAccuracy from(int v)
    {
        switch (v)
        {
            case -1:
                return SensorsAccuracy.Unknown;
            case 0:
                return SensorsAccuracy.Unreliable;
            case 1:
                return SensorsAccuracy.Low;
            case 2:
                return SensorsAccuracy.Medium;
            case 3:
                return SensorsAccuracy.High;
            default:
                return null;
        }
    }
}