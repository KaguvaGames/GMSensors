// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsAxis
{
    X((int)0),
    Y((int)1),
    Z((int)2),
    W((int)3),
    Azimuth((int)4),
    Pitch((int)5),
    Roll((int)6),
    Accuracy((int)7),
    Timestamp((int)8),
    Count((int)9);

    private final int value;
    private SensorsAxis(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsAxis from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorsAxis.X;
            case 1:
                return SensorsAxis.Y;
            case 2:
                return SensorsAxis.Z;
            case 3:
                return SensorsAxis.W;
            case 4:
                return SensorsAxis.Azimuth;
            case 5:
                return SensorsAxis.Pitch;
            case 6:
                return SensorsAxis.Roll;
            case 7:
                return SensorsAxis.Accuracy;
            case 8:
                return SensorsAxis.Timestamp;
            case 9:
                return SensorsAxis.Count;
            default:
                return null;
        }
    }
}