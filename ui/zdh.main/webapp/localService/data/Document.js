// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const ME = "KAGAN";
const ME_NAME = "Kağan";
const OFFICE = { docx: "word", xlsx: "cell", pptx: "slide" };
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
const now = () => new Date().toISOString().replace("Z", "0000Z");
let seq = 0;
// Çöpe atılmadan önceki durum (arka uçta ZDH_DOC-STATUS_PREV; servise açılmaz): geri yükleme buna döner.
const prevStatus = new Map();
const newId = () => "00000000-0000-0000-0003-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0");
async function curVersion(base, row) {
	const oVer = await base.getEntityInterface("DocVersion");
	return (await oVer.getAllEntries()).find((v) => v.DocId === row.DocId && v.VerNo === row.CurVer) || {};
}
async function work(base, docId) {
	const oWork = await base.getEntityInterface("DocWork", "collab");
	return { o: oWork, row: (await oWork.getAllEntries()).find((w) => w.DocId === docId) };
}
/** Yeni ara sürüm: DocVersion, CollabVersion, kalan değişiklikler ve metin yeni sürüme taşınır. */
async function newInterim(base, row, note) {
	const cur = await curVersion(base, row);
	const minor = Number(String(cur.VerLabel || "v0.0").split(".")[1] || 0) + 1;
	const major = String(cur.VerLabel || "v0.0").slice(1).split(".")[0];
	const ver = row.CurVer + 1, label = "v" + major + "." + minor, at = now();
	const oVer = await base.getEntityInterface("DocVersion");
	await oVer.addEntry(Object.assign({}, cur, { VerNo: ver, VerLabel: label, IsInterim: true, IsLocked: false, Note: note,
		UploadedBy: ME, UploadedAt: at }));
	const oColl = await base.getEntityInterface("CollabVersion", "collab");
	for (const v of (await oColl.getAllEntries()).filter((r) => r.DocId === row.DocId && r.IsCurrent)) {
		await oColl.updateEntry({ DocId: v.DocId, VerNo: v.VerNo }, { IsCurrent: false });
	}
	await oColl.addEntry({ DocId: row.DocId, VerNo: ver, VerLabel: label, IsInterim: true, IsLocked: false, IsCurrent: true,
		Note: note, FileName: cur.FileName || "", UploadedBy: ME, UploadedByName: ME_NAME, UploadedAt: at });
	for (const name of ["DocChange", "DocText"]) {
		const o = await base.getEntityInterface(name, "collab");
		for (const r of (await o.getAllEntries()).filter((x) => x.DocId === row.DocId && x.VerNo === row.CurVer)) {
			await o.addEntry(Object.assign({}, r, { VerNo: ver }));
		}
	}
	await base.updateEntry({ DocId: row.DocId }, { CurVer: ver, ChangedBy: ME, ChangedAt: at });
	return { ver, label };
}
module.exports = {
	getInitialDataSet: () => require("./Document.json"),
	async executeAction(action, data, keys) {
		if (action.name === "createWithFile") {
			// Belge + ilk sürüm + indeks + klasör + nesne bağı tek eylemde (ZA_DH_NewDoc). İstemci OData derin
			// oluşturma yerine bunu çağırır: RAP 7.57 derin oluşturmayı desteklemez.
			const title = String(data.Title || "").trim();
			if (!data.Doctype) { fail(this, "168", "Zorunlu alan boş: Doctype"); }
			if (!title) { fail(this, "168", "Zorunlu alan boş: Title"); }
			if (!String(data.FileName || "").trim()) { fail(this, "168", "Zorunlu alan boş: FileName"); }
			// Küme bu sahte serviste yoksa (yalnız gezginin kendi sahte servisi) boş kabul edilir.
			const set = async (name) => { try { return await this.base.getEntityInterface(name); } catch (e) { return null; } };
			const all = async (name) => { const o = await set(name); return o ? (await o.getAllEntries()) || [] : []; };
			const add = async (name, row) => { const o = await set(name); if (o) { await o.addEntry(row); } };
			const type = (await all("DocType")).find((t) => t.Doctype === data.Doctype && t.IsActiveEntity !== false) || {};
			const typeName = ((await all("DocTypeName")).find((t) => t.Doctype === data.Doctype) || {}).Text || data.Doctype;
			const orgName = data.OrgId ? ((await all("OrgName")).find((o) => o.OrgId === data.OrgId) || {}).Text || "" : "";
			const id = newId(), at = now();
			const doc = { DocId: id, Doctype: data.Doctype, DocTypeText: typeName, Title: title, OrgId: data.OrgId || null,
				OrgText: orgName, ConfLevel: data.ConfLevel || type.ConfDefault || "1", Status: data.Status || "A", CurVer: 1,
				CreatedBy: ME, CreatedAt: at, ChangedBy: ME, ChangedAt: at, LocalLastChanged: at, TrashedAt: null, WfId: "",
				CheckedOutBy: "", CheckedOutByName: "", CheckedOutAt: null, CheckedOutByMe: false, FinalLock: false };
			await this.base.addEntry(doc);
			let size = 0;
			try { size = Buffer.from(String(data.Content || ""), "base64").length; } catch (e) { size = 0; }
			await add("DocVersion", { DocId: id, VerNo: 1, FileName: data.FileName,
				Mime: data.Mime || "application/octet-stream", FileSize: size, Sha256: "", RepoId: type.RepoId || "CS",
				DupReason: data.DupReason || "", UploadedBy: ME, UploadedAt: at, VerLabel: "v1.0", IsInterim: false, IsLocked: false, Note: "" });
			let index = [];
			try { index = JSON.parse(data.IndexJson || "[]") || []; } catch (e) { index = []; }
			const names = await all("FieldName");
			for (const i of index) {
				const text = (names.find((n) => n.Doctype === data.Doctype && n.Fieldname === i.field) || {}).Text || i.field;
				await add("DocIndex", { DocId: id, Fieldname: i.field, FieldText: text, Doctype: data.Doctype, ValueC: String(i.value) });
			}
			if (data.FolderId) {
				const folder = (await all("FolderName")).find((f) => f.FolderId === data.FolderId) || {};
				await add("DocFolder", { DocId: id, FolderId: data.FolderId, FolderText: folder.Text || "" });
			}
			if (data.BoType && data.BoKey) {
				await add("DocObject", { DocId: id, BoType: data.BoType, BoKey: data.BoKey });
			}
			return doc;
		}
		const [row] = await this.base.fetchEntries(keys);
		let patch;
		if (action.name === "checkOut") {
			if (row.CheckedOutBy) { fail(this, "098", "Belge zaten teslim alındı"); }
			if (row.FinalLock) { fail(this, "129", "Nihai sürüm kilitli; değişiklik için yeni akış (zeyilname) gerekir"); }
			patch = { CheckedOutBy: ME, CheckedOutByName: ME_NAME, CheckedOutByMe: true, CheckedOutAt: now() };
		} else if (action.name === "checkIn") {
			if (!row.CheckedOutBy) { fail(this, "099", "Belge teslim alınmamış"); }
			patch = { CheckedOutBy: "", CheckedOutByName: "", CheckedOutByMe: false, CheckedOutAt: null };
		} else if (action.name === "editOnline") {
			const mode = data.EditMode || "T";
			if (["T", "S", "V"].indexOf(mode) < 0) { fail(this, "122", "Geçersiz kip: " + mode); }
			if (mode !== "V" && row.FinalLock) { fail(this, "129", "Nihai sürüm kilitli; değişiklik için yeni akış (zeyilname) gerekir"); }
			const cur = await curVersion(this.base, row);
			const ext = String(cur.FileName || "").split(".").pop().toLowerCase();
			if (!OFFICE[ext]) { fail(this, "125", "Bu dosya tarayıcıda düzenlenemez"); }
			if (mode !== "V" && row.CheckedOutBy && row.CheckedOutBy !== ME) { fail(this, "098", "Belge zaten teslim alındı"); }
			if (mode !== "V" && !row.CheckedOutBy) {
				await this.base.updateEntry(keys, { CheckedOutBy: ME, CheckedOutByName: ME_NAME, CheckedOutByMe: true, CheckedOutAt: now() });
			}
			const w = await work(this.base, row.DocId);
			if (w.row && mode !== "V") { await w.o.updateEntry({ DocId: row.DocId }, { EditSession: true, CheckedOutBy: ME, CheckedOutByName: ME_NAME }); }
			const config = { document: { fileType: ext, key: row.DocId + "-" + row.CurVer, title: row.Title, url: "",
				permissions: { edit: mode === "T", review: mode !== "V", comment: true, download: true, print: true } },
				documentType: OFFICE[ext], editorConfig: { mode: mode === "V" ? "view" : "edit", lang: "tr",
					user: { id: ME, name: ME_NAME }, customization: { forcesave: mode !== "V", review: { trackChanges: mode === "T" } } },
				token: "mock" };
			return { Config: JSON.stringify(config), ApiUrl: "test/fakeOnlyOffice/api.js", SessionId: newId() };
		} else if (action.name === "forceSave") {
			const w = await work(this.base, row.DocId);
			if (!w.row || !w.row.EditSession) { fail(this, "133", "Değişiklik bulunamadı: session"); }
			const v = await newInterim(this.base, row, "Ara sürüm (tarayıcıda kaydedildi)");
			await w.o.updateEntry({ DocId: row.DocId }, { CurVer: v.ver, VerLabel: v.label });
			patch = {};
		} else if (action.name === "decideChanges") {
			const cur = await curVersion(this.base, row);
			if (!/\.docx$/i.test(cur.FileName || "")) { fail(this, "134", "Bu dosyada değişiklik izleme yok"); }
			const w = await work(this.base, row.DocId);
			if (w.row && w.row.EditSession) { fail(this, "128", "Belge şu an tarayıcıda düzenleniyor"); }
			// VerNo: ekranın gördüğü sürüm; arada yeni sürüm oluştuysa karar eski listeye verilmesin (0 = denetlenmez).
			if (data.VerNo && data.VerNo !== row.CurVer) { fail(this, "133", "Değişiklik bulunamadı: v" + data.VerNo); }
			const oChg = await this.base.getEntityInterface("DocChange", "collab");
			const open = (await oChg.getAllEntries()).filter((c) => c.DocId === row.DocId && c.VerNo === row.CurVer);
			const ids = String(data.Ids || "").split(",").map((x) => x.trim()).filter(Boolean);
			const unknown = ids.find((id) => !open.some((c) => c.ChangeId === id));
			if (unknown) { fail(this, "133", "Değişiklik bulunamadı: " + unknown); }
			const decided = ids.length ? open.filter((c) => ids.indexOf(c.ChangeId) >= 0) : open;
			for (const c of decided) { await oChg.removeEntry({ DocId: c.DocId, VerNo: c.VerNo, ChangeId: c.ChangeId }); }
			const note = decided.length + " değişiklik " + (data.Accept ? "kabul edildi" : "reddedildi") + (data.Note ? " · " + data.Note : "");
			const v = await newInterim(this.base, row, note);
			if (w.row) { await w.o.updateEntry({ DocId: row.DocId }, { CurVer: v.ver, VerLabel: v.label, PendingChanges: open.length - decided.length }); }
			patch = {};
		} else if (action.name === "restore") {
			// Geri yükle: çöpteki (T) ya da silinmesi yarım kalan (X) belge önceki durumuna döner (taslak taslak kalır);
			// çöp kutusu satırı gider.
			if (row.Status !== "T" && row.Status !== "X") { fail(this, "157", "Yalnız çöp kutusundaki belgeler geri yüklenebilir"); }
			const oTrash = await this.base.getEntityInterface("Trash");
			if (oTrash && (await oTrash.getAllEntries()).some((r) => r.DocId === row.DocId)) {
				await oTrash.removeEntry({ DocId: row.DocId });
			}
			patch = { Status: prevStatus.get(row.DocId) === "D" ? "D" : "A", TrashedAt: null };
			prevStatus.delete(row.DocId);
		} else if (action.name === "placeHold" || action.name === "releaseHold") {
			// Hukuki kilit (M8, ZCL_DH_HOLD): gerekçe zorunlu (168), ikinci kez koyma / kilitsizi kaldırma 174.
			// Sahte kullanıcı yönetici; türün kilit izni (173) sahtede denetlenmez.
			const on = action.name === "placeHold";
			if (!String(data.Reason || "").trim()) { fail(this, "168", "Zorunlu alan boş: Reason"); }
			if (!!row.Hold === on) { fail(this, "174", on ? "Belge zaten hukuki kilit altında" : "Belge hukuki kilit altında değil"); }
			patch = { Hold: on, HoldReason: String(data.Reason).trim(), HoldBy: ME, HoldByName: ME_NAME, HoldAt: now() };
		} else if (action.name === "moveToTrash") {
			if (row.Hold) { fail(this, "172", "Belge hukuki kilit altında: silinemez"); }
			if (row.Status !== "T" && row.Status !== "X") { prevStatus.set(row.DocId, row.Status); }
			patch = row.Status === "T" || row.Status === "X" ? {} : { Status: "T", TrashedAt: now() };
		} else if (action.name === "purge" || action.name === "requestPurge") {
			// Kalıcı silme (M7b): yalnız çöpteki belge (157); sahte kullanıcı yönetici. Çöp kutusu satırı da gider.
			if (row.Status !== "T") { fail(this, "157", "Yalnız çöp kutusundaki belgeler kalıcı silinebilir"); }
			if (row.Hold) { fail(this, "172", "Belge hukuki kilit altında: silinemez"); }
			if (action.name === "requestPurge") { return undefined; }
			const oTrash = await this.base.getEntityInterface("Trash");
			if (oTrash) {
				const t = (await oTrash.getAllEntries()).find((r) => r.DocId === row.DocId);
				if (t) { await oTrash.removeEntry({ DocId: row.DocId }); }
			}
			await this.base.removeEntry(keys);
			return undefined;
		} else if (action.name === "archive") {
			// Arşivle (M7d Ruling 2): yalnız taslak (D) belge etkin olur (171). Akış başlatma sahtede yok.
			if (row.Status !== "D") { fail(this, "171", "Yalnız taslak belge arşivlenebilir"); }
			patch = { Status: "A", ChangedBy: ME, ChangedAt: now() };
		} else if (action.name === "logMarkedPdf") {
			// Sunucu erişim günlüğüne MPDF yazar (raporlarda indirme sayılır).
			const oLog = await this.base.getEntityInterface("DocAccessLog", "collab");
			await oLog.addEntry({ LogId: newId(), DocId: row.DocId, Ts: now(), Uname: ME, UserName: ME_NAME, VerNo: data.VerNo || row.CurVer,
				Action: "MPDF" });
			patch = {};
		} else {
			return data;
		}
		if (Object.keys(patch).length) { await this.base.updateEntry(keys, patch); }
		const [after] = await this.base.fetchEntries(keys);
		return after;
	}
};
