// zdh.main ekran metinleri → webapp/i18n/i18n{,_en,_tr,_ru,_uz}.properties (varsayılan = EN).
// Değer bir metinse prototip sözlüğündeki (prototype/i18n.js, TR|EN|RU|UZ) Türkçe satırdır;
// prototipte olmayan metinler { tr, en, ru, uz } olarak verilir. Var olan anahtarlar güncellenir,
// yenileri sona eklenir. Çalıştır (ui/): node scripts/main-i18n.mjs
import { readFileSync, writeFileSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import KEYS from "./main-i18n-keys.mjs";

const ui = join(dirname(fileURLToPath(import.meta.url)), "..");
const dict = new Map();
for (const line of readFileSync(join(ui, "prototype/i18n.js"), "utf8").split("\n")) {
	const p = line.split("|");
	if (p.length === 4 && !dict.has(p[0].trim())) {
		dict.set(p[0].trim(), { tr: p[0].trim(), en: p[1].trim(), ru: p[2].trim(), uz: p[3].trim() });
	}
}
const missing = [];
const values = {};
for (const [key, v] of Object.entries(KEYS)) {
	const t = typeof v === "string" ? dict.get(v) : v;
	if (!t) { missing.push(`${key}: ${v}`); continue; }
	values[key] = t;
}
if (missing.length) {
	console.error("Prototipte yok, { tr, en, ru, uz } verin:\n  " + missing.join("\n  "));
	process.exit(1);
}
// Yer tutuculu metin getText(key, args) ile MessageFormat kurallarına göre biçimlenir: tek kesme işareti alıntı
// başlatır ve {0} dolmaz ("O'tgan oy: {0}"). Bu metinlerde kesme işareti iki kez yazılır.
const quote = (s) => (/\{\d+\}/.test(s) ? s.replace(/''/g, "'").replace(/'/g, "''") : s);
const esc = (s) => quote(s).replace(/[^\x20-\x7e]/g, (c) => "\\u" + c.charCodeAt(0).toString(16).padStart(4, "0"));
for (const [file, lang] of [["i18n", "en"], ["i18n_en", "en"], ["i18n_tr", "tr"], ["i18n_ru", "ru"], ["i18n_uz", "uz"]]) {
	const path = join(ui, "zdh.main/webapp/i18n", file + ".properties");
	const lines = readFileSync(path, "utf8").replace(/\n+$/, "").split("\n");
	const index = new Map(lines.map((l, i) => [l.split("=")[0], i]));
	for (const [key, t] of Object.entries(values)) {
		const line = `${key}=${esc(t[lang])}`;
		if (index.has(key)) { lines[index.get(key)] = line; } else { lines.push(line); }
	}
	writeFileSync(path, lines.join("\n") + "\n");
}
console.log(`${Object.keys(values).length} anahtar yazıldı`);
