// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Tag.json"), ["CreatedAt"]),
	async addEntry(entry) {
		const tag = String(entry.Tag || "");
		if (!tag.trim() || tag !== tag.toLowerCase() || /[#s]/.test(tag) || tag.length > 40) {
			fail(this, "011", "Etiket geçersiz: " + tag);
		}
		const all = await this.base.getAllEntries();
		if (all.filter((t) => t.DocId === entry.DocId).length >= 20) { fail(this, "110", "Etiket sınırı: belge başına 20"); }
		Object.assign(entry, { Tag: entry.Tag.trim(), CreatedBy: ME, CreatedAt: iso(Date.now()) });
		return this.base.addEntry(entry);
	}
};
