// zdh.main sahte yetki verisi (ZUI_DH_MAIN): organizasyon, kişiler, roller, izinler, alan kuralları ve
// EffAuth / AuthStep hesapları. Değerler prototip data.js ve screens2.js'ten (docs/prototip-envanteri.md: org,
// roles, users, effective; D.sectors, D.units, D.users, D.roles, D.actions). Üretilir; elle düzenlemeyin.
// merge-main-mock.mjs sonunda çalışır (veri klasörünü o yeniden kurar). Tek başına: node scripts/auth-mock.mjs
//
// Kurallar ZCL_DH_AUTH ile aynı (plan M7a Ruling 3–6); hesap _auth.js'te, iki özel varlık onu kullanır.
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
const OUT = "zdh.main/webapp/localService/data";
const ZERO = "00000000-0000-0000-0000-000000000000";
const ACTIVE = { IsActiveEntity: true, HasActiveEntity: false, HasDraftEntity: false };
const hex = (n, w = 12) => n.toString(16).padStart(w, "0");
const gid = (grp, n) => `00000000-0000-0000-00${grp}-${hex(n)}`;

// ---------------------------------------------------------------- prototip
const SECTORS = [["EN", "Enerji", "2000", "U03"], ["IN", "İnşaat", "3000", "U05"], ["TX", "Tekstil", "4000", "U08"],
	["LG", "Lojistik", "5000", "U09"], ["HQ", "Merkez", "1000", "U07"]];
const UNITS = [["EN-MH", "EN", "Muhasebe", "EN1100", "U03"], ["EN-SA", "EN", "Satınalma", "EN1200", "U04"],
	["EN-HK", "EN", "Hukuk", "EN1300", "U08"], ["IN-SL", "IN", "Satış", "IN2100", "U05"],
	["IN-IK", "IN", "İnsan kaynakları", "IN2200", "U06"], ["IN-PR", "IN", "Proje ve teknik", "IN2300", "U05"],
	["TX-MH", "TX", "Muhasebe", "TX3100", "U11"], ["TX-HK", "TX", "Hukuk", "TX3200", "U08"],
	["LG-SA", "LG", "Satınalma", "LG4100", "U09"], ["LG-IK", "LG", "İnsan kaynakları", "LG4200", "U12"],
	["HQ-FN", "HQ", "Finans", "HQ0100", "U07"], ["HQ-BT", "HQ", "Bilgi teknolojileri", "HQ0200", "U01"],
	["HQ-DN", "HQ", "İç denetim", "HQ0300", "U10"]];
const USERS = [
	["U01", "Dilshod Karimov", "DKARIMOV", "HQ-BT", "BT müdürü", [["R01", "A"]], "2026-12-03", "uz"],
	["U02", "Aziza Rakhimova", "ARAKHIMOVA", "EN-MH", "Muhasebe uzmanı", [["R04", "O"], ["R05", "S"]], "2026-12-03", "uz"],
	["U03", "Murat Aydın", "MAYDIN", "EN-MH", "Muhasebe müdürü", [["R03", "O"], ["R05", "S"]], "2026-12-03", "tr"],
	["U04", "Elena Petrova", "EPETROVA", "EN-SA", "Satınalma şefi", [["R04", "O"]], "2026-12-02", "ru"],
	["U05", "Bekzod Tursunov", "BTURSUNOV", "IN-SL", "Satış müdürü", [["R03", "O"], ["R04", "O"]], "2026-12-03", "uz"],
	["U06", "Nilufar Saidova", "NSAIDOVA", "IN-IK", "İK uzmanı", [["R04", "O"], ["R08", "S"]], "2026-12-02", "uz"],
	["U07", "Sergey Ivanov", "SIVANOV", "HQ-FN", "Finans direktörü", [["R03", "A"], ["R05", "A"]], "2026-12-03", "ru"],
	["U08", "Zeynep Koç", "ZKOC", "TX-HK", "Hukuk müşaviri", [["R03", "O"], ["R04", "B"]], "2026-12-01", "tr"],
	["U09", "Jasur Ergashev", "JERGASHEV", "LG-SA", "Satınalma uzmanı", [["R06", "S"]], "2026-11-28", "uz"],
	["U10", "Olga Smirnova", "OSMIRNOVA", "HQ-DN", "İç denetçi", [["R07", "A"]], "2026-12-03", "ru"],
	["U11", "Sardor Aliyev", "SALIYEV", "TX-MH", "Muhasebe uzmanı", [["R04", "O"]], "2026-11-14", "uz"],
	["U12", "Malika Yusupova", "MYUSUPOVA", "LG-IK", "Süreç analisti", [["R02", "A"], ["R09", "A"]], "2026-12-03", "uz"]
];
const LOCKED = { SALIYEV: "Görev değişikliği; İK talebi" };
const ROLES = [
	["R01", "Sistem yöneticisi", "Tüm yapılandırma, yetki ve depolar", { "*": "VDUEXPSFG" }, { admin: 1 }],
	["R02", "Arşiv yöneticisi", "Depolar, belge türleri, indeks tanımları, saklama kuralları", { "*": "VDUEXP" }, { admin: 1 }],
	["R03", "Birim yöneticisi", "Kendi biriminin belgelerini görür, akışlarda onay verir",
		{ ZFI_INV: "VDPSFG", ZFI_PAY: "VDPSFG", ZSD_CTR: "VDPSFG", ZMM_PO: "VDPSF", ZLG_CTR: "VDPSFG", ZDM_DRW: "VDP" }, {}],
	["R04", "Belge sorumlusu", "Belge yükler, indeksler, akış başlatır",
		{ ZFI_INV: "VDUEPF", ZFI_PAY: "VDUEPF", ZSD_CTR: "VDUEPF", ZMM_PO: "VDUEPF", ZLG_CTR: "VDUEF", ZDM_DRW: "VDUE" }, {}],
	["R05", "Finans onaycısı", "Fatura ve ödeme belgelerinde onay ve imza", { ZFI_INV: "VDPFG", ZFI_PAY: "VDPFG" }, {}],
	["R06", "Okuyucu", "Yalnız görüntüleme", { ZFI_INV: "V", ZSD_CTR: "V", ZMM_PO: "V", ZDM_DRW: "V" }, {}],
	["R07", "Denetçi", "Tüm belgeleri ve denetim günlüğünü salt okunur görür", { "*": "VDP" }, { audit: 1 }],
	["R08", "İK belge sorumlusu", "Personel özlük belgeleri; hassas alanlar görünür", { ZHR_PER: "VDUEPF" }, { sensitive: 1 }],
	["R09", "Akış tasarımcısı", "BPM akışlarını tasarlar, test eder ve yayınlar", {}, { designer: 1 }]
];
// Sahte gezgin türleri prototip türlerinin karşılığı: aynı izinleri alır (sahte veri kararı).
const ALIAS = { ZFI_INV: "INVOICE", ZSD_CTR: "CONTRACT" };
const DOCTYPES = [["ZFI_INV", "Gelen fatura", "Z1"], ["ZFI_PAY", "Ödeme belgesi", "Z1"], ["ZSD_CTR", "Satış sözleşmesi", "Z2"],
	["ZMM_PO", "Satınalma siparişi eki", "Z3"], ["ZHR_PER", "Personel özlük belgesi", "Z4"],
	["ZLG_CTR", "Hukuki sözleşme", "Z5"], ["ZDM_DRW", "Teknik çizim", "DM"]];
// Prototip harfi → DocHub eylemi (Ruling 1)
const LETTER = { V: "RD", D: "DW", U: "UP", E: "CH", X: "DL", P: "PR", S: "SH", F: "WF", G: "SG" };
// Alan kısıtları (screens2.js "fields" sekmesi): hassas olmayan R04 ve R06'ya.
const FIELD_RULES = [["ZHR_PER", "ZZ_SAL", "H"], ["ZHR_PER", "PERNR", "M"], ["ZFI_INV", "WRBTR", "R"], ["ZLG_CTR", "ZZ_PARTY", "R"]];

