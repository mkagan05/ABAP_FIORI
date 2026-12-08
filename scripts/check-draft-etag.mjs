// Draft BO'larda toplam etag LastChanged olmalı (aktif örnek her değiştiğinde güncellenen
// alan). LocalLastChanged draft düzenlemesinde de değişir; toplam etag olarak kullanılırsa
// başka kullanıcının aktif değişikliği Activate'te fark edilmez.
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
let errors = 0;
const walk = (d) => readdirSync(d).forEach((f) => {
  const p = join(d, f);
  if (statSync(p).isDirectory()) return walk(p);
  if (!p.endsWith(".bdef.asbdef")) return;
  const src = readFileSync(p, "utf8");
  if (!/^\s*with draft;/m.test(src) || /^projection;/m.test(src)) return;
  if (!/lock master total etag LastChanged\b/.test(src)) {
    console.error(`${p}: draft BO 'lock master total etag LastChanged' kullanmalı`);
    errors++;
  }
});
walk("abap/src");
process.exit(errors ? 1 : 0);
