// Üretildi: ui/scripts/reg-mock.mjs. Yalnız yerel test.
"use strict";
const c = require("./_common");
const rows = require("./Registry.json");
const derive = (r) => Object.assign(r, {
	StatusShown: r.IsOverdue ? "X" : r.Status,
	RespName: c.USERS[r.Resp] || r.Resp || "",
	OrgPath: (c.unitOf(r.OrgId) || {}).path || ""
});
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		c.required(this, Object.assign({ Dir: "I" }, entry));
		const now = c.iso(Date.now());
		return this.base.addEntry(derive(Object.assign({ RegNo: "", RegDate: null, ExtNo: "", Rtype: "", Channel: "", Resp: "",
			DueRule: "", DueDate: null, IsOverdue: false, OverdueDays: 0, ConfLevel: "1", RefId: null, RefNo: "", FolderId: null,
			FolderPath: "", MainDocId: null, AttCount: 0 }, entry, { Status: "D", CreatedBy: c.ME, CreatedByName: c.USERS[c.ME],
			CreatedAt: now, ChangedAt: now }))));
	},
	async updateEntry(keys, patch) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status !== "D") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → update"); }
		const merged = derive(Object.assign({}, row, patch));
		c.required(this, merged);
		return this.base.updateEntry(keys, merged);
	},
	async removeEntry(keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status !== "D") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → delete"); }
		return this.base.removeEntry(keys);
	},
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row) { c.fail(this, "139", "Evrak bulunamadı"); }
		const now = c.iso(Date.now());
		const save = async (patch) => {
			const next = derive(Object.assign({}, row, patch, { ChangedAt: now }));
			await this.base.updateEntry(keys, next);
			return next;
		};
		switch (action.name) {
			case "register": {
				c.required(this, row);
				const to = c.transition(this, row, "register");
				const d = c.today();
				const unit = c.unitOf(row.OrgId) || {};
				const resp = row.Dir === "I" ? (row.Resp || unit.mgr || "") : row.Resp;
				const next = await save({ Status: to, RegNo: c.nextNo(row.Dir), RegDate: d, Resp: resp,
					DueDate: row.Dir === "I" ? c.dueDate(d, row.DueRule) : null,
					FolderId: c.FOLDERS[3].FolderId, FolderPath: "Gelen-giden evrak / " + d.slice(0, 4) + " / " + c.MONTHS[Number(d.slice(5, 7)) - 1] });
				await c.addLog(this, next, "R");
				if (row.Dir === "I") { await c.addLog(this, next, "H"); }
				return next;
			}
			case "route": {
				const to = c.transition(this, row, "route");
				if (!data.OrgId) { c.fail(this, "137", "Zorunlu alan boş: ORG_ID"); }
				const unit = c.unitOf(data.OrgId) || {};
				const next = await save({ Status: to, OrgId: data.OrgId, Resp: data.Resp || unit.mgr || "" });
				await c.addLog(this, next, "H", { Note: data.Note || "" });
				return next;
			}
			case "reply": {
				const to = c.transition(this, row, "reply");
				const id = "00000000-0000-0000-0000-" + (0x7800 + (await this.base.getAllEntries()).length).toString(16).padStart(12, "0");
				await this.base.addEntry(derive({ RegId: id, RegNo: "", Dir: "O", RegDate: null, Party: row.Party, ExtNo: "",
					Subject: "Ynt: " + row.Subject, Rtype: "", Channel: "", OrgId: row.OrgId, Resp: "", DueRule: "", DueDate: null,
					Status: "D", IsOverdue: false, OverdueDays: 0, ConfLevel: row.ConfLevel, RefId: row.RegId, RefNo: row.RegNo,
					FolderId: null, FolderPath: "", MainDocId: null, AttCount: 0, CreatedBy: c.ME, CreatedByName: c.USERS[c.ME],
					CreatedAt: now, ChangedAt: now }));
				const next = await save({ Status: to });
				await c.addLog(this, next, "Y");
				return { RegId: id };
			}
			case "send": {
				const to = c.transition(this, row, "send");
				const next = await save({ Status: to });
				await c.addLog(this, next, "S");
				if (row.RefId) {
					const [ref] = await this.base.fetchEntries({ RegId: row.RefId });
					if (ref && "HW".indexOf(ref.Status) >= 0) {
						const refNext = derive(Object.assign({}, ref, { Status: "A", IsOverdue: false, OverdueDays: 0, ChangedAt: now }));
						await this.base.updateEntry({ RegId: ref.RegId }, refNext);
						await c.addLog(this, refNext, "A", { Note: row.RegNo });
					}
				}
				return next;
			}
			case "close": {
				const to = c.transition(this, row, "close");
				const next = await save({ Status: to, IsOverdue: false, OverdueDays: 0 });
				await c.addLog(this, next, "C", { Note: data.Note || "" });
				return next;
			}
			case "fileToCabinet": {
				const folder = c.FOLDERS.find((f) => f.FolderId === data.FolderId);
				if (!folder) { c.fail(this, "144", "Klasör bulunamadı"); }
				await c.addLog(this, row, "F", { Note: folder.Text });
				return row;
			}
			case "attach": {
				const oDocs = await this.base.getEntityInterface("RegDoc");
				const docs = await oDocs.getAllEntries();
				const other = docs.find((d) => d.DocId === data.DocId && d.RegId !== row.RegId);
				if (other) {
					const [o] = await this.base.fetchEntries({ RegId: other.RegId });
					c.fail(this, "143", "Belge bu evraka bağlanamaz: " + (o ? o.RegNo : ""));
				}
				const mine = docs.filter((d) => d.RegId === row.RegId);
				if (data.IsMain) {
					for (const d of mine.filter((x) => x.IsMain)) { await oDocs.updateEntry({ RegId: d.RegId, DocId: d.DocId }, { IsMain: false }); }
				}
				if (!mine.some((d) => d.DocId === data.DocId)) {
					await oDocs.addEntry({ RegId: row.RegId, DocId: data.DocId, IsMain: !!data.IsMain, Title: row.Subject,
						Doctype: row.Dir === "I" ? "ZEV_IN" : "ZEV_OUT", CurVer: 1, FileName: "", Mime: "", FileSize: 0 });
				}
				const count = mine.some((d) => d.DocId === data.DocId) ? mine.length : mine.length + 1;
				const next = await save({ AttCount: count, MainDocId: data.IsMain || !row.MainDocId ? data.DocId : row.MainDocId });
				await c.addLog(this, next, "T");
				return next;
			}
			default:
				return row;
		}
	}
};
