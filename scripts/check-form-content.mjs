// UI5 1.108 (FES): ColumnLayout'lu SimpleForm içine doğrudan HBox/VBox/FlexBox/Toolbar konamaz
// ("... is not a valid Form content", sekme hiç çizilmez). Birden çok alan etiketin ardına doğrudan yazılır.
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
const files = [];
const walk = (d) => readdirSync(d).forEach((f) => {
  if (["node_modules", "dist", "thirdparty", "localService"].includes(f)) { return; }
  const p = join(d, f);
  statSync(p).isDirectory() ? walk(p) : (p.endsWith(".xml") && files.push(p));
});
walk("ui");
const BOXES = new Set(["HBox", "VBox", "FlexBox", "Toolbar"]);
let errors = 0;
for (const p of files) {
  const s = readFileSync(p, "utf8");
  for (const m of s.matchAll(/<form:SimpleForm\b([^>]*)>([\s\S]*?)<\/form:SimpleForm>/g)) {
    if (!m[1].includes("ColumnLayout")) { continue; }
    let depth = 0;
    for (const t of m[2].matchAll(/<(\/?)([\w:]+)((?:[^>"]|"[^"]*")*?)(\/?)>/g)) {
      if (t[1]) { depth--; continue; }
      if (depth === 0 && BOXES.has(t[2].split(":").pop())) {
        const line = s.slice(0, m.index + m[0].indexOf(m[2]) + t.index).split("\n").length;
        console.error(`${p}:${line}: ColumnLayout formunda ${t[2]} (UI5 1.108 çizmez)`);
        errors++;
      }
      if (!t[4]) { depth++; }
    }
  }
}
if (errors) { process.exit(1); }
console.log("form içeriği denetimi: tamam");
