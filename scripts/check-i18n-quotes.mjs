// Yer tutuculu ({0}, {1} ...) çeviri metninde tek kesme işareti olmasın: UI5 getText(key, args) metni
// MessageFormat kurallarıyla biçimler; tek ' alıntı başlatır ve sonrasındaki {0} doldurulmaz
// ("O'tgan oy: {0}" → "Otgan oy: {0}"). Kesme işareti iki kez yazılır ('').
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
const files = [];
const walk = (d) => readdirSync(d).forEach((f) => {
  if (f === "node_modules" || f === "dist" || f === "thirdparty") { return; }
  const p = join(d, f);
  statSync(p).isDirectory() ? walk(p) : (p.endsWith(".properties") && files.push(p));
});
walk("ui");
const decode = (s) => s.replace(/\\u([0-9a-fA-F]{4})/g, (m, h) => String.fromCharCode(parseInt(h, 16)));
let errors = 0;
for (const p of files) {
  readFileSync(p, "utf8").split("\n").forEach((line, i) => {
    // UI5 .properties dosyalarını ISO-8859-1 okur: ASCII dışı harf \uXXXX yazılmazsa bozuk görünür ("Ã–nizleme").
    if (/[^\x00-\x7F]/.test(line)) {
      console.error(`${p}:${i + 1}: ASCII dışı karakter (\\uXXXX ile yazın)`);
      errors++;
      return;
    }
    const eq = line.indexOf("=");
    if (eq < 0 || /^\s*[#!]/.test(line)) { return; }
    const value = decode(line.slice(eq + 1));
    if (/\{\d+\}/.test(value) && /(^|[^'])'([^']|$)/.test(value.replace(/''/g, ""))) {
      console.error(`${p}:${i + 1}: ${line.slice(0, eq)} yer tutuculu metinde tek kesme işareti (iki kez yazın: '')`);
      errors++;
    }
  });
}
if (errors) {
  console.error(`${errors} i18n satırı hatalı (ASCII dışı karakter ya da yer tutuculu metinde tek kesme işareti)`);
  process.exit(1);
}
console.log("i18n kesme işareti denetimi: tamam");
