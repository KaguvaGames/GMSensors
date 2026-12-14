# Writes the gesture detectors for C++, Java and JavaScript from source/src/shared/gestures.core.
#     python tools/gen_gestures.py          (--check: only say whether the outputs are up to date)
import os, re, sys
E = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "source", "GMSensors_gml", "extensions", "GMSensors")
core = open(os.path.join(E, "source", "src", "shared", "gestures.core"), encoding="utf-8").read()
head, body = core.split("\n\n", 1)
NOTE = "Made by tools/gen_gestures.py from source/src/shared/gestures.core: do not edit."

def maths(t, pre):
    return re.sub(r"\b(SQRT|ABS|ATAN2)\(", lambda m: pre + {"SQRT": "sqrt", "ABS": "fabs" if "std" in pre else "abs", "ATAN2": "atan2"}[m[1]] + "(", t)
def indent(t, n):
    return "\n".join((" " * n + l if l.strip() else "") for l in t.rstrip("\n").split("\n"))

cpp = re.sub(r"\bconst (\w+) =", r"constexpr int \1 =", maths(body, "std::"))
cpp = re.sub(r"\barr (\w+)", r"double* \1", cpp).replace("fn num", "inline double")
cpp = re.sub(r"\bnum (\w+)", r"double \1", cpp)
cpp = "// %s\n#pragma once\n\n#include <cmath>\n\nnamespace sn_gestures\n{\n%s\n}\n" % (NOTE, indent(cpp, 4))

java = re.sub(r"\bconst (\w+) =", r"static final int \1 =", maths(body, "Math."))
java = re.sub(r"\barr (\w+)", r"double[] \1", java).replace("fn num", "static double")
java = re.sub(r"\bnum (\w+)", r"double \1", java)
java = "// %s\npackage ${YYAndroidPackageName};\n\nfinal class GMSensorsGestures {\n\n    private GMSensorsGestures() { }\n\n%s\n}\n" % (NOTE, indent(java, 4))

js = re.sub(r"\bconst (\w+) =", r"var \1 =", maths(body, "Math."))
js = re.sub(r"fn num (\w+)\(([^)]*)\)", lambda m: "function %s(%s)" % (m[1], re.sub(r"\b(arr|num) ", "", m[2])), js)
js = re.sub(r"\b(num|int) (\w+)", r"var \2", js)
A, B = "    // gestures:begin", "    // gestures:end"
jp = os.path.join(E, "GMSensors.js")
old = open(jp, encoding="utf-8", newline="").read()
crlf = "\r\n" in old
old = old.replace("\r\n", "\n")
i, j = old.index(A), old.index(B)
new = old[:i] + A + " (" + NOTE + ")\n" + indent("var sn_gestures = (function ()\n{\n" + body_js + "\n})();", 4) + "\n" + old[j:] if (body_js := indent(js, 4) + "\n    return { SIZE: GS_SIZE, TOUCHED: T_TOUCHED, READY: S_READY, reset: gestureReset, step: gestureStep };") else old

stale = []
for path, text, nl in ((os.path.join(E, "source", "src", "shared", "SnGestures.h"), cpp, "\n"),
                       (os.path.join(E, "AndroidSource", "Java", "GMSensorsGestures.java"), java, "\n"),
                       (jp, new, "\r\n" if crlf else "\n")):
    have = open(path, encoding="utf-8", newline="").read().replace("\r\n", "\n") if os.path.exists(path) else None
    if have == text: continue
    stale.append(os.path.basename(path))
    if "--check" not in sys.argv: open(path, "w", encoding="utf-8", newline="").write(text.replace("\n", nl))
print(("stale: " if "--check" in sys.argv else "written: ") + ", ".join(stale) if stale else "up to date")
sys.exit(1 if stale and "--check" in sys.argv else 0)
