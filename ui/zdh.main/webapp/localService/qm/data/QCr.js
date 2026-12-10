// Üretildi: ui/scripts/qm-mock.mjs. Yalnız yerel test.
"use strict";
const c = require("./_common");
const rows = require("./QCr.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const miss = ["QdocId", "Reason", "Text"].find((f) => !(entry[f] || "").trim());
		if (miss) { c.fail(this, "137", "Zorunlu alan boş: " + miss); }
		const oDoc = await this.base.getEntityInterface("QDoc");
		const [q] = await oDoc.fetchEntries({ QdocId: entry.QdocId });
		if (!q) { c.fail(this, "145", "Kontrollü doküman bulunamadı"); }
		if (q.Status === "W") { c.fail(this, "140", "Bu durumda yapılamaz: W → changeRequest"); }
		const all = await this.base.getAllEntries();
		const n = all.length;
		return this.base.addEntry(Object.assign({ Prio: "N" }, entry, {
			CrId: entry.CrId || "00000000-0000-0000-0000-" + (0x8d80 + n).toString(16).padStart(12, "0"), CrNo: c.nextCr(all),
			QdocCode: q.Code, QdocTitle: q.DocTitle, Status: "N", CreatedBy: c.ME, CreatedByName: c.USERS[c.ME],
			CreatedAt: c.iso(Date.now()), DecBy: "", DecByName: "", DecAt: null, DecNote: "", CanDecide: true }));
	},
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row) { c.fail(this, "149", "Değişiklik talebi bulunamadı"); }
		if (row.Status !== "N") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → " + action.name); }
		const note = (data.Note || "").trim();
		if (action.name === "reject" && !note) { c.fail(this, "147", "Açıklama zorunlu"); }
		const next = Object.assign({}, row, { Status: action.name === "accept" ? "A" : "R", DecBy: c.ME, DecByName: c.USERS[c.ME],
			DecAt: c.iso(Date.now()), DecNote: note, CanDecide: false });
		await this.base.updateEntry(keys, next);
		if (action.name === "accept") {
			const oDoc = await this.base.getEntityInterface("QDoc");
			const [q] = await oDoc.fetchEntries({ QdocId: row.QdocId });
			if (q && q.Status === "E") {
				await c.merge(oDoc, { QdocId: q.QdocId }, { Status: "R", CrId: row.CrId, CrNo: row.CrNo });
			} else if (q && q.Status === "R" && !q.CrId) {
				await c.merge(oDoc, { QdocId: q.QdocId }, { CrId: row.CrId, CrNo: row.CrNo });
			}
		}
		return next;
	}
};
