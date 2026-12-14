// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class SensorsReadingCodec {
    private SensorsReadingCodec()
    {
    }
    public static SensorsReading read(ByteBuffer b)
    {
        SensorType type = SensorType.from(GMExtWire.readI32(b));

        SensorsError error = SensorsError.from(GMExtWire.readI32(b));

        double x = GMExtWire.readF64(b);

        double y = GMExtWire.readF64(b);

        double z = GMExtWire.readF64(b);

        double w = GMExtWire.readF64(b);

        double azimuth = GMExtWire.readF64(b);

        double pitch = GMExtWire.readF64(b);

        double roll = GMExtWire.readF64(b);

        SensorsAccuracy accuracy = SensorsAccuracy.from(GMExtWire.readI32(b));

        double timestamp = GMExtWire.readF64(b);

        double count = GMExtWire.readF64(b);

        return new SensorsReading(type, error, x, y, z, w, azimuth, pitch, roll, accuracy, timestamp, count);
    }

    public static void write(GMExtWire.IByteWriter b, SensorsReading obj)
    {
        GMExtWire.writeI32(b, obj.type().value());

        GMExtWire.writeI32(b, obj.error().value());

        GMExtWire.writeF64(b, obj.x());

        GMExtWire.writeF64(b, obj.y());

        GMExtWire.writeF64(b, obj.z());

        GMExtWire.writeF64(b, obj.w());

        GMExtWire.writeF64(b, obj.azimuth());

        GMExtWire.writeF64(b, obj.pitch());

        GMExtWire.writeF64(b, obj.roll());

        GMExtWire.writeI32(b, obj.accuracy().value());

        GMExtWire.writeF64(b, obj.timestamp());

        GMExtWire.writeF64(b, obj.count());

    }
}