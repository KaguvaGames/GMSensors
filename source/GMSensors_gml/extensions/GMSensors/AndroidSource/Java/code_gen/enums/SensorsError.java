// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.enums;

public enum SensorsError
{
    Ok((int)0),
    NotAvailable((int)-1),
    InvalidArgument((int)-2),
    PermissionDenied((int)-3),
    PermissionNeeded((int)-4),
    NotRunning((int)-5),
    Busy((int)-6),
    Failed((int)-7),
    NoActivity((int)-100);

    private final int value;
    private SensorsError(int v)
    {
        this.value = v;
    }
    public int value()
    {
        return this.value;
    }
    public static SensorsError from(int v)
    {
        switch (v)
        {
            case 0:
                return SensorsError.Ok;
            case -1:
                return SensorsError.NotAvailable;
            case -2:
                return SensorsError.InvalidArgument;
            case -3:
                return SensorsError.PermissionDenied;
            case -4:
                return SensorsError.PermissionNeeded;
            case -5:
                return SensorsError.NotRunning;
            case -6:
                return SensorsError.Busy;
            case -7:
                return SensorsError.Failed;
            case -100:
                return SensorsError.NoActivity;
            default:
                return null;
        }
    }
}