// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Tag.json"), ["CreatedAt"]),
	async addEntry(entry) {
		if (!(entry.Tag || "").trim()) { fail(this, "011", "Etiket boş olamaz"); }
		const all = await this.base.getAllEntries();
		if (all.filter((t) => t.DocId === entry.DocId).length >= 10) { fail(this, "110", "Etiket sınırı: belge başına 10"); }
		Object.assign(entry, { Tag: entry.Tag.trim(), CreatedBy: ME, CreatedAt: iso(Date.now()) });
		return this.base.addEntry(entry);
	}
};
