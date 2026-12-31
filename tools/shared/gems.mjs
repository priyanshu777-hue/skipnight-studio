// Saves the gems as picture files, from the same drawing the pages use: img/level-1.svg (small, for badges) and img/gem-1.svg (big), 0 to 3.
// Run it after changing vendor/gems-1.js:  node tools/shared/gems.mjs
import { writeFileSync } from "node:fs";
import "../../vendor/gems-1.js";
const ns = s => s.replace("<svg ", '<svg xmlns="http://www.w3.org/2000/svg" ').replace(/ (class|style|aria-hidden)="[^"]*"/g, "");
for (const l of [0, 1, 2, 3]) { writeFileSync(`img/level-${l}.svg`, ns(GEM.mini(l)) + "\n"); writeFileSync(`img/gem-${l}.svg`, ns(GEM.svg(l, { p: 1, still: 1 })) + "\n"); }
console.log("8 pictures saved");
