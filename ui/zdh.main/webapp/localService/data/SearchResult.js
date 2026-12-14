// Üretildi: ui/scripts/content-mock.mjs. Yalnız yerel test.
"use strict";
// Süzgeç ve koşullar ZCL_DH_SEARCH gibi (kaynak: ui/scripts/search-logic.mjs). Sahte kullanıcı yönetici: hepsini görür.
const A = require("./_auth");
function filterDocs(aDocs, oQuery, oCtx) {
	const q = oQuery || {};
	const ctx = oCtx || {};
	const lower = (s) => String(s == null ? "" : s).toLocaleLowerCase("tr").trim();
	// Sayı: noktalı ondalık (sunucu biçimi). Tarih: YYYYMMDD, YYYY-AA-GG ya da GG.AA.YYYY (indeks görünümü).
	const num = (s) => (/^-?\d+(\.\d+)?$/.test(String(s).trim()) ? Number(s) : NaN);
	const ymd = (s) => {
		const t = String(s == null ? "" : s).trim();
		let m = /^(\d{4})-?(\d{2})-?(\d{2})$/.exec(t);
		if (m) { return m[1] + m[2] + m[3]; }
		m = /^(\d{2})\.(\d{2})\.(\d{4})$/.exec(t);
		return m ? m[3] + m[2] + m[1] : "";
	};
	const cp = (pattern) => new RegExp("^" + lower(pattern).split("*")
		.map((p) => p.replace(/[.+?^${}()|[\]\\]/g, "\\$&")).join(".*") + "$");
	function test(idx, f) {
		const op = String(f.op || "").toUpperCase();
		if (!/^(EQ|NE|GT|LT|GE|LE|CP|BT)$/.test(op)) { return false; }
		let v, lo, hi;
		if (op === "CP") { return cp(f.low).test(lower(idx.ValueC)); }
		if (idx.Ftype === "N") {
			v = num(idx.ValueC); lo = num(f.low); hi = op === "BT" ? num(f.high) : 0;
			if (isNaN(lo) || isNaN(hi) || isNaN(v)) { return false; }
		} else if (idx.Ftype === "D") {
			v = ymd(idx.ValueC); lo = ymd(f.low); hi = op === "BT" ? ymd(f.high) : "";
			if (!lo || (op === "BT" && !hi) || !v) { return false; }
		} else {
			v = lower(idx.ValueC); lo = lower(f.low); hi = lower(f.high);
		}
		switch (op) {
			case "EQ": return v === lo;
			case "NE": return v !== lo;
			case "GT": return v > lo;
			case "LT": return v < lo;
			case "GE": return v >= lo;
			case "LE": return v <= lo;
			default: return v >= lo && v <= hi;
		}
	}
	let aFilters = [];
	try { aFilters = q.IndexFilter ? JSON.parse(q.IndexFilter) : []; } catch (e) { aFilters = []; }
	if (!Array.isArray(aFilters)) { aFilters = []; }

	// Klasör süzgeci: alt ağaç + doğrudan bağlantılar + SAP_MATCH düzeyindeki klasörlerin otomatik bağlantıları.
	let mFolderOf = null;
	if (q.FolderId) {
		const folders = ctx.folders || [];
		const tree = [q.FolderId];
		for (let i = 0; i < tree.length; i++) {
			folders.filter((f) => f.ParentId === tree[i]).forEach((f) => tree.push(f.FolderId));
		}
		const name = (id) => (folders.find((f) => f.FolderId === id) || {}).Name || "";
		mFolderOf = {};
		(ctx.folderDocs || []).filter((r) => tree.indexOf(r.FolderId) >= 0).forEach((r) => {
			if (!mFolderOf[r.DocId]) { mFolderOf[r.DocId] = name(r.FolderId); }
		});
		folders.filter((f) => tree.indexOf(f.FolderId) >= 0).forEach((f) => {
			const lvl = (ctx.levels || []).find((l) => l.TplId === f.TplId && l.Seq === f.LvlSeq && l.SapMatch);
			if (!lvl) { return; }
			const first = String(lvl.Meta || "").split(";")[0].trim();
			let meta = {};
			try { meta = JSON.parse(f.Meta || "{}"); } catch (e) { meta = {}; }
			const value = lower(meta[first]);
			if (!first || !value) { return; }
			aDocs.forEach((d) => {
				const hit = (d.Index || []).some((x) => (x.FieldText === first || x.Fieldname === first.toUpperCase())
					&& lower(x.ValueC) === value);
				if (hit && !mFolderOf[d.DocId]) { mFolderOf[d.DocId] = f.Name; }
			});
		});
	}
	const qt = lower(q.q);
	return aDocs.filter((d) => {
		if (q.RepoId && d.RepoId !== q.RepoId) { return false; }
		if (q.DocType && d.DocType !== q.DocType) { return false; }
		if (q.SectorId && d.SectorId !== q.SectorId) { return false; }
		if (q.DispStatus && d.DispStatus !== q.DispStatus) { return false; }
		if (mFolderOf && !mFolderOf[d.DocId]) { return false; }
		if (qt) {
			const hay = lower([d.Title, d.ObjKey].concat((d.Index || []).map((x) => x.ValueC)).join(" "));
			if (hay.indexOf(qt) < 0) { return false; }
		}
		return aFilters.every((f) => (d.Index || []).some((x) => x.Fieldname === f.field && test(x, f)));
	}).map((d) => Object.assign({}, d, mFolderOf ? { FolderText: mFolderOf[d.DocId] } : {}));
}
const QUERY = ["RepoId", "DocType", "SectorId", "DispStatus", "FolderId", "IndexFilter"];
module.exports = {
	getInitialDataSet: () => require("./SearchResult.json"),
	// $search sunucuda başlık, nesne anahtarı ve indeks değerlerinde aranır; burada getAllEntries uygular.
	checkSearchQuery: () => true,
	async getAllEntries(req) {
		const all = async (name) => (await (await this.base.getEntityInterface(name)).getAllEntries()) || [];
		const rows = await this.base.getAllEntries(req);
		const [idx, fields, docs, cab, links, lvls] = await Promise.all(["DocIndex", "DocTypeField", "Document", "CabFolder",
			"DocFolder", "CabinetLevel"].map(all));
		const ftype = {};
		fields.filter((f) => f.IsActiveEntity !== false).forEach((f) => { ftype[f.Doctype + "/" + f.Fieldname] = f.Ftype; });
		const status = {};
		docs.forEach((d) => { status[d.DocId] = d.Status; });
		const q = { q: ((req && req.searchQuery) || []).join(" ") };
		QUERY.forEach((n) => { q[n] = A.filterValue(req, n); });
		// test/middleware/siblingApps.js $filter'daki " karakterini ″ yapar (sahte ayrıştırıcı " kabul etmez).
		const rawIndex = q.IndexFilter;
		if (rawIndex) { q.IndexFilter = rawIndex.replace(/\u2033/g, "\""); }
		const list = rows.map((r) => {
			let disp = r.DispStatus || "A";
			if (status[r.DocId] === "D") { disp = "D"; } else if (disp === "D") { disp = "A"; }
			return Object.assign({}, r, { DispStatus: disp, Status: status[r.DocId] || r.Status,
				Index: idx.filter((x) => x.DocId === r.DocId)
					.map((x) => Object.assign({ Ftype: ftype[x.Doctype + "/" + x.Fieldname] || "C" }, x)) });
		});
		const ctx = { folders: cab, folderDocs: links,
			levels: lvls.filter((l) => l.IsActiveEntity !== false).map((l) => ({ TplId: l.TplId, Seq: l.Seq, Meta: l.Meta, SapMatch: !!l.SapMatch })) };
		return filterDocs(list, q, ctx).map(({ Index, ...r }) => Object.assign(r, {
			FolderId: q.FolderId || r.FolderId || null, IndexFilter: rawIndex || r.IndexFilter || "" }));
	}
};
