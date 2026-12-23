// Sahte belge araması: ZCL_DH_SEARCH'ün kuralları (plan M7d Ruling 3, 10). Sahte SearchResult işleyicisi
// (content-mock.mjs üretir) bu işlevin kaynağını kendi içine alır; bu yüzden işlev kendi içinde tamdır
// (dış yardımcı ya da içe aktarma kullanmaz).
//
// aDocs: [{ DocId, DocType, RepoId, SectorId, DispStatus, Title, ObjKey, Source,
//           Index: [{ Fieldname, FieldText, Ftype ("C"|"N"|"D"), ValueC }] }]
// oQuery: { q, RepoId, DocType, SectorId, DispStatus, FolderId, IndexFilter (JSON [{field, op, low, high}]) }
// oCtx: { folders: [{ FolderId, ParentId, TplId, LvlSeq, Name, Meta (JSON) }], folderDocs: [{ DocId, FolderId }],
//         levels: [{ TplId, Seq, Meta ("a;b"), SapMatch }] }
// Dönen: eşleşen belgelerin kopyaları; FolderId süzgecinde FolderText eşleşen klasörün adıdır.
export function filterDocs(aDocs, oQuery, oCtx) {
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
