// ##### extgen :: Auto-generated file do not edit!! #####

package ${YYAndroidPackageName}.codecs;

import java.nio.ByteBuffer;

import ${YYAndroidPackageName}.GMExtWire;
import ${YYAndroidPackageName}.GMExtWire.GMValue;
import ${YYAndroidPackageName}.enums.*;
import ${YYAndroidPackageName}.records.*;

public final class SensorsGestureEventCodec {
    private SensorsGestureEventCodec()
    {
    }
    public static SensorsGestureEvent read(ByteBuffer b)
    {
        SensorsGesture gesture = SensorsGesture.from(GMExtWire.readI32(b));

        SensorsError error = SensorsError.from(GMExtWire.readI32(b));

        boolean active = GMExtWire.readBool(b);

        int count = GMExtWire.readI32(b);

        SensorsDirection direction = SensorsDirection.from(GMExtWire.readI32(b));

        double value = GMExtWire.readF64(b);

        double timestamp = GMExtWire.readF64(b);

        return new SensorsGestureEvent(gesture, error, active, count, direction, value, timestamp);
    }

    public static void write(GMExtWire.IByteWriter b, SensorsGestureEvent obj)
    {
        GMExtWire.writeI32(b, obj.gesture().value());

        GMExtWire.writeI32(b, obj.error().value());

        GMExtWire.writeBool(b, obj.active());

        GMExtWire.writeI32(b, obj.count());

        GMExtWire.writeI32(b, obj.direction().value());

        GMExtWire.writeF64(b, obj.value());

        GMExtWire.writeF64(b, obj.timestamp());

    }
}