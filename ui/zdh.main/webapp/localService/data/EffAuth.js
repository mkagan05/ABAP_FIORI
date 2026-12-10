// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
const A = require("./_auth.js");
module.exports = {
	getInitialDataSet: () => [],
	async getAllEntries(req) {
		const d = await A.load(this.base);
		const uname = A.filterValue(req, "Uname");
		return (uname ? [uname] : []).flatMap((u) => A.matrix(d, u));
	}
};
