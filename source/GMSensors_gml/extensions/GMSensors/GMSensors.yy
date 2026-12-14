{
  "$GMExtension": "",
  "%Name": "GMSensors",
  "androidactivityinject": null,
  "androidclassname": "GMSensors",
  "androidcodeinjection": "",
  "androidinject": null,
  "androidmanifestinject": null,
  "androidPermissions": [
    "android.permission.ACTIVITY_RECOGNITION",
    "android.permission.HIGH_SAMPLING_RATE_SENSORS"
  ],
  "androidProps": true,
  "androidsourcedir": "",
  "author": "",
  "classname": "GMSensors",
  "copyToTargets": -1,
  "description": "Device motion and environment sensors: accelerometer, gyroscope, magnetometer, gravity, linear acceleration, attitude, pressure, proximity, light, steps",
  "exportToGame": true,
  "extensionVersion": "1.1.0",
  "files": [
    {
      "$GMExtensionFile": "v1",
      "%Name": "",
      "constants": [],
      "copyToTargets": -1,
      "filename": "GMSensors.ext",
      "final": "sensors_shutdown",
      "functions": [
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_get_version",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__sensors_get_version",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_get_version",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_last_error",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {String}",
          "externalName": "__EXT_NATIVE__sensors_last_error",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_last_error",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 1
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_shutdown",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_shutdown",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_shutdown",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_is_available",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_is_available",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_is_available",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_get_info",
          "argCount": 4,
          "args": [
            1,
            2,
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_get_info",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_get_info",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_get_permission",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_get_permission",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_get_permission",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_request_permission",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_request_permission",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_request_permission",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_start",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_start",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_start",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_stop",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_stop",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_stop",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_stop_all",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_stop_all",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_stop_all",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_is_running",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_is_running",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_is_running",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_get_rate",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_get_rate",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_get_rate",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_get",
          "argCount": 4,
          "args": [
            1,
            2,
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@param {Pointer} _ret_buffer\n@param {Real} _ret_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_get",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_get",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_get_value",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_get_value",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_get_value",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_set_axes",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_set_axes",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_set_axes",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_get_axes",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_get_axes",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_get_axes",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_set_screen_rotation",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} degrees\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_set_screen_rotation",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_set_screen_rotation",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_get_screen_rotation",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_get_screen_rotation",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_get_screen_rotation",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_gesture_start",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_start",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_gesture_start",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_gesture_stop",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_stop",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_gesture_stop",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_gesture_is_available",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_is_available",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_gesture_is_available",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_gesture_is_running",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_is_running",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_gesture_is_running",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_gesture_recenter",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_recenter",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_gesture_recenter",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_gesture_touch",
          "argCount": 0,
          "args": [],
          "documentation": "@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_touch",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_gesture_touch",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "sensors_gesture_simulate",
          "argCount": 1,
          "args": [
            2
          ],
          "documentation": "@param {Real} on\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_simulate",
          "help": "",
          "hidden": false,
          "kind": 4,
          "name": "sensors_gesture_simulate",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__sensors_gesture_feed",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _arg_buffer\n@param {Real} _arg_buffer_length\n@returns {Real}",
          "externalName": "__EXT_NATIVE__sensors_gesture_feed",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__sensors_gesture_feed",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        },
        {
          "$GMExtensionFunction": "",
          "%Name": "__GMSensors_invocation_handler",
          "argCount": 2,
          "args": [
            1,
            2
          ],
          "documentation": "@param {Pointer} _buffer_ptr\n@param {Real} _buffer_size",
          "externalName": "__EXT_NATIVE__GMSensors_invocation_handler",
          "help": "",
          "hidden": true,
          "kind": 4,
          "name": "__GMSensors_invocation_handler",
          "resourceType": "GMExtensionFunction",
          "resourceVersion": "2.0",
          "returnType": 2
        }
      ],
      "init": "",
      "kind": 4,
      "name": "",
      "origname": "",
      "ProxyFiles": [
        {
          "$GMProxyFile": "",
          "%Name": "GMSensors.dll",
          "name": "GMSensors.dll",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 6
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMSensors.dylib",
          "name": "libGMSensors.dylib",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 1
        },
        {
          "$GMProxyFile": "",
          "%Name": "libGMSensors.so",
          "name": "libGMSensors.so",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 7
        },
        {
          "$GMProxyFile": "",
          "%Name": "GMSensors.js",
          "name": "GMSensors.js",
          "resourceType": "GMProxyFile",
          "resourceVersion": "2.0",
          "TargetMask": 5
        }
      ],
      "resourceType": "GMExtensionFile",
      "resourceVersion": "2.0",
      "uncompress": false,
      "usesRunnerInterface": false
    }
  ],
  "gradleinject": null,
  "hasConvertedCodeInjection": true,
  "helpfile": "",
  "HTML5CodeInjection": "",
  "html5Props": true,
  "IncludedResources": [],
  "installdir": "",
  "iosCocoaPodDependencies": "",
  "iosCocoaPods": "",
  "ioscodeinjection": "\u003CYYIosPlist\u003E\r\n\r\n\u003Ckey\u003ENSMotionUsageDescription\u003C/key\u003E\r\n\u003Cstring\u003E${YYEXTOPT_GMSensors_MotionUsageDescription}\u003C/string\u003E\r\n\r\n\u003C/YYIosPlist\u003E\r\n",
  "iosdelegatename": "",
  "iosplistinject": "",
  "iosProps": true,
  "iosSystemFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "CoreMotion.framework",
      "embed": 0,
      "name": "CoreMotion.framework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "iosThirdPartyFrameworkEntries": [
    {
      "$GMExtensionFrameworkEntry": "",
      "%Name": "GMSensors.xcframework",
      "embed": 0,
      "name": "GMSensors.xcframework",
      "resourceType": "GMExtensionFrameworkEntry",
      "resourceVersion": "2.0",
      "weakReference": false
    }
  ],
  "license": "MIT",
  "maccompilerflags": "",
  "maclinkerflags": "-ObjC",
  "macsourcedir": "",
  "name": "GMSensors",
  "options": [
    {
      "$GMExtensionOption": "",
      "%Name": "MotionUsageDescription",
      "defaultValue": "Counts your steps and reads air pressure for the game.",
      "description": "iOS: the text of the Motion \u0026 Fitness permission prompt (NSMotionUsageDescription), shown for StepCounter, StepDetector and Pressure.",
      "displayName": "iOS Motion usage description",
      "exportToINI": false,
      "extensionId": null,
      "guid": "88edcf5f-697a-4c34-bed0-2fbd63413a1e",
      "hidden": false,
      "listItems": [],
      "name": "MotionUsageDescription",
      "optType": 2,
      "resourceType": "GMExtensionOption",
      "resourceVersion": "2.0"
    }
  ],
  "optionsFile": "options.json",
  "packageId": "",
  "parent": {
    "name": "GMSensors",
    "path": "folders/GMSensors.yy"
  },
  "productId": "",
  "resourceType": "GMExtension",
  "resourceVersion": "2.0",
  "sourcedir": "",
  "supportedTargets": -1,
  "tvosclassname": null,
  "tvosCocoaPodDependencies": "",
  "tvosCocoaPods": "",
  "tvoscodeinjection": "",
  "tvosdelegatename": null,
  "tvosmaccompilerflags": "",
  "tvosmaclinkerflags": "",
  "tvosplistinject": null,
  "tvosProps": false,
  "tvosSystemFrameworkEntries": [],
  "tvosThirdPartyFrameworkEntries": []
}