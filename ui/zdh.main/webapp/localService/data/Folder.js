// Üretildi: ui/scripts/content-mock.mjs. Yalnız yerel test.
"use strict";
// Kabinet eylemleri (statik): ZCL_DH_CAB_OPEN ve ZBP_R_DH_FOLDER gibi; izin bitleri CabFolder.Perms (V 1, C 2, U 4, A 8, X 16).
let seq = 0;
const newId = () => "00000000-0000-0000-000b-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0");
const MSG = { "040": "Bu işlem için yetkiniz yok", "041": "Klasör boş değil", "167": "Kabinet şablonu yayınlanmamış",
	"168": "&1 alanı boş" };
let self = null;   // throwError işleyicinin kendisinde (this), base'de değil
function fail(code, v1) {
	const message = MSG[code].replace("&1", v1 || "");
	self.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message } });
}
const parse = (s) => { try { const o = JSON.parse(s || "{}"); return o && typeof o === "object" ? o : {}; } catch (e) { return {}; } };
async function cabinet(base) {
	const o = await base.getEntityInterface("CabFolder");
	return { o, rows: (await o.getAllEntries()) || [] };
}
async function need(base, id, bit) {
	const { o, rows } = await cabinet(base);
	const f = rows.find((r) => r.FolderId === id);
	if (!f || !(f.Perms & bit)) { fail("040"); }
	return { o, rows, f };
}
async function levels(base, tplId) {
	const o = await base.getEntityInterface("CabinetLevel");
	return ((await o.getAllEntries()) || []).filter((l) => l.TplId === tplId && l.IsActiveEntity !== false)
		.sort((a, b) => a.Seq - b.Seq);
}
async function addFolder(base, row) {
	const { o } = await cabinet(base);
	await o.addEntry(row);
	const oF = await base.getEntityInterface("Folder");
	await oF.addEntry({ FolderId: row.FolderId, ParentId: row.ParentId, Code: row.Name.slice(0, 20) });
	return row;
}
module.exports = {
	getInitialDataSet: () => require("./Folder.json"),
	async executeAction(action, data, keys) {
		self = this;
		const base = this.base;
		if (action.name === "move") {
			const id = keys && keys.FolderId;
			const { o, rows } = await cabinet(base);
			const par = rows.find((r) => r.FolderId === data.NewParent);
			let up = par;
			while (up) {   // kendi altına taşınamaz
				if (up.FolderId === id) { fail("040"); }
				up = rows.find((r) => r.FolderId === up.ParentId);
			}
			if (!par || !rows.some((r) => r.FolderId === id)) { fail("040"); }
			const moved = new Set([id]);
			let grew = true;
			while (grew) {
				grew = false;
				rows.forEach((r) => { if (r.ParentId && moved.has(r.ParentId) && !moved.has(r.FolderId)) { moved.add(r.FolderId); grew = true; } });
			}
			await o.updateEntry({ FolderId: id }, { ParentId: par.FolderId });
			for (const m of moved) { await o.updateEntry({ FolderId: m }, { RootId: par.RootId }); }
			return { FolderId: id, ParentId: par.FolderId, Code: "" };
		}
		if (action.name === "newCabinet") {
			const oTpl = await base.getEntityInterface("CabinetTpl");
			const tpl = ((await oTpl.getAllEntries()) || []).find((t) => t.TplId === data.TplId && t.IsActiveEntity !== false);
			if (!tpl || !tpl.PublishedAt) { fail("167"); }
			const name = String(data.Name || "").trim();
			if (!name) { fail("168", "Ad"); }
			const oTx = await base.getEntityInterface("CabinetTplText");
			const tx = ((await oTx.getAllEntries()) || []).find((t) => t.TplId === tpl.TplId) || {};
			const id = newId();
			await addFolder(base, { FolderId: id, ParentId: null, RootId: id, TplId: tpl.TplId, TplName: tx.Text || tpl.Code, LvlSeq: 0,
				LvlName: "", Name: name, Meta: "{}", NoInherit: false, OrgId: null, SapMatch: false, DynAuth: false, DocCount: 0, Perms: 31 });
			return { FolderId: id };
		}
		if (action.name === "openChild") {
			const { f: par } = await need(base, data.ParentId, 2);
			const lv = await levels(base, par.TplId);
			// Sıra numaralarında boşluk olabilir: sonraki düzey, sırası üst klasörünkinden büyük ilk düzeydir.
			const lvl = lv.filter((l) => l.Seq > par.LvlSeq).sort((a, b) => a.Seq - b.Seq)[0];
			const maxSeq = lv.reduce((n, l) => Math.max(n, l.Seq), 0);
			const meta = parse(par.Meta);
			let name = String(data.Name || "").trim();
			let orgId = par.OrgId;
			if (lvl) {
				const input = parse(data.Meta);
				String(lvl.Meta || "").split(";").map((s) => s.trim()).filter(Boolean)
					.forEach((k) => { if (input[k] !== undefined) { meta[k] = String(input[k]).trim(); } });
				if (lvl.NamePattern) {
					name = lvl.NamePattern.replace(/\{([^{}]+)\}/g, (m, k) => {
						const v = String(meta[k.trim()] || "").trim();
						if (!v) { fail("168", k.trim()); }
						return v;
					});
				}
				if (lvl.DynAuth && meta["Sorumlu birim"]) {
					const oOrg = await base.getEntityInterface("Org");
					const org = ((await oOrg.getAllEntries()) || []).find((o) => o.Code === String(meta["Sorumlu birim"]).toUpperCase());
					if (org) { orgId = org.OrgId; }
				}
			}
			if (!name) { fail("168", "Ad"); }
			const row = { FolderId: newId(), ParentId: par.FolderId, RootId: par.RootId, TplId: par.TplId, TplName: par.TplName,
				LvlSeq: lvl ? lvl.Seq : par.LvlSeq + 1, LvlName: lvl ? lvl.LvlName : "", Name: name.slice(0, 80), Meta: JSON.stringify(meta),
				NoInherit: false, OrgId: orgId, SapMatch: !!(lvl && lvl.SapMatch), DynAuth: !!(lvl && lvl.DynAuth), DocCount: 0,
				Perms: par.Perms };
			await addFolder(base, row);
			let subs = [];
			try { subs = lvl && lvl.AutoSub ? JSON.parse(lvl.AutoSub) : []; } catch (e) { subs = []; }
			for (const s of subs) {
				await addFolder(base, Object.assign({}, row, { FolderId: newId(), ParentId: row.FolderId, LvlSeq: maxSeq + 1,
					LvlName: "", Name: s.name, SapMatch: false, DynAuth: false }));
			}
			return { FolderId: row.FolderId };
		}
		if (action.name === "grantFolder" || action.name === "revokeFolder") {
			await need(base, data.FolderId, 8);
			const oAcl = await base.getEntityInterface("CabFolderAcl");
			const key = { FolderId: data.FolderId, PrincipalKind: data.PrincipalKind, Principal: data.Principal,
				Effect: data.Effect || "A" };
			const has = ((await oAcl.getAllEntries()) || []).some((r) => Object.keys(key).every((k) => r[k] === key[k]));
			if (action.name === "revokeFolder") {
				if (has) { await oAcl.removeEntry(key); }
			} else if (!has) {
				let text = data.Principal;
				if (data.PrincipalKind === "U") {
					const u = ((await (await base.getEntityInterface("User")).getAllEntries()) || []).find((x) => x.Uname === data.Principal);
					text = u ? (u.FullName || u.Name || text) : text;
				}
				await oAcl.addEntry(Object.assign({ PrincipalText: text, Inherit: true }, key));
			}
			return { FolderId: data.FolderId };
		}
		if (action.name === "removeFolder") {
			const { o, rows } = await need(base, data.FolderId, 16);
			const oLink = await base.getEntityInterface("DocFolder");
			const docs = ((await oLink.getAllEntries()) || []).some((r) => r.FolderId === data.FolderId);
			if (docs || rows.some((r) => r.ParentId === data.FolderId)) { fail("041"); }
			await o.removeEntry({ FolderId: data.FolderId });
			return { FolderId: data.FolderId };
		}
		if (action.name === "setInherit") {
			const { o } = await need(base, data.FolderId, 8);
			await o.updateEntry({ FolderId: data.FolderId }, { NoInherit: data.Inherit === false });
			return { FolderId: data.FolderId };
		}
		return undefined;
	}
};
