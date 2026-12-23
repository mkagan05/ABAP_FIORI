// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Follow.json"), ["CreatedAt"]),
	async addEntry(entry) {
		if (["D", "F"].indexOf(entry.ObjKind) < 0) { fail(this, "040", "Bu nesne takip edilemez"); }
		// ZR_DH_Follow: Uname anahtar ve zorunlu; yalnız kendi satırı (validate_own 040).
		if (entry.Uname !== ME) { fail(this, "040", "Yalnız kendi takibiniz eklenebilir"); }
		return this.base.addEntry(Object.assign(entry, { Uname: ME, CreatedAt: iso(Date.now()) }));
	}
};
