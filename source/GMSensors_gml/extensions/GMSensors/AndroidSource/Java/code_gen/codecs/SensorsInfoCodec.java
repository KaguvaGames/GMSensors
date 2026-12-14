// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class SensorsInfoCodec {
    private SensorsInfoCodec()
    {
    }
    public static SensorsInfo read(ByteBuffer b)
    {
        SensorType type = SensorType.from(GMExtWire.readI32(b));

        boolean available = GMExtWire.readBool(b);

        String name = GMExtWire.readString(b);

        String vendor = GMExtWire.readString(b);

        String source = GMExtWire.readString(b);

        double max_range = GMExtWire.readF64(b);

        double resolution = GMExtWire.readF64(b);

        double max_rate = GMExtWire.readF64(b);

        double power = GMExtWire.readF64(b);

        SensorsPermission permission = SensorsPermission.from(GMExtWire.readI32(b));

        return new SensorsInfo(type, available, name, vendor, source, max_range, resolution, max_rate, power, permission);
    }

    public static void write(GMExtWire.IByteWriter b, SensorsInfo obj)
    {
        GMExtWire.writeI32(b, obj.type().value());

        GMExtWire.writeBool(b, obj.available());

        GMExtWire.writeString(b, obj.name());

        GMExtWire.writeString(b, obj.vendor());

        GMExtWire.writeString(b, obj.source());

        GMExtWire.writeF64(b, obj.max_range());

        GMExtWire.writeF64(b, obj.resolution());

        GMExtWire.writeF64(b, obj.max_rate());

        GMExtWire.writeF64(b, obj.power());

        GMExtWire.writeI32(b, obj.permission().value());

    }
}