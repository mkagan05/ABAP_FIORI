// zdh.main sahte belge ve kabinet verisi (ZUI_DH_MAIN, plan M7d Task 4 / Ruling 15). Değerler prototipten:
// ui/prototype/data.js D.docs (56 belge) ve ui/prototype/screens3.js D.cabinets (kabinet ağacı; ağaç kodu
// prototipten olduğu gibi çalıştırılır, belge dağılımı aynı kalsın). Üretilir; elle düzenlemeyin.
// merge-main-mock.mjs sonunda (types-mock'tan sonra) writeContent() çağrılır. buildContent() saf veri
// üretir; scripts/test/search-logic.test.mjs onu kullanır.
//
// Sahte SearchResult işleyicisi search-logic.mjs'deki filterDocs'u kaynağıyla içine alır (ZCL_DH_SEARCH
// süzgeçleri, koşullar, alt klasör, otomatik bağlantı). Folder statik eylemleri ZCL_DH_CAB_OPEN ve
// ZBP_R_DH_FOLDER (t16_admin.py FOLDER_CAB_IMPLS) gibi; DocType/fillFromSap ZCL_DH_SAP_FILL gibi.
import { readFileSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { dirname, join } from "node:path";
import vm from "node:vm";
import { filterDocs } from "./search-logic.mjs";

const UI = join(dirname(fileURLToPath(import.meta.url)), "..");
const OUT = join(UI, "zdh.main/webapp/localService/data");
const META = join(UI, "zdh.main/webapp/localService/metadata.xml");
const read = (name) => JSON.parse(readFileSync(join(OUT, `${name}.json`), "utf8"));
const write = (name, rows) => writeFileSync(join(OUT, `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
const hex = (n) => n.toString(16).padStart(12, "0");
const docId = (no) => `00000000-0000-0000-0009-${hex(no)}`;
const folderId = (n) => `00000000-0000-0000-000a-${hex(n)}`;
const FTYPE = { CHAR: "C", CUKY: "C", DATS: "D", CURR: "N", NUMC: "N" };
const DISP = { "Taslak": "D", "Akışta": "F", "Reddedildi": "J", "Arşivlendi": "A", "İmzalı": "A" };
const EXT = { PDF: ["pdf", "application/pdf"], TIFF: ["tif", "image/tiff"], DWG: ["dwg", "image/vnd.dwg"] };
const USERS = { U01: "DKARIMOV", U02: "ARAKHIMOVA", U03: "MAYDIN", U04: "EPETROVA", U05: "BTURSUNOV", U06: "NSAIDOVA",
	U07: "SIVANOV", U08: "ZKOC", U09: "JERGASHEV", U10: "OSMIRNOVA", U11: "SALIYEV", U12: "MYUSUPOVA" };
// Kabinet rol izinleri (V 1, C 2, U 4, A 8, X 16), prototip "Klasör yetkileri" kartından: Hukuk birimi yerine
// Belge sorumlusu, Birim yöneticisi "Görüntüle, Belge ekle", Denetçi "Görüntüle".
const CAB_ROLES = { "Sözleşmeler": [["R04", 15], ["R03", 5], ["R07", 1]], "Personel dosyaları": [["R08", 31], ["R07", 1]],
	"Projeler": [["R04", 7]], "Gelen-giden evrak": [["R04", 7], ["R03", 1]] };

function prototype() {
	const ctx = { window: {} };
	vm.createContext(ctx);
	vm.runInContext(readFileSync(join(UI, "prototype/data.js"), "utf8"), ctx);
	const D = ctx.window.DHDATA;
	const s3 = readFileSync(join(UI, "prototype/screens3.js"), "utf8");
	const code = s3.slice(s3.indexOf("var nid = 0;"), s3.indexOf("function walk("));
	const unit = (id) => D.units.find((u) => u.id === id);
	const DH = {
		fmt: (v) => Number(v).toLocaleString("tr-TR", { maximumFractionDigits: 0 }),
		orgPath: (id) => D.sectors.find((s) => s.id === unit(id).sector).name + " / " + unit(id).name
	};
	vm.createContext(Object.assign(ctx, { D, DH }));
	vm.runInContext(code, ctx);
	return { D, DH };
}

export function buildContent() {
	const { D, DH } = prototype();
	const org = read("Org");
	const orgName = read("OrgName");
	const orgOf = (code) => org.find((o) => o.Code === code) || {};
	const text = (id) => (orgName.find((o) => o.OrgId === id) || {}).Text || "";
	const types = Object.fromEntries(D.doctypes.map((t) => [t.id, t]));
	const repoName = Object.fromEntries(D.repos.map((r) => [r.id, r.name]));
	const iso = (dmy, h) => dmy.split(".").reverse().join("-") + `T${h || "09:00"}:00.0000000Z`;

	// ------------------------------------------------------------ kabinet ağacı
	const tpls = read("CabinetTpl");
	const tplText = read("CabinetTplText");
	const levels = read("CabinetLevel").filter((l) => l.IsActiveEntity !== false)
		.map((l) => ({ TplId: l.TplId, Seq: l.Seq, LvlName: l.LvlName, Meta: l.Meta, SapMatch: !!l.SapMatch, DynAuth: !!l.DynAuth,
			NamePattern: l.NamePattern, AutoSub: l.AutoSub }));
	const tplByName = (name) => {
		const t = tplText.find((x) => x.Text === name);
		return t ? tpls.find((x) => x.TplId === t.TplId) : null;
	};
	const pathToCode = Object.fromEntries(D.units.map((u) => [DH.orgPath(u.id), u.id]));
	const folders = [];
	const folderDocs = [];
	const ctrNo = {};
	let n = 0;
	function walk(node, parent, root, tpl, depth) {
		const id = folderId(++n);
		const meta = Object.assign({}, node.meta);
		const lvl = tpl && levels.find((l) => l.TplId === tpl.TplId && l.Seq === depth);
		let orgId = parent ? parent.OrgId : null;
		if (meta["Sorumlu birim"]) {
			// Sunucu kuralı (ZCL_DH_CAB_OPEN): "Sorumlu birim" ZDH_ORG.CODE taşır; ekran yolu gösterir.
			meta["Sorumlu birim"] = pathToCode[meta["Sorumlu birim"]] || meta["Sorumlu birim"];
			orgId = orgOf(meta["Sorumlu birim"]).OrgId || orgId;
		}
		const row = { FolderId: id, ParentId: parent ? parent.FolderId : null, RootId: root || id, TplId: tpl ? tpl.TplId : null,
			TplName: tpl ? (tplText.find((x) => x.TplId === tpl.TplId) || {}).Text : "", LvlSeq: depth,
			LvlName: lvl ? lvl.LvlName : "", Name: node.name, Meta: depth ? JSON.stringify(meta) : "{}", NoInherit: false,
			OrgId: orgId, SapMatch: !!(lvl && lvl.SapMatch), DynAuth: !!(lvl && lvl.DynAuth), DocCount: node.docs.length,
			Perms: 31 };
		folders.push(row);
		node.docs.forEach((d) => folderDocs.push({ DocId: docId(Number(d.slice(-4))), FolderId: id, FolderText: node.name }));
		if (parent && parent.SapMatch && node.name === "Faturalar") {
			// Prototip aynı faturayı birden çok sözleşmeye koyar; indekste tek değer olur: ilk sözleşme.
			node.docs.forEach((d) => { ctrNo[d] = ctrNo[d] || JSON.parse(parent.Meta)["Sözleşme no"]; });
		}
		node.kids.forEach((k) => walk(k, row, root || id, tpl, depth + 1));
	}
	D.cabinets.forEach((c) => walk(c, null, null, tplByName(c.meta["Şablon"]), 0));

	// ------------------------------------------------------------ belgeler
	const docs = [];
	const documents = [];
	const index = [];
	const versions = [];
	const objects = [];
	for (const d of D.docs) {
		const t = types[d.type];
		const id = docId(d.no);
		const u = orgOf(d.unit);
		const sector = orgOf(d.unit.split("-")[0]);
		const owner = USERS[d.owner] || "ARAKHIMOVA";
		const [ext, mime] = EXT[d.fmt];
		const size = Math.round(d.size * 1048576);
		const at = iso(d.date);
		const idx = t.fields.filter((f) => d.idx[f.name] !== undefined).map((f) => ({ DocId: id, Fieldname: f.tech,
			FieldText: f.name, Doctype: d.type, ValueC: String(d.idx[f.name]), Ftype: FTYPE[f.type] || "C" }));
		// Sözleşme klasörünün Faturalar'ındaki faturalar sözleşme numarasını indekste taşır (otomatik bağlantı, Ruling 10).
		if (ctrNo[d.id]) {
			idx.push({ DocId: id, Fieldname: "ZZ_CTRNO", FieldText: "Sözleşme no", Doctype: d.type, ValueC: ctrNo[d.id], Ftype: "C" });
		}
		const status = d.status === "Taslak" ? "D" : "A";
		// M8: ilk prototip belgesi hukuki kilit altında (gezgin çipi ve 172 denetimi için).
		const hold = d === D.docs[0];
		docs.push({ DocId: id, DocType: d.type, DocTypeText: t.name, Title: d.title, OrgId: u.OrgId, OrgText: text(u.OrgId),
			FolderId: null, CurVer: d.ver, ChangedAt: at, Status: status, IndexFilter: "", CreatedAt: at, RepoId: t.repo,
			SapObj: t.obj, ObjKey: d.objKey, SectorId: sector.OrgId, OrgPath: DH.orgPath(d.unit), FileFormat: d.fmt,
			FileSize: size, DispStatus: DISP[d.status], Source: "S", FolderText: "", Hold: hold,
			Index: idx.map(({ Fieldname, FieldText, ValueC, Ftype }) => ({ Fieldname, FieldText, ValueC, Ftype })) });
		documents.push({ DocId: id, Doctype: d.type, DocTypeText: t.name, Title: d.title, OrgId: u.OrgId, OrgText: text(u.OrgId),
			ConfLevel: d.type === "ZHR_PER" ? "3" : "1", Status: status, CurVer: d.ver, CreatedBy: owner, CreatedAt: at,
			ChangedBy: owner, ChangedAt: at, LocalLastChanged: at, TrashedAt: null, WfId: t.flow || "", CheckedOutBy: "",
			CheckedOutByName: "", CheckedOutAt: null, CheckedOutByMe: false, FinalLock: false, Hold: hold,
			HoldReason: hold ? "Dava 2026/07 · Toshkent İktisat Mahkemesi" : "", HoldBy: hold ? "ARAKHIMOVA" : "",
			HoldByName: hold ? "Aziza Rakhimova" : "", HoldAt: hold ? at : null });
		idx.forEach(({ Ftype, ...r }) => index.push(r));
		for (let v = 1; v <= d.ver; v++) {
			versions.push({ DocId: id, VerNo: v, FileName: `${d.id.toLowerCase()}${v > 1 ? "-v" + v : ""}.${ext}`, Mime: mime,
				FileSize: v === d.ver ? size : Math.round(size * 0.9), Sha256: (d.arcId + d.arcId).slice(0, 64).toLowerCase(),
				RepoId: t.repo, DupReason: "", UploadedBy: owner, UploadedAt: iso(d.date, `0${8 + v}:00`.slice(-5)),
				VerLabel: `v${v}.0`, IsInterim: false, IsLocked: false, Note: "" });
		}
		objects.push({ DocId: id, BoType: t.obj, BoKey: d.objKey });
	}
	const folderAcl = [];
	const acl = (name, kind, principal, effect, ptext) => {
		const f = folders.find((x) => x.Name === name);
		folderAcl.push({ FolderId: f.FolderId, PrincipalKind: kind, Principal: principal, Effect: effect, PrincipalText: ptext,
			Inherit: true });
	};
	acl("SZL-2026-0141 · Toshkent Energo Servis", "U", "EPETROVA", "A", "Elena Petrova");
	acl("Bordro (gizli)", "R", "R06", "D", "Okuyucu");
	const roleName = Object.fromEntries(read("RoleName").map((r) => [r.RoleId, r.Text]));
	const roleId = Object.fromEntries(read("Role").map((r) => [r.Code, r.RoleId]));
	const rolePerm = folders.filter((f) => !f.ParentId).flatMap((f) => (CAB_ROLES[f.Name] || [])
		.map(([code, bits]) => ({ RootId: f.FolderId, RoleId: roleId[code], RoleText: roleName[roleId[code]], Bits: bits })));
	return { docs, documents, index, versions, objects, folders, folderDocs, levels, folderAcl, rolePerm, repoName };
}

// ---------------------------------------------------------------- $metadata yaması
const NS = "com.sap.gateway.srvd.zui_dh_main.v0001";
const prop = (name, type, extra) => `<Property Name="${name}" Type="${type}"${extra || ""}/>`;
const STR = (n) => `Edm.String" MaxLength="${n}`;
function patchMetadata() {
	let x = readFileSync(META, "utf8");
	const add = (type, props) => {
		const re = new RegExp(`(<EntityType Name="${type}">[\\s\\S]*?)(</EntityType>)`);
		x = x.replace(re, (m, a, b) => a + props.filter((p) => a.indexOf(`Name="${/Name="(\w+)"/.exec(p)[1]}"`) < 0).join("") + b);
	};
	add("SearchResultType", [prop("CreatedAt", "Edm.DateTimeOffset", ' Precision="7"'), prop("RepoId", STR(10)),
		prop("SapObj", STR(10)), prop("ObjKey", STR(70)), prop("SectorId", "Edm.Guid"), prop("OrgPath", STR(162)),
		prop("FileFormat", STR(10)), prop("FileSize", "Edm.Int64"), prop("DispStatus", STR(1)), prop("Source", STR(1)),
		prop("FolderText", STR(80))]);
	// Belge yükle derin oluşturması (_Folders, _Objects; arka uçtaki ZC_DH_Document gibi).
	const nav = (name, type, extra) => `<NavigationProperty Name="${name}" Type="${type}"${extra}`;
	add("DocumentType", [nav("_Folders", `Collection(${NS}.DocFolderType)`, ' Partner="_Document"/>'),
		nav("_Objects", `Collection(${NS}.DocObjectType)`, ' Partner="_Document"/>')]);
	for (const [child, partner] of [["DocFolder", "_Folders"], ["DocObject", "_Objects"]]) {
		add(child + "Type", [nav("_Document", `${NS}.DocumentType`, ` Nullable="false" Partner="${partner}">` +
			'<ReferentialConstraint Property="DocId" ReferencedProperty="DocId"/></NavigationProperty>')]);
		x = x.replace(`<EntitySet Name="${child}" EntityType="SAP__self.${child}Type"/>`,
			`<EntitySet Name="${child}" EntityType="SAP__self.${child}Type"><NavigationPropertyBinding Path="_Document" Target="Document"/></EntitySet>`);
	}
	if (x.indexOf('<NavigationPropertyBinding Path="_Folders"') < 0) {
		x = x.replace('<NavigationPropertyBinding Path="_Index" Target="DocIndex"/>',
			'<NavigationPropertyBinding Path="_Index" Target="DocIndex"/><NavigationPropertyBinding Path="_Folders" Target="DocFolder"/>' +
			'<NavigationPropertyBinding Path="_Objects" Target="DocObject"/>');
	}
	const ops = [
		["newCabinet", "Folder", [["TplId", "Edm.Guid"], ["Name", STR(80)]]],
		["openChild", "Folder", [["ParentId", "Edm.Guid"], ["Meta", STR(1333)], ["Name", STR(80)]]],
		["grantFolder", "Folder", [["FolderId", "Edm.Guid"], ["PrincipalKind", STR(1)], ["Principal", STR(40)], ["Effect", STR(1)]]],
		["revokeFolder", "Folder", [["FolderId", "Edm.Guid"], ["PrincipalKind", STR(1)], ["Principal", STR(40)], ["Effect", STR(1)]]],
		["removeFolder", "Folder", [["FolderId", "Edm.Guid"]]],
		["setInherit", "Folder", [["FolderId", "Edm.Guid"], ["Inherit", "Edm.Boolean"]]]
	];
	let more = "";
	if (x.indexOf('ComplexType Name="ZA_DH_FolderRefType"') < 0) {
		more += `<ComplexType Name="ZA_DH_FolderRefType">${prop("FolderId", "Edm.Guid")}</ComplexType>\n`;
		more += `<ComplexType Name="ZA_DH_IndexValueType">${prop("Fieldname", STR(30))}${prop("ValueC", STR(255))}</ComplexType>\n`;
	}
	for (const [name, set, params] of ops) {
		if (x.indexOf(`<Action Name="${name}"`) >= 0) { continue; }
		more += `<Action Name="${name}" IsBound="true"><Parameter Name="_it" Type="Collection(${NS}.${set}Type)" Nullable="false"/>` +
			params.map(([p, t]) => `<Parameter Name="${p}" Type="${t}"/>`).join("") +
			`<ReturnType Type="${NS}.ZA_DH_FolderRefType"/></Action>\n`;
	}
	if (x.indexOf('<Action Name="move"') < 0) {
		// ZR_DH_FOLDER "move" (yönetici; Kabinetler "Taşı"): örneğe bağlı, parametre ZA_DH_MoveFolder.
		more += `<Action Name="move" IsBound="true"><Parameter Name="_it" Type="${NS}.FolderType" Nullable="false"/>` +
			`<Parameter Name="NewParent" Type="Edm.Guid"/><ReturnType Type="${NS}.FolderType"/></Action>\n`;
	}
	if (x.indexOf('<Function Name="fillFromSap"') < 0) {
		more += `<Function Name="fillFromSap" IsBound="true"><Parameter Name="_it" Type="Collection(${NS}.DocTypeType)" Nullable="false"/>` +
			`<Parameter Name="Doctype" Type="${STR(20)}"/><Parameter Name="ObjKey" Type="${STR(70)}"/>` +
			`<ReturnType Type="Collection(${NS}.ZA_DH_IndexValueType)" Nullable="false"/></Function>\n`;
	}
	x = x.replace('<EntityContainer Name="Container">', more + '<EntityContainer Name="Container">');
	writeFileSync(META, x);
}

// ---------------------------------------------------------------- işleyiciler
const HEAD = "// Üretildi: ui/scripts/content-mock.mjs. Yalnız yerel test.\n\"use strict\";\n";
const SEARCH_JS = HEAD + `// Süzgeç ve koşullar ZCL_DH_SEARCH gibi (kaynak: ui/scripts/search-logic.mjs). Sahte kullanıcı yönetici: hepsini görür.
const A = require("./_auth");
${filterDocs.toString()}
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
		if (rawIndex) { q.IndexFilter = rawIndex.replace(/\\u2033/g, "\\""); }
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
`;
const FOLDER_JS = HEAD + `// Kabinet eylemleri (statik): ZCL_DH_CAB_OPEN ve ZBP_R_DH_FOLDER gibi; izin bitleri CabFolder.Perms (V 1, C 2, U 4, A 8, X 16).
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
					name = lvl.NamePattern.replace(/\\{([^{}]+)\\}/g, (m, k) => {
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
`;

export function writeContent() {
	const C = buildContent();
	const ids = new Set(C.docs.map((d) => d.DocId));
	const keep = (name) => read(name).filter((r) => !ids.has(r.DocId));
	const DEF = { CreatedAt: null, RepoId: "CS", SapObj: "", ObjKey: "", SectorId: null, OrgPath: "", FileFormat: "PDF",
		FileSize: 0, DispStatus: "A", Source: "H", FolderText: "", Hold: false };
	write("SearchResult", keep("SearchResult").map((r) => Object.assign({}, DEF, { CreatedAt: r.ChangedAt }, r))
		.concat(C.docs.map(({ Index, ...r }) => r)));
	write("Document", keep("Document").concat(C.documents));
	write("DocIndex", keep("DocIndex").concat(C.index));
	write("DocVersion", keep("DocVersion").concat(C.versions));
	write("DocObject", C.objects);
	const fids = new Set(C.folders.map((f) => f.FolderId));
	write("DocFolder", read("DocFolder").filter((r) => !fids.has(r.FolderId)).concat(C.folderDocs));
	write("CabFolder", C.folders);
	write("CabFolderAcl", C.folderAcl);
	write("CabRolePerm", C.rolePerm);
	// ZCL_DH_Q_CABFOLDER gibi: yetki satırları yalnız FolderId / RootId süzgeciyle verilir (süzgeçsiz boş).
	for (const [name, key] of [["CabFolderAcl", "FolderId"], ["CabRolePerm", "RootId"]]) {
		writeFileSync(join(OUT, `${name}.js`), `// Üretildi: ui/scripts/content-mock.mjs. Yalnız yerel test.
"use strict";
function has(n, name, seen) {
	if (!n || typeof n !== "object" || seen.has(n)) { return false; }
	seen.add(n);
	if (n.identifier === name) { return true; }
	return Object.values(n).some((v) => has(v, name, seen));
}
module.exports = {
	getInitialDataSet: () => require("./${name}.json"),
	async getAllEntries(req) {
		const rows = await this.base.getAllEntries(req);
		// İstek yoksa sahte sunucunun kendi iç okuması (grant/revoke): hepsi.
		return !req || has(req.filterDefinition, "${key}", new Set()) ? rows : [];
	}
};
`);
	}
	write("Folder", read("Folder").filter((r) => !fids.has(r.FolderId))
		.concat(C.folders.map((f) => ({ FolderId: f.FolderId, ParentId: f.ParentId, TplId: f.TplId, OrgId: f.OrgId,
			Code: f.Name.slice(0, 20) }))));
	write("FolderName", read("FolderName").filter((r) => !fids.has(r.FolderId))
		.concat(C.folders.map((f) => ({ FolderId: f.FolderId, Text: f.Name }))));
	const vn = read("ValueListText").filter((r) => r.IsActiveEntity !== false);
	write("ValueName", vn.map((r) => ({ Vlist: r.Vlist, ValCode: r.ValCode, Text: r.Text })));
	writeFileSync(join(OUT, "SearchResult.js"), SEARCH_JS);
	writeFileSync(join(OUT, "Folder.js"), FOLDER_JS);
	patchMetadata();
	console.log(`content-mock: ${C.docs.length} belge, ${C.folders.length} klasör, ${C.folderDocs.length} klasör bağlantısı`);
}
