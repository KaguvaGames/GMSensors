// Runs the demo's sensor series (scr_sn_series.gml, which is also JavaScript) through the detector in GMSensors.js,
// without GameMaker:   node tools/test_gestures.mjs [-v]
import fs from "node:fs";
import { fileURLToPath } from "node:url";
const root = fileURLToPath(new URL("../source/GMSensors_gml/", import.meta.url));
const js = fs.readFileSync(root + "extensions/GMSensors/GMSensors.js", "utf8").replace(/\r\n/g, "\n");
const core = new Function(js.slice(js.indexOf("    // gestures:begin"), js.indexOf("    // gestures:end")) + "\nreturn sn_gestures;")();
const gml = fs.readFileSync(root + "scripts/scr_sn_series/scr_sn_series.gml", "utf8");
const all = new Function("sin", "cos", "exp", "floor", "array_push", "array_length", gml + "\nreturn sn_series_all();")(
    Math.sin, Math.cos, Math.exp, Math.floor, (a, ...v) => a.push(...v), (a) => a.length);
let bad = 0;
// How often a pair of knocks is counted right, whatever moment the sensor samples it: 60 / 100 / 200 Hz, by strength
if (process.argv.includes("-s")) {
    const lib = new Function("sin", "cos", "exp", "floor", "array_push", "array_length", gml + "\nreturn { hand: sn_hand, make: sn_series_new };")(
        Math.sin, Math.cos, Math.exp, Math.floor, (a, ...v) => a.push(...v), (a) => a.length);
    for (const hz of [60, 100, 200]) for (const sens of [0.5, 1]) {
        const row = [];
        for (const p of [5, 8, 12, 18, 25]) {
            let hit = 0;
            for (let k = 0; k < 40; k++) {
                const s = lib.hand(lib.make("", 0, sens, -1, []), hz, 2.6, [1.2 + k * 0.0011, p, 1, 1.45 + k * 0.0017, p * 0.9, 0], 0, 0, 0, 0, 0);
                const st = new Array(core.SIZE), out = [0, 0, 0, 0, 0]; let n = "";
                core.reset(st, 0, sens, -1);
                for (let i = 0; i < s.samples.length; i += 4) if (core.step(0, st, out, ...s.samples.slice(i, i + 4))) n += out[1];
                if (n === "2") hit++;
            }
            row.push(`${p} m/s2 ${Math.round(hit / 0.4)}%`);
        }
        console.log(`${hz} Hz, sensitivity ${sens}: ${row.join("  ")}`);
    }
}
for (const s of all) {
    const st = new Array(core.SIZE), out = [0, 0, 0, 0, 0], got = [], more = [], touch = s.touch.slice();
    core.reset(st, s.gesture, s.sens, s.cool);
    for (let i = 0; i < s.samples.length; i += 4) {
        const [t, x, y, z] = s.samples.slice(i, i + 4);
        while (touch.length && t - 100 >= touch[0]) { touch.shift(); st[core.TOUCHED] = 1; }
        if (core.step(s.gesture, st, out, t, x, y, z) > 0) { got.push(`${out[1]}:${out[2]}:${out[0]}`); more.push(`${(out[4] - 100).toFixed(2)}s v=${out[3].toFixed(2)}`); }
    }
    const ok = got.join() === s.want.join();
    if (!ok) bad++;
    if (!ok || process.argv.includes("-v")) console.log(`${ok ? "ok  " : "FAIL"} ${s.name} (${s.samples.length / 4} samples): got [${got}] want [${s.want}] ${more.join(" | ")}`);
}
console.log(`${all.length - bad} of ${all.length} series right`);
process.exit(bad ? 1 : 0);
