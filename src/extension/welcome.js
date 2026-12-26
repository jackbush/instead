// welcome.html: what a first install opens. The choices are in choices.js and
// save as they're made, so Done is only a link to the home page.

import { load } from "./choices.js";

cutOut(document.getElementById("done"));
await load();
