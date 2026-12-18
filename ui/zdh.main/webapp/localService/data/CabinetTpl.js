// Üretildi: ui/scripts/types-mock.mjs. Yalnız yerel test.
"use strict";
// validate / publish / copy: ZCL_DH_CAB_TPL ve ZBP_R_DH_CABINETTPL gibi (iletiler Türkçe).
let seq = 0;
const newId = () => "00000000-0000-0000-0008-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0");
const flags = (bActive) => ({ IsActiveEntity: bActive, HasActiveEntity: false, HasDraftEntity: false });
const ph = (s) => (String(s || "").match(/\{([^{}]+)\}/g) || []).map((x) => x.slice(1, -1).trim());
function subs(s) {
	try { const a = JSON.parse(s || "[]"); return Array.isArray(a) ? a : []; } catch (e) { return []; }
}
async function issues(base, keys) {
	const oLvl = await base.getEntityInterface("CabinetLevel");
	const aLvl = ((await oLvl.fetchEntries({ TplId: keys.TplId, IsActiveEntity: keys.IsActiveEntity !== false })) || [])
		.sort((a, b) => a.Seq - b.Seq);
	const aTypes = ((await (await base.getEntityInterface("DocType")).fetchEntries({ IsActiveEntity: true })) || [])
		.map((t) => t.Doctype);
	if (!aLvl.length) { return [{ IssueLevel: 0, Message: "Şablonda düzey yok" }]; }
	const out = [];
	const meta = [];
	for (const l of aLvl) {
		if (!String(l.LvlName || "").trim()) { out.push({ IssueLevel: l.Seq, Message: "Düzey " + l.Seq + ": düzey adı boş" }); }
		String(l.Meta || "").split(";").map((x) => x.trim()).filter(Boolean).forEach((x) => meta.push(x));
		ph(l.NamePattern).filter((x) => meta.indexOf(x) < 0).forEach((x) => out.push({ IssueLevel: l.Seq,
			Message: "Düzey " + l.Seq + ": {" + x + "} bu ya da üst düzeyin üst veri alanı değil" }));
		const seen = [];
		for (const s of subs(l.AutoSub)) {
			if (seen.indexOf(s.name) >= 0) { out.push({ IssueLevel: l.Seq, Message: "Düzey " + l.Seq + ": " + s.name + " alt klasörü iki kez tanımlı" }); }
			seen.push(s.name);
			(s.types || []).filter((t) => aTypes.indexOf(t) < 0).forEach((t) => out.push({ IssueLevel: l.Seq,
				Message: "Düzey " + l.Seq + ": alt klasörde bilinmeyen belge türü " + t }));
		}
	}
	return out;
}
module.exports = {
	getInitialDataSet: () => require("./CabinetTpl.json"),
	async executeAction(action, data, keys) {
		if (action.name === "validate") { return issues(this.base, keys); }
		if (action.name === "publish") {
			const a = await issues(this.base, keys);
			if (a.length) { this.throwError(a[0].Message, 400, { error: { code: "ZDH_MSG/16x", message: a[0].Message } }); }
			await this.base.updateEntry(keys, { PublishedAt: new Date().toISOString().replace("Z", "0000Z"), PublishedBy: "TESTUSER" });
			const [row] = await this.base.fetchEntries(keys);
			return row;
		}
		if (action.name !== "copy") { return undefined; }
		// Taslaklı BO'da factory action: ResultIsActiveEntity verilmezse sonuç taslaktır (RAP %param-%is_draft).
		const ACT = flags(data && data.ResultIsActiveEntity === true);
		const [src] = await this.base.fetchEntries(keys);
		const id = newId();
		const row = Object.assign({}, src, ACT, { TplId: id, Code: String(src.Code).slice(0, 18) + "_K", PublishedAt: null,
			PublishedBy: "", FolderCount: 0 });
		await this.base.addEntry(row);
		const oLvl = await this.base.getEntityInterface("CabinetLevel");
		for (const r of (await oLvl.fetchEntries({ TplId: src.TplId, IsActiveEntity: true })) || []) {
			await oLvl.addEntry(Object.assign({}, r, ACT, { TplId: id }));
		}
		const oTx = await this.base.getEntityInterface("CabinetTplText");
		for (const r of (await oTx.fetchEntries({ TplId: src.TplId, IsActiveEntity: true })) || []) {
			await oTx.addEntry(Object.assign({}, r, ACT, { TplId: id, Text: r.Text + " (kopya)" }));
		}
		return row;
	}
};
