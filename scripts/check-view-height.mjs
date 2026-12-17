// FLP'de rota görünümü ToolPage/NavContainer içine konur: kökünde sap.m.Page olan görünüm height="100%"
// taşımazsa sayfa 0 piksel yükseklikte kalır ve ekran boş görünür (sandbox'ta fark edilmeyebilir).
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
const files = [];
const walk = (d) => readdirSync(d).forEach((f) => {
  if (["node_modules", "dist", "thirdparty", "localService", "test", "prototype"].includes(f)) { return; }
  const p = join(d, f);
  statSync(p).isDirectory() ? walk(p) : (p.endsWith(".view.xml") && files.push(p));
});
walk("ui");
let errors = 0;
for (const p of files) {
  const s = readFileSync(p, "utf8");
  const view = s.match(/<(?:mvc:)?View\b[^>]*>/);
  if (!view) { continue; }
  const first = s.slice(view.index + view[0].length).match(/<([\w:]+)/);
  if (!first || first[1].split(":").pop() !== "Page") { continue; }
  if (!/\sheight="100%"/.test(view[0])) {
    console.error(`${p}: kökte Page var ama View height="100%" değil (FLP'de ekran boş görünür)`);
    errors++;
  }
}
if (errors) { process.exit(1); }
console.log("görünüm yüksekliği denetimi: tamam");
