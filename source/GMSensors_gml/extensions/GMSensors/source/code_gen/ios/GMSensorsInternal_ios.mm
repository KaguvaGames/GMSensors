// ##### extgen :: Auto-generated file do not edit!! #####

#import <objc/runtime.h>
#import "core/GMExtUtils.h"
#import "GMSensorsInternal_ios.h"


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

extern "C" const char* extGetVersion(char* _ext);

// Adapter: matches const signature expected by the C++ API
static const char* ExtGetVersion(const char* ext)
{
    return extGetVersion(const_cast<char*>(ext));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@interface GMSensorsInternal ()
{
    gm::runtime::DispatchQueue __dispatch_queue;
    id<GMSensorsInterface> __impl;
}@end


@implementation GMSensorsInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMSensorsInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    ri.ExtGetVersion = &ExtGetVersion;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (instancetype)init
{
    self = [super init];
    if (self)
    {
        __impl = (id<GMSensorsInterface>)self;
    }
    return self;
}
- (char*)__EXT_NATIVE__sensors_get_version
{
    static std::string __result;
    __result = [__impl sensors_get_version];

    return (char*)__result.c_str();
}

- (char*)__EXT_NATIVE__sensors_last_error
{
    static std::string __result;
    __result = [__impl sensors_last_error];

    return (char*)__result.c_str();
}

- (double)__EXT_NATIVE__sensors_shutdown
{
    [__impl sensors_shutdown];

    return 0;
}

- (double)__EXT_NATIVE__sensors_is_available:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    bool __result = [__impl sensors_is_available:type];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_get_info:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    gm_structs::SensorsInfo __result = [__impl sensors_get_info:type];

    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct SensorsInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

- (double)__EXT_NATIVE__sensors_get_permission:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    std::int32_t __result = [__impl sensors_get_permission:type];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_request_permission:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    std::int32_t __result = [__impl sensors_request_permission:type callback:callback];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_start:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    // field: rate_hz, type: Float64
    double rate_hz = gm::wire::codec::readValue<double>(__br);

    // field: callback, type: optional<Function>
    std::optional<gm::wire::GMFunction> callback = std::nullopt;
    if (gm::wire::codec::readValue<bool>(__br))
    {
        callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);
    }

    std::int32_t __result = [__impl sensors_start:type rate_hz:rate_hz callback:callback];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_stop:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    std::int32_t __result = [__impl sensors_stop:type];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_stop_all
{
    [__impl sensors_stop_all];

    return 0;
}

- (double)__EXT_NATIVE__sensors_is_running:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    bool __result = [__impl sensors_is_running:type];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_get_rate:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    double __result = [__impl sensors_get_rate:type];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_get:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    gm_structs::SensorsReading __result = [__impl sensors_get:type];

    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct SensorsReading
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

- (double)__EXT_NATIVE__sensors_get_value:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: type, type: enum SensorType
    gm_enums::SensorType type = gm::wire::codec::readValue<gm_enums::SensorType>(__br);

    // field: axis, type: enum SensorsAxis
    gm_enums::SensorsAxis axis = gm::wire::codec::readValue<gm_enums::SensorsAxis>(__br);

    double __result = [__impl sensors_get_value:type axis:axis];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_set_axes:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: axes, type: enum SensorsAxes
    gm_enums::SensorsAxes axes = gm::wire::codec::readValue<gm_enums::SensorsAxes>(__br);

    [__impl sensors_set_axes:axes];

    return 0;
}

- (double)__EXT_NATIVE__sensors_get_axes
{
    std::int32_t __result = [__impl sensors_get_axes];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_set_screen_rotation:(double)degrees
{
    [__impl sensors_set_screen_rotation:degrees];

    return 0;
}

- (double)__EXT_NATIVE__sensors_get_screen_rotation
{
    std::int32_t __result = [__impl sensors_get_screen_rotation];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_gesture_start:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    // field: sensitivity, type: Float64
    double sensitivity = gm::wire::codec::readValue<double>(__br);

    // field: cooldown, type: Float64
    double cooldown = gm::wire::codec::readValue<double>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    std::int32_t __result = [__impl sensors_gesture_start:gesture sensitivity:sensitivity cooldown:cooldown callback:callback];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_gesture_stop:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    std::int32_t __result = [__impl sensors_gesture_stop:gesture];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_gesture_is_available:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    bool __result = [__impl sensors_gesture_is_available:gesture];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_gesture_is_running:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    bool __result = [__impl sensors_gesture_is_running:gesture];

    return static_cast<double>(__result);
}

- (double)__EXT_NATIVE__sensors_gesture_recenter
{
    [__impl sensors_gesture_recenter];

    return 0;
}

- (double)__EXT_NATIVE__sensors_gesture_touch
{
    [__impl sensors_gesture_touch];

    return 0;
}

- (double)__EXT_NATIVE__sensors_gesture_simulate:(double)on
{
    [__impl sensors_gesture_simulate:on];

    return 0;
}

- (double)__EXT_NATIVE__sensors_gesture_feed:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: gesture, type: enum SensorsGesture
    gm_enums::SensorsGesture gesture = gm::wire::codec::readValue<gm_enums::SensorsGesture>(__br);

    // field: time, type: Float64
    double time = gm::wire::codec::readValue<double>(__br);

    // field: x, type: Float64
    double x = gm::wire::codec::readValue<double>(__br);

    // field: y, type: Float64
    double y = gm::wire::codec::readValue<double>(__br);

    // field: z, type: Float64
    double z = gm::wire::codec::readValue<double>(__br);

    std::int32_t __result = [__impl sensors_gesture_feed:gesture time:time x:x y:y z:z];

    return static_cast<double>(__result);
}

// Internal function used for fetching dispatched function calls to GML
- (double)__EXT_NATIVE__GMSensors_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

@end

