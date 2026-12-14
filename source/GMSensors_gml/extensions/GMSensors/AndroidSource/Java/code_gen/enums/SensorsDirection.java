// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsDirection
{
    None((int)0),
    Left((int)1),
    Right((int)2),
    Away((int)3),
    Toward((int)4);

    private final int value;
    private SensorsDirection(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsDirection from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorsDirection.None;
            case 1:
                return SensorsDirection.Left;
            case 2:
                return SensorsDirection.Right;
            case 3:
                return SensorsDirection.Away;
            case 4:
                return SensorsDirection.Toward;
            default:
                return null;
        }
    }
}