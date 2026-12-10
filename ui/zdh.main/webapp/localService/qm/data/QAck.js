// Üretildi: ui/scripts/qm-mock.mjs. Yalnız yerel test.
"use strict";
const c = require("./_common");
const rows = require("./QAck.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row || row.Uname !== c.ME) { c.fail(this, "148", "Okuma onayı yalnız kendi adınıza verilebilir"); }
		if (row.Status !== "P") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → acknowledge"); }
		const next = Object.assign({}, row, { Status: "D", StatusShown: "D", AckAt: c.iso(Date.now()) });
		await this.base.updateEntry(keys, next);
		const oDoc = await this.base.getEntityInterface("QDoc");
		const [q] = await oDoc.fetchEntries({ QdocId: row.QdocId });
		if (q && q.Rev === row.Rev) {
			await c.merge(oDoc, { QdocId: q.QdocId }, { AckDone: q.AckDone + 1,
				AckLate: row.StatusShown === "L" ? Math.max(0, q.AckLate - 1) : q.AckLate });
		}
		return next;
	}
};