// ---------------------------------------------------------------- kimlikler
const ORG_ID = {};
SECTORS.forEach(([id], i) => { ORG_ID[id] = gid("07", 0x10 + i); });
// EN-MH, eski sahte veride "Muhasebe" (a1) birimi: klasör ve belge verisi ona bağlı kalsın.
UNITS.forEach(([id], i) => { ORG_ID[id] = id === "EN-MH" ? "00000000-0000-0000-0000-0000000000a1" : gid("07", 0x20 + i); });
const ROLE_ID = {};
ROLES.forEach(([id], i) => { ROLE_ID[id] = `00000000-0000-0000-0000-0000000000b${i + 1}`; });
const UNAME = Object.fromEntries(USERS.map((u) => [u[0], u[2]]));

// ---------------------------------------------------------------- satırlar
const rows = {};
rows.Org = [
	...SECTORS.map(([id, , code, head]) => ({ OrgId: ORG_ID[id], ParentId: null, Code: id, Kind: "S", Manager: UNAME[head],
		CostCenter: "", CompCode: code, ...ACTIVE })),
	...UNITS.map(([id, sec, , cc, mgr]) => ({ OrgId: ORG_ID[id], ParentId: ORG_ID[sec], Code: id, Kind: "U",
		Manager: UNAME[mgr], CostCenter: cc, CompCode: SECTORS.find((s) => s[0] === sec)[2], ...ACTIVE }))
];
const orgName = Object.fromEntries([...SECTORS.map((s) => [s[0], s[1]]), ...UNITS.map((u) => [u[0], u[2]])]);
rows.OrgText = Object.keys(ORG_ID).flatMap((id) => ["tr", "en"].map((lang) => ({ OrgId: ORG_ID[id], Lang: lang,
	Text: orgName[id], ...ACTIVE })));
rows.OrgName = Object.keys(ORG_ID).map((id) => ({ OrgId: ORG_ID[id], Text: orgName[id] }));
rows.User = USERS.map(([, name, sap, unit, title, , last, lang]) => ({ Uname: sap, OrgId: ORG_ID[unit], Title: title,
	Name: name, LastLogon: last, Lang: lang, Locked: !!LOCKED[sap], LockReason: LOCKED[sap] || "", ...ACTIVE }));
rows.UserLock = Object.entries(LOCKED).map(([u, r]) => ({ Uname: u, LockedBy: "DKARIMOV",
	LockedAt: "2026-11-14T10:40:00.0000000Z", Reason: r, ...ACTIVE }));
rows.Role = ROLES.map(([id]) => ({ RoleId: ROLE_ID[id], Code: id, ...ACTIVE }));
rows.RoleText = ROLES.flatMap(([id, name, desc]) => ["tr", "en"].map((lang) => ({ RoleId: ROLE_ID[id], Lang: lang,
	Text: name, Descr: desc, ...ACTIVE })));
rows.RoleName = ROLES.map(([id, name]) => ({ RoleId: ROLE_ID[id], Text: name }));
rows.RolePerm = ROLES.flatMap(([id, , , perms]) => Object.entries(perms).flatMap(([dt, letters]) =>
	[dt, ALIAS[dt]].filter(Boolean).flatMap((d) => letters.split("").map((l) => ({ RoleId: ROLE_ID[id], Doctype: d,
		Action: LETTER[l], ...ACTIVE })))));
// Uygulama, paylaşım ve evrak izinleri (screens2.js "app", "share", "cab" sekmeleri). Kabinet izni M7d'de.
rows.RoleApp = ROLES.flatMap(([id, , , , f]) => {
	const admin = !!f.admin;
	const app = { DTYPE: admin, REPO: admin, FLOW: f.designer || id === "R01", ROLE: id === "R01", ORG: id === "R01",
		AUDIT: f.audit || id === "R01", RPT: admin || f.audit, BULK: admin || f.audit, HOLD: id === "R01" || id === "R02" };
	const lvl = admin ? 3 : id === "R03" || id === "R05" ? 2 : id === "R04" || id === "R08" ? 1 : 0;
	const share = { INT: lvl >= 1, EXT: lvl >= 2, LINK: lvl >= 1, NOPW: lvl >= 3, DL: lvl >= 2, FOLDER: lvl >= 2,
		REVOKE: lvl >= 3 };
	const ev = { R01: "IOHGXA", R02: "A", R03: "HG", R07: "A" }[id] || "";
	const out = [];
	const add = (area, code, value) => out.push({ RoleId: ROLE_ID[id], Area: area, Code: code, Value: value, ...ACTIVE });
	Object.entries(app).filter(([, on]) => on).forEach(([c]) => add("APP", c, 1));
	Object.entries(share).filter(([, on]) => on).forEach(([c]) => add("SHARE", c, 1));
	add("SHARE", "MAXDAYS", lvl >= 3 ? 30 : 7);
	add("SHARE", "MAXCONF", lvl >= 3 ? 2 : 1);
	ev.split("").filter(Boolean).forEach((c) => add("REG", c, 1));
	return out;
});
rows.FieldRule = ["R04", "R06"].flatMap((id) => FIELD_RULES.map(([dt, fld, rule]) => ({ RoleId: ROLE_ID[id], Doctype: dt,
	Fieldname: fld, RuleCode: rule, ...ACTIVE })));
const CONF = { R01: 3, R02: 3, R07: 3, R08: 3 };
rows.UserRole = [
	// Eski sahte atama (gezgin ve yönetim yolculuğunun kullanıcısı) korunur.
	{ Uname: "KAGAN", RoleId: ROLE_ID.R01, OrgId: ZERO, InclSub: true, ConfLevel: "3", Scope: "A", ValidFrom: null,
		ValidTo: null, ...ACTIVE },
	...USERS.flatMap(([, , sap, unit, , roles]) => roles.map(([rid, scope]) => ({ Uname: sap, RoleId: ROLE_ID[rid],
		OrgId: scope === "B" ? ORG_ID[unit] : ZERO, InclSub: scope === "B", ConfLevel: String(CONF[rid] || 2), Scope: scope,
		ValidFrom: "2026-01-01", ValidTo: "2027-12-31", ...ACTIVE })))
];

// Prototip belge türleri gezginin türlerine eklenir (yetki ekranlarının satırları).
const read = (n) => JSON.parse(readFileSync(join(OUT, `${n}.json`), "utf8"));
const merge = (name, extra, key) => {
	const have = read(name);
	rows[name] = have.concat(extra.filter((e) => !have.some((h) => key.every((k) => h[k] === e[k]))));
};
merge("DocType", DOCTYPES.map(([id, , repo]) => ({ Doctype: id, RepoId: repo, RetentionMonths: 120, Kvkk: id === "ZHR_PER",
	ConfDefault: "1", VersionMode: "KEEP", Active: true, ...ACTIVE })), ["Doctype"]);
merge("DocTypeText", DOCTYPES.map(([id, name]) => ({ Doctype: id, Lang: "en", Text: name, ...ACTIVE })), ["Doctype", "Lang"]);
merge("DocTypeName", DOCTYPES.map(([id, name]) => ({ Doctype: id, Text: name })), ["Doctype"]);

for (const [name, list] of Object.entries(rows)) {
	writeFileSync(join(OUT, `${name}.json`), JSON.stringify(list, null, 1) + "\n");
}

