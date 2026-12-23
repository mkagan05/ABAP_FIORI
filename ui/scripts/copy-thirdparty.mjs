// Üçüncü taraf kütüphaneleri node_modules'tan zdh.lib/src/zdh/lib/thirdparty içine kopyalar.
// CDN kullanılmaz: çıktı git'e eklenir ve kütüphaneyle birlikte ön uca yüklenir.
// ESM dosyaları (.mjs) .js uzantısıyla kopyalanır: ABAP depo sunucusu .mjs için JavaScript MIME türü vermez.
import { cpSync, mkdirSync, rmSync, writeFileSync, readFileSync } from "node:fs";
import { createRequire } from "node:module";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const ui = join(dirname(fileURLToPath(import.meta.url)), "..");
const nm = join(ui, "node_modules");
const out = join(ui, "zdh.lib/src/zdh/lib/thirdparty");
const require = createRequire(import.meta.url);

const files = [
  ["echarts/dist/echarts.min.js", "echarts/echarts.min.js"],
  ["echarts/LICENSE", "echarts/LICENSE"],
  ["pdfjs-dist/legacy/build/pdf.min.mjs", "pdfjs/pdf.min.js"],
  ["pdfjs-dist/legacy/build/pdf.worker.min.mjs", "pdfjs/pdf.worker.min.js"],
  ["pdfjs-dist/LICENSE", "pdfjs/LICENSE"],
  ["utif/UTIF.js", "utif/UTIF.js"],
  ["utif/LICENSE", "utif/LICENSE"],
  ["pako/dist/pako_inflate.min.js", "pako/pako_inflate.min.js"],
  ["pako/LICENSE", "pako/LICENSE"],
  ["uppy/dist/uppy.min.js", "uppy/uppy.min.js"],
  ["uppy/dist/uppy.min.css", "uppy/uppy.min.css"],
  ["@uppy/locales/dist/en_US.min.js", "uppy/locales/en_US.min.js"],
  ["@uppy/locales/dist/tr_TR.min.js", "uppy/locales/tr_TR.min.js"],
  ["@uppy/locales/dist/ru_RU.min.js", "uppy/locales/ru_RU.min.js"],
  ["@uppy/locales/dist/uz_UZ.min.js", "uppy/locales/uz_UZ.min.js"],
  ["uppy/LICENSE", "uppy/LICENSE"],
  // İşaretli PDF (M4 Ruling 2): UMD, global PDFLib
  ["pdf-lib/dist/pdf-lib.min.js", "pdflib/pdf-lib.min.js"],
  ["pdf-lib/LICENSE.md", "pdflib/LICENSE.md"]
];

rmSync(out, { recursive: true, force: true });
for (const [from, to] of files) {
  mkdirSync(dirname(join(out, to)), { recursive: true });
  let text = readFileSync(join(nm, from), "utf8");
  // Kaynak haritası dosyaları kopyalanmaz; tarayıcı 404 almasın diye başvuru silinir.
  text = text.replace(/\n?\/\/# sourceMappingURL=\S+\s*$/, "\n");
  writeFileSync(join(out, to), text);
}

// ECharts yerel ayarları (yalnız TR ve RU; EN yerleşik) UI5 modülü olarak yazılır.
for (const lang of ["TR", "RU"]) {
  const obj = require(join(nm, `echarts/i18n/lang${lang}-obj.js`));
  mkdirSync(join(out, "echarts/locale"), { recursive: true });
  writeFileSync(join(out, `echarts/locale/${lang}.js`),
    `/* Apache ECharts ${lang} yerel ayarı (Apache-2.0), copy-thirdparty.mjs ile üretildi */\n` +
    `sap.ui.define([], function () {\n\t"use strict";\n\treturn ${JSON.stringify(obj, null, "\t").replace(/\n/g, "\n\t")};\n});\n`);
}

const versions = Object.fromEntries(["echarts", "pdfjs-dist", "utif", "pako", "uppy", "@uppy/locales", "pdf-lib"].map(
  (p) => [p, JSON.parse(readFileSync(join(nm, p, "package.json"), "utf8")).version]));
writeFileSync(join(out, "VERSIONS.json"), JSON.stringify(versions, null, 2) + "\n");
console.log("thirdparty:", versions);
