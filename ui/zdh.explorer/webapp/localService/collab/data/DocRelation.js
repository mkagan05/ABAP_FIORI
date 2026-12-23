// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./DocRelation.json"), ["CreatedAt"]),
	async addEntry(entry) {
		if (entry.DocId === entry.RelDocId) { fail(this, "111", "Belge kendisiyle ilişkilendirilemez"); }
		Object.assign(entry, { CreatedBy: ME, CreatedAt: iso(Date.now()) });
		const oRelated = await this.base.getEntityInterface("DocRelated");
		await oRelated.addEntry({ DocId: entry.DocId, RelDocId: entry.RelDocId, Source: "M", RelKind: entry.RelKind || "",
			Title: "", Doctype: "" });
		return this.base.addEntry(entry);
	}
};
