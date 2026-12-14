// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Favorite.json"), ["CreatedAt"]),
	async addEntry(entry) {
		// Sunucu validateOwn: anahtardaki kullanıcı oturum kullanıcısı değilse 040.
		if (entry.Uname !== ME) { fail(this, "040", "Bu işlem için yetkiniz yok"); }
		return this.base.addEntry(Object.assign(entry, { CreatedAt: iso(Date.now()) }));
	}
};
