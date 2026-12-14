// Üretildi: ui/scripts/reg-mock.mjs. Yalnız yerel test.
"use strict";
const c = require("./_common");
const rows = require("./LetterTemplate.json");
// ZCL_DH_LETTER check_file: ad ve içerik zorunlu (168), yalnız .docx (002), en çok 2 MB (003).
function check(base, row) {
	if (!String(row.Name || "").trim()) { c.fail(base, "168", "Zorunlu alan boş: Name"); }
	if (!row.Content) { c.fail(base, "168", "Zorunlu alan boş: Content"); }
	if (!/\.docx$/i.test(row.FileName || "")) { c.fail(base, "002", "Dosya türüne izin verilmiyor: " + (row.FileName || "")); }
	if (Math.floor(String(row.Content).length * 3 / 4) > 2 * 1024 * 1024) { c.fail(base, "003", "Dosya 2 MB sınırını aşıyor"); }
}
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const all = await this.base.getAllEntries();
		const row = Object.assign({ Descr: "", Active: true }, entry, {
			TplId: entry.TplId || "00000000-0000-0000-0000-" + (0xa100 + all.length).toString(16).padStart(12, "0"),
			ChangedBy: c.ME, ChangedAt: c.iso(Date.now()), LocalLastChanged: c.iso(Date.now()) });
		check(this, row);
		return this.base.addEntry(row);
	},
	async updateEntry(keys, patch) {
		const [row] = await this.base.fetchEntries(keys);
		const merged = Object.assign({}, row, patch, { ChangedBy: c.ME, ChangedAt: c.iso(Date.now()) });
		check(this, merged);
		return this.base.updateEntry(keys, merged);
	}
};
