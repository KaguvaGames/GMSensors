// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class SensorsPermissionResultCodec {
    private SensorsPermissionResultCodec()
    {
    }
    public static SensorsPermissionResult read(ByteBuffer b)
    {
        SensorType type = SensorType.from(GMExtWire.readI32(b));

        boolean granted = GMExtWire.readBool(b);

        SensorsPermission status = SensorsPermission.from(GMExtWire.readI32(b));

        SensorsError error = SensorsError.from(GMExtWire.readI32(b));

        String message = GMExtWire.readString(b);

        return new SensorsPermissionResult(type, granted, status, error, message);
    }

    public static void write(GMExtWire.IByteWriter b, SensorsPermissionResult obj)
    {
        GMExtWire.writeI32(b, obj.type().value());

        GMExtWire.writeBool(b, obj.granted());

        GMExtWire.writeI32(b, obj.status().value());

        GMExtWire.writeI32(b, obj.error().value());

        GMExtWire.writeString(b, obj.message());

    }
}