// Prototip sözlüğünü (ui/prototype/i18n.js, satır: TR|EN|RU|UZ) UI5 i18n dosyalarına çevirir.
// Çıktı: zdh.lib/src/zdh/lib/i18n/i18n{,_en,_tr,_ru,_uz}.properties (varsayılan = EN). Çıktılar commitlenir.
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import keys from "./i18n-keys.mjs";

const ui = join(dirname(fileURLToPath(import.meta.url)), "..");
const src = readFileSync(join(ui, "prototype/i18n.js"), "utf8");
const dict = new Map();
for (const line of src.split("\n")) {
	const p = line.split("|");
	if (p.length === 4) {
		const t = { tr: p[0].trim(), en: p[1].trim(), ru: p[2].trim(), uz: p[3].trim() };
		const a = dict.get(t.tr) || [];
		if (!a.some((x) => x.en === t.en && x.ru === t.ru && x.uz === t.uz)) {
			a.push(t);
		}
		dict.set(t.tr, a);
	}
}

const langs = ["en", "tr", "ru", "uz"];
const missing = [];
const ambiguous = [];
const rows = Object.entries(keys).map(([key, v]) => {
	const a = typeof v === "string" ? dict.get(v) || [] : [v];
	// Aynı Türkçe metnin prototipte farklı anlamları varsa (ör. "Ara" = ara / Aralık) anahtar açıkça çevrilmelidir.
	if (a.length > 1) {
		ambiguous.push(`${key} (${a.map((x) => x.en).join(" / ")})`);
	}
	const t = a[0];
	if (!t || langs.some((l) => !t[l])) {
		missing.push(key);
	}
	return [key, t || {}];
});
if (ambiguous.length) {
	console.error("Prototipte birden çok anlamı olan metin; { tr, en, ru, uz } ile verin:", ambiguous.join(", "));
	process.exit(1);
}
if (missing.length) {
	console.error("Prototipte bulunamayan / eksik çeviri:", missing.join(", "));
	process.exit(1);
}

// .properties: ISO-8859-1 dışı karakterler \\uXXXX olarak kaçırılır (UI5 1.108 güvenli yolu).
// Yer tutuculu metinde kesme işareti iki kez yazılır (MessageFormat: tek ' alıntı başlatır, {0} dolmaz).
const quote = (s) => (/\{\d+\}/.test(s) ? s.replace(/''/g, "'").replace(/'/g, "''") : s);
const esc = (s) => quote(s).replace(/\\/g, "\\\\").replace(/\n/g, "\\n")
	.replace(/[^\x20-\x7e]/g, (c) => "\\u" + c.charCodeAt(0).toString(16).padStart(4, "0"));
const out = join(ui, "zdh.lib/src/zdh/lib/i18n");
mkdirSync(out, { recursive: true });
const head = "# port-i18n.mjs ile üretildi; elle düzenlemeyin, scripts/i18n-keys.mjs'yi değiştirin\n";
for (const [file, lang] of [["i18n", "en"], ...langs.map((l) => ["i18n_" + l, l])]) {
	writeFileSync(join(out, file + ".properties"),
		head + rows.map(([k, t]) => `${k}=${esc(t[lang])}`).join("\n") + "\n");
}
console.log(`i18n: ${rows.length} anahtar × ${langs.length} dil yazıldı`);
