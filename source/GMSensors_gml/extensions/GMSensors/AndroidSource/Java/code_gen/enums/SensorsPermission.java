// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsPermission
{
    Granted((int)0),
    Denied((int)1),
    NotDetermined((int)2),
    Restricted((int)3),
    Unavailable((int)4);

    private final int value;
    private SensorsPermission(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsPermission from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorsPermission.Granted;
            case 1:
                return SensorsPermission.Denied;
            case 2:
                return SensorsPermission.NotDetermined;
            case 3:
                return SensorsPermission.Restricted;
            case 4:
                return SensorsPermission.Unavailable;
            default:
                return null;
        }
    }
}