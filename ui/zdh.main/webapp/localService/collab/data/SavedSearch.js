// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, newId, ME } = require("./_common");
// ZBP_R_DH_SAVEDSEARCH gibi: kişi kendi aramasını ekler ve siler; kendi ve paylaşılan aramaları görür.
module.exports = {
	getInitialDataSet: () => shiftRows(require("./SavedSearch.json"), ["CreatedAt"]),
	async getAllEntries(req) {
		return ((await this.base.getAllEntries(req)) || []).filter((r) => r.Uname === ME || r.Shared);
	},
	async addEntry(entry) {
		const name = String(entry.Name || "").trim();
		if (!name) { fail(this, "168", "Name alanı boş"); }
		if (String(entry.Criteria || "").length > 4000) { fail(this, "011", "Criteria alanı için geçersiz değer"); }
		return this.base.addEntry(Object.assign(entry, { SrchId: entry.SrchId || newId(), Name: name, Uname: ME,
			Shared: !!entry.Shared, CreatedAt: iso(Date.now()) }));
	},
	async removeEntry(keys) {
		const [row] = (await this.base.fetchEntries(keys)) || [];
		if (row && row.Uname !== ME) { fail(this, "040", "Bu işlem için yetkiniz yok"); }
		return this.base.removeEntry(keys);
	}
};
