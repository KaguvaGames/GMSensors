// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsRate
{
    Fastest((int)0),
    Normal((int)5),
    UI((int)16),
    Game((int)50),
    High((int)100);

    private final int value;
    private SensorsRate(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsRate from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorsRate.Fastest;
            case 5:
                return SensorsRate.Normal;
            case 16:
                return SensorsRate.UI;
            case 50:
                return SensorsRate.Game;
            case 100:
                return SensorsRate.High;
            default:
                return null;
        }
    }
}