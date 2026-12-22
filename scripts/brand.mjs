// The brand's values for build scripts: the background's params from
// params.js and the colour functions from okhsl.js, both classic scripts the
// pages load with <script> tags.
import { readFileSync } from "node:fs";
import vm from "node:vm";
import "../src/shared/params.js";

export const colour = vm.createContext({ Math });
vm.runInContext(readFileSync(new URL("../src/shared/okhsl.js", import.meta.url), "utf8"), colour);

// Each param's starting value, by key.
export const values = Object.fromEntries(globalThis.PARAMS.filter((p) => p.key).map((p) => [p.key, p.value]));
export const darkValues = { ...values, ...globalThis.DARK };