// ---------------------------------------------------------------- hesap (ZCL_DH_AUTH karşılığı)
const AUTH = `// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test. ZCL_DH_AUTH kurallarının JS karşılığı.
"use strict";
const TODAY = "2026-12-04";
const ACTIONS = ["RD", "DW", "UP", "CH", "DL", "PR", "SH", "WF", "SG"];
const active = (a) => a.filter((r) => r.IsActiveEntity !== false);
async function all(base, name) {
	return active(await (await base.getEntityInterface(name)).getAllEntries());
}
/** Süzgeçteki ad eq 'değer' karşılaştırmasının değeri (iç içe and dahil). */
function filterValue(req, name) {
	let found;
	(function walk(n) {
		if (!n || typeof n !== "object" || found !== undefined) { return; }
		if (n.identifier === name && n.literal !== undefined) {
			found = String(n.literal).replace(/^'(.*)'$/, "$1").replace(/''/g, "'");
			return;
		}
		Object.values(n).forEach(walk);
	})(req && req.filterDefinition);
	return found;
}
async function load(base) {
	const [orgs, users, locks, assigns, perms, rules, types, docs] = await Promise.all(["Org", "User", "UserLock",
		"UserRole", "RolePerm", "FieldRule", "DocType", "Document"].map((n) => all(base, n).catch(() => [])));
	return { orgs, users, locks, assigns, perms, rules, types, docs };
}
const valid = (a) => (!a.ValidFrom || a.ValidFrom <= TODAY) && (!a.ValidTo || a.ValidTo >= TODAY);
function subtree(d, root) {
	const out = [root];
	for (let i = 0; i < out.length; i++) {
		d.orgs.filter((o) => o.ParentId === out[i]).forEach((o) => out.push(o.OrgId));
	}
	return out;
}
/** Kapsam görünümü (ZI_DH_RoleCover): atamanın kapsadığı birimler. */
function cover(d, a, home) {
	const scope = a.Scope || "B";
	if (scope === "A") { return d.orgs.map((o) => o.OrgId); }
	if (scope === "B") { return a.InclSub ? subtree(d, a.OrgId) : [a.OrgId]; }
	if (!home) { return []; }
	if (scope === "O") { return subtree(d, home); }
	const unit = d.orgs.find((o) => o.OrgId === home);
	return unit && unit.ParentId ? subtree(d, unit.ParentId) : [];
}
const hasPerm = (d, role, doctype, action) =>
	d.perms.some((p) => p.RoleId === role && p.Action === action && (p.Doctype === doctype || p.Doctype === "*"));
function fieldRules(d, roles, doctype) {
	const fields = [...new Set(d.rules.filter((r) => roles.includes(r.RoleId) && (r.Doctype === doctype || r.Doctype === "*"))
		.map((r) => r.Fieldname))].sort();
	return fields.map((f) => {
		const own = roles.map((role) => d.rules.filter((r) => r.RoleId === role && r.Fieldname === f &&
			(r.Doctype === doctype || r.Doctype === "*")).map((r) => r.RuleCode));
		if (own.some((x) => !x.length)) { return ""; }
		const flat = own.flat();
		const rule = ["R", "M", "H"].find((x) => flat.includes(x));
		return rule ? f + "=" + rule : "";
	}).filter(Boolean).join(",");
}
function matrix(d, uname) {
	const locked = d.locks.some((l) => l.Uname === uname);
	const mine = d.assigns.filter((a) => a.Uname === uname && valid(a));
	return d.types.map((t) => t.Doctype).sort().flatMap((dt) => ACTIONS.map((act) => {
		const src = mine.filter((a) => hasPerm(d, a.RoleId, dt, act)).map((a) => a.RoleId + ":" + (a.Scope || "B") + ":" + a.OrgId);
		return { Uname: uname, Doctype: dt, Action: act, Allowed: src.length > 0 && !locked, Locked: locked, Sources: src.join(";") };
	}));
}
function findDoc(d, no) {
	const s = String(no || "").trim().toLowerCase();
	return d.docs.find((x) => String(x.DocId).toLowerCase() === s || String(x.Title || "").toLowerCase() === s);
}
function explain(d, uname, doctype, action, doc) {
	const steps = [];
	const step = (no, result, detail) => steps.push({ StepNo: no, Outcome: result, Detail: detail || "" });
	const locked = d.locks.some((l) => l.Uname === uname);
	const user = d.users.find((u) => u.Uname === uname) || {};
	const mine = d.assigns.filter((a) => a.Uname === uname && valid(a));
	const roles = [...new Set(mine.map((a) => a.RoleId))];
	step(1, locked ? "F" : "P", locked ? "LOCKED" : "");
	step(2, "N");
	const permitted = mine.filter((a) => hasPerm(d, a.RoleId, doctype, action));
	step(3, permitted.length ? "P" : "F", permitted.length ? "" : "NOPERM");
	if (!doc) {
		step(4, "N"); step(5, "N");
	} else if (!permitted.length) {
		step(4, "F", "NOPERM"); step(5, "N");
	} else {
		const covering = locked ? [] : permitted.filter((a) => cover(d, a, user.OrgId).includes(doc.OrgId));
		if (covering.length) {
			const max = Math.max.apply(null, covering.map((a) => Number(a.ConfLevel) || 0));
			step(4, "P");
			step(5, Number(doc.ConfLevel) > max ? "F" : "P", Number(doc.ConfLevel) > max ? "CONF" : "");
		} else {
			const noHome = !user.OrgId && permitted.some((a) => a.Scope === "O" || a.Scope === "S");
			step(4, "F", noHome ? "NOHOME" : "SCOPE"); step(5, "N");
		}
	}
	step(6, "N");
	const f = fieldRules(d, roles, doctype);
	step(7, f ? "P" : "N", f ? "FIELDS:" + f : "");
	return steps;
}
function decide(steps) {
	const r = (n) => steps[n - 1].Outcome;
	if (r(1) === "F" || r(2) === "F") { return false; }
	if (r(6) === "P") { return true; }
	return ![3, 4, 5].some((n) => r(n) === "F");
}
module.exports = { load, filterValue, matrix, explain, decide, findDoc };
`;
writeFileSync(join(OUT, "_auth.js"), AUTH);
writeFileSync(join(OUT, "EffAuth.js"), `// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
const A = require("./_auth.js");
module.exports = {
	getInitialDataSet: () => [],
	async getAllEntries(req) {
		const d = await A.load(this.base);
		const uname = A.filterValue(req, "Uname");
		return (uname ? [uname] : []).flatMap((u) => A.matrix(d, u));
	}
};
`);
writeFileSync(join(OUT, "AuthStep.js"), `// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
const A = require("./_auth.js");
module.exports = {
	getInitialDataSet: () => [],
	async getAllEntries(req) {
		const d = await A.load(this.base);
		const [uname, dt, action, no] = ["Uname", "Doctype", "Action", "DocNo"].map((n) => A.filterValue(req, n));
		const doc = no ? A.findDoc(d, no) : null;
		if (no && !doc) { return []; }
		// Belgeyle testte tür verilmezse belgenin türü kullanılır (ZCL_DH_Q_AUTH ile aynı).
		const doctype = dt || (doc ? doc.Doctype : "");
		if (!uname || !doctype || !action) { return []; }
		const steps = A.explain(d, uname, doctype, action, doc);
		const verdict = A.decide(steps) ? "P" : "F";
		return steps.map((s) => Object.assign(s, { Uname: uname, Doctype: doctype, Action: action, Verdict: verdict,
			DocNo: no || "", DocId: doc ? doc.DocId : null, DocTitle: doc ? doc.Title : "", OrgId: doc ? doc.OrgId : null }));
	}
};
`);
writeFileSync(join(OUT, "User.js"), `// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
// Kilitle / kilidi aç: ZBP_R_DH_USER gibi UserLock alt satırını yazar ya da siler (gösterim alanları da güncellenir).
const ME = "KAGAN";
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
module.exports = {
	getInitialDataSet: () => require("./User.json"),
	async executeAction(action, data, keys) {
		const oLock = await this.base.getEntityInterface("UserLock");
		const k = { Uname: keys.Uname, IsActiveEntity: true };
		if (action.name === "lock") {
			const reason = String((data && data.Reason) || "").trim();
			if (!reason) { fail(this, "156", "Kilit nedeni zorunlu"); }
			const [old] = await oLock.fetchEntries(k);
			const row = { Uname: keys.Uname, LockedBy: ME, LockedAt: new Date().toISOString().replace("Z", "0000Z"), Reason: reason };
			if (old) { await oLock.updateEntry(k, row); } else {
				await oLock.addEntry(Object.assign(row, { IsActiveEntity: true, HasActiveEntity: false, HasDraftEntity: false }));
			}
			await this.base.updateEntry(keys, { Locked: true, LockReason: reason });
		} else if (action.name === "syncFromSap") {
			return { ItemCount: 0 };
		} else if (action.name === "unlock") {
			const [old] = await oLock.fetchEntries(k);
			if (old) { await oLock.removeEntry(k); }
			await this.base.updateEntry(keys, { Locked: false, LockReason: "" });
		} else {
			return undefined;
		}
		const [row] = await this.base.fetchEntries(keys);
		return row;
	}
};
`);
writeFileSync(join(OUT, "Org.js"), `// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
// SAP OM eşitlemesi yerelde değişiklik bulmaz (ZCL_DH_ORG_SYNC kurulu sistemde sayıyı döndürür).
module.exports = {
	getInitialDataSet: () => require("./Org.json"),
	async executeAction(action) {
		return action.name === "syncFromOm" ? { ItemCount: 0 } : undefined;
	}
};
`);
// Şirket adı ve kodu (Organizasyon ağacının kökü): ZDH_CONFIG COMPANY_NAME / COMPANY_CODE.
{
	const f = join(OUT, "Config.json");
	const cfg = JSON.parse(readFileSync(f, "utf8")).filter((r) => !/^COMPANY_(NAME|CODE)$/.test(r.ConfKey));
	cfg.push({ ConfKey: "COMPANY_NAME", ConfValue: "Namuna Holding", ...ACTIVE },
		{ ConfKey: "COMPANY_CODE", ConfValue: "1000", ...ACTIVE });
	writeFileSync(f, JSON.stringify(cfg, null, 1) + "\n");
}
// Alan kısıtı adları (ZI_DH_FieldText): prototipteki dört kısıtlı alan.
{
	const f = join(OUT, "FieldName.json");
	const keep = JSON.parse(readFileSync(f, "utf8")).filter((r) => !["ZZ_SAL", "PERNR", "WRBTR", "ZZ_PARTY"].includes(r.Fieldname));
	keep.push({ Doctype: "ZHR_PER", Fieldname: "ZZ_SAL", Text: "Gross salary" }, { Doctype: "ZHR_PER", Fieldname: "PERNR", Text: "Personnel no." },
		{ Doctype: "ZFI_INV", Fieldname: "WRBTR", Text: "Amount" }, { Doctype: "ZLG_CTR", Fieldname: "ZZ_PARTY", Text: "Counterparty" });
	writeFileSync(f, JSON.stringify(keep, null, 1) + "\n");
}
writeFileSync(join(OUT, "Role.js"), `// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
// copy: ZBP_R_DH_ROLE gibi "<kod>_COPY" adlı yeni rol; izinler, metinler, uygulama izinleri ve alan kuralları kopyalanır.
let seq = 0;
const newId = () => "00000000-0000-0000-0009-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0");
module.exports = {
	getInitialDataSet: () => require("./Role.json"),
	async executeAction(action, data, keys) {
		if (action.name !== "copy") { return undefined; }
		// Taslaklı BO'da factory action: ResultIsActiveEntity verilmezse sonuç taslaktır (RAP %param-%is_draft).
		const ACT = { IsActiveEntity: !!data && data.ResultIsActiveEntity === true, HasActiveEntity: false, HasDraftEntity: false };
		const [src] = await this.base.fetchEntries(keys);
		const id = newId();
		const row = Object.assign({}, src, ACT, { RoleId: id, Code: String(src.Code).slice(0, 15) + "_COPY" });
		await this.base.addEntry(row);
		for (const name of ["RolePerm", "RoleText", "RoleApp", "FieldRule"]) {
			const o = await this.base.getEntityInterface(name);
			const rows = (await o.fetchEntries({ RoleId: src.RoleId, IsActiveEntity: true })) || [];
			for (const r of rows) { await o.addEntry(Object.assign({}, r, ACT, { RoleId: id })); }
		}
		return row;
	}
};
`);
console.log(`${OUT}: yetki verisi yazıldı`);
