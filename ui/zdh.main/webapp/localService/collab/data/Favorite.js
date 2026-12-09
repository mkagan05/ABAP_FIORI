// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Favorite.json"), ["CreatedAt"]),
	async addEntry(entry) {
		return this.base.addEntry(Object.assign(entry, { Uname: ME, CreatedAt: iso(Date.now()) }));
	}
};
