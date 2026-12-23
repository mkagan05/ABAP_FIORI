// Her özel sorgu sağlayıcısı (if_rap_query_provider) sayfalamayı okumalı: istenen sayfa ($top/$skip)
// okunmazsa RAP isteği hata ile keser, okunup uygulanmazsa sayfalar tekrar eder (M2 incelemesi: zcl_dh_q_wf).
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
const files = [];
const walk = (d) => readdirSync(d).forEach((f) => {
  const p = join(d, f);
  statSync(p).isDirectory() ? walk(p) : files.push(p);
});
walk("abap/src");
let errors = 0;
for (const p of files.filter((f) => f.endsWith(".clas.abap"))) {
  const s = readFileSync(p, "utf8");
  if (!/INTERFACES\s+if_rap_query_provider/i.test(s)) { continue; }
  if (!/get_paging\(\s*\)/i.test(s)) {
    console.error(`${p}: sorgu sağlayıcısı sayfalamayı (get_paging) okumuyor`);
    errors++;
  }
}
if (errors) { process.exit(1); }
console.log("check-query-paging: sorgu sağlayıcıları sayfalamayı okuyor");
