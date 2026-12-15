// Üretildi: ui/scripts/qm-mock.mjs. Yalnız yerel test.
"use strict";
const c = require("./_common");
const rows = require("./QDoc.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const miss = ["Code", "DocId", "Cat"].find((f) => !entry[f]);
		if (miss) { c.fail(this, "137", "Zorunlu alan boş: " + miss); }
		const all = await this.base.getAllEntries();
		if (all.some((q) => q.Code === entry.Code)) { c.fail(this, "146", "Doküman kodu zaten kullanılıyor: " + entry.Code); }
		if (all.some((q) => q.DocId === entry.DocId)) { c.fail(this, "150", "Belge kontrollü dokümana bağlanamaz: " + entry.Code); }
		const oPick = await this.base.getEntityInterface("DocPick");
		const doc = (await oPick.getAllEntries()).find((x) => x.DocId === entry.DocId) || {};
		const unit = c.UNITS.find((u) => u.OrgId === doc.OrgId) || {};
		const now = c.iso(Date.now());
		return this.base.addEntry(Object.assign({ ProcCode: "", ReviewMonths: 12, AckReq: true }, entry, {
			DocTitle: doc.Title || "", OrgId: doc.OrgId || null, OrgPath: unit.Text || "", Rev: 1, Status: "T", EffDate: null,
			NextReview: null, ReviewLate: false, ReviewSoon: false, CrId: null, CrNo: "", WdReason: "", Owner: c.ME,
			OwnerName: c.USERS[c.ME], AckDone: 0, AckTotal: 0, AckLate: 0, CanEdit: true, CreatedAt: now, ChangedAt: now }));
	},
	async updateEntry(keys, patch) {
		const [row] = await this.base.fetchEntries(keys);
		if ("TR".indexOf(row.Status) < 0 && c.EDITABLE.some((f) => f in patch && patch[f] !== row[f])) {
			c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → update");
		}
		return this.base.updateEntry(keys, Object.assign({}, row, patch, { ChangedAt: c.iso(Date.now()) }));
	},
	async removeEntry(keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status !== "T") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → delete"); }
		return this.base.removeEntry(keys);
	},
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row) { c.fail(this, "145", "Kontrollü doküman bulunamadı"); }
		c.check(this, row, action.name);
		const now = c.iso(Date.now());
		const save = async (patch) => {
			const next = Object.assign({}, row, patch, { ChangedAt: now });
			await this.base.updateEntry(keys, next);
			return next;
		};
		switch (action.name) {
			case "release": {
				if (!data.EffDate) { c.fail(this, "137", "Zorunlu alan boş: EFF_DATE"); }
				if (!(data.Summary || "").trim()) { c.fail(this, "147", "Açıklama zorunlu"); }
				const rev = row.EffDate ? row.Rev + 1 : row.Rev;
				const oRev = await this.base.getEntityInterface("QRev");
				for (const r of (await oRev.getAllEntries()).filter((x) => x.QdocId === row.QdocId && !x.EffTo)) {
					await c.merge(oRev, { QdocId: r.QdocId, Rev: r.Rev }, { EffTo: data.EffDate });
				}
				await oRev.addEntry({ QdocId: row.QdocId, Rev: rev, EffFrom: data.EffDate, EffTo: null, Summary: data.Summary || "",
					RelBy: c.ME, RelByName: c.USERS[c.ME], RelAt: now });
				// Kabul edilmiş tüm talepler tamamlanır; eski revizyonların bekleyen onayları düşer.
				await c.closeCrs(this, row.QdocId, ["A"], { Status: "C", CanDecide: false });
				await c.dropAcks(this, row.QdocId, (a) => a.Rev < rev);
				// Prototip: "Rev.<n> · 36 kişiye okuma onayı gönderildi".
				const count = row.AckReq ? 36 : 0;
				await save({ Rev: rev, Status: "E", EffDate: data.EffDate, NextReview: c.addMonths(data.EffDate, row.ReviewMonths || 12),
					ReviewLate: false, ReviewSoon: false, CrId: null, CrNo: "", AckDone: 0, AckTotal: count, AckLate: 0 });
				return { ItemCount: count };
			}
			case "startRevision":
				return save({ Status: "R" });
			case "reviewed":
				return save({ NextReview: c.addMonths(c.today(), row.ReviewMonths || 12), ReviewLate: false, ReviewSoon: false });
			case "withdraw":
				if (!(data.Note || "").trim()) { c.fail(this, "147", "Açıklama zorunlu"); }
				// Geri çekilen doküman okunmaz; açık talepler gerekçeyle reddedilir.
				await c.dropAcks(this, row.QdocId, () => true);
				await c.closeCrs(this, row.QdocId, ["N", "A"], { Status: "R", CanDecide: false, DecBy: c.ME,
					DecByName: c.USERS[c.ME], DecAt: now, DecNote: data.Note });
				return save({ Status: "W", WdReason: data.Note, ReviewLate: false, ReviewSoon: false, AckDone: 0, AckTotal: 0, AckLate: 0 });
			case "remind":
				return { ItemCount: row.AckTotal - row.AckDone };
			default:
				return row;
		}
	}
};
