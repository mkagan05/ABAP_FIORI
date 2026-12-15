// zdh.main sahte sistem verisi (ZUI_DH_MAIN, plan M7b Task 5): içerik sunucuları, depolar ve istatistik,
// entegrasyonlar ve çağrı günlüğü, denetim olayları, çöp kutusu, ayarlar. Değerler prototip data.js ve
// screens*.js'ten (docs/prototip-envanteri.md: integ, repos, audit, trash, config; D.servers, D.repos, D.audit).
// Üretilir; elle düzenlemeyin. merge-main-mock.mjs sonunda (auth-mock'tan sonra) çalışır.
//
// Tarihli kümeler (IntLog, AuditEvent, Trash) sunucu açılışında bugüne kaydırılır: en yeni satır bugün olur.
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
const OUT = "zdh.main/webapp/localService/data";
const ACTIVE = { IsActiveEntity: true, HasActiveEntity: false, HasDraftEntity: false };
const GB = 1073741824;
const hex = (n, w = 12) => n.toString(16).padStart(w, "0");
const gid = (grp, n) => `00000000-0000-0000-00${grp}-${hex(n)}`;
let seed = 7;
const rnd = () => { seed = (seed * 16807) % 2147483647; return (seed - 1) / 2147483646; };
const pick = (a) => a[Math.floor(rnd() * a.length)];
const read = (name) => JSON.parse(readFileSync(join(OUT, `${name}.json`), "utf8"));
const write = (name, rows) => writeFileSync(join(OUT, `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
// Sabit "bugün": üretilen tarihler buna göre; açılışta gerçek bugüne kaydırılır.
const BASE = "2026-12-03";
const ts = (day, hm) => `${day}T${hm}:00.0000000Z`;
const dayOf = (n) => new Date(Date.UTC(2026, 11, 3) - n * 86400000).toISOString().slice(0, 10);

// ---------------------------------------------------------------- sunucular ve depolar (D.servers, D.repos)
const SERVERS = [
	["CS-PRD-01", "cs01.namuna.local:1090", "ZDH_CS1", "", "Content Server 6.50 · MaxDB", "2027-09-18", 71, "O", 42],
	["CS-PRD-02", "cs02.namuna.local:1090", "ZDH_CS2", "", "Content Server 6.50 · dosya sistemi", "2026-12-24", 64, "O", 58],
	["CS-DR-01", "csdr.namuna.local:1090", "ZDH_CS3", "Felaket kurtarma kopyası", "Content Server 6.50", "2027-09-18", 69, "W", 131]
];
write("Server", SERVERS.map(([id, host, dest, descr, ver, cert, disk, st, ms]) => ({
	ServerId: id, Host: host, Dest: dest, Descr: descr, Version: ver, CertTo: cert, DiskPct: disk, Status: st,
	LastTestAt: ts(BASE, "09:30"), LastMs: ms })));
// [depo, ad, sunucu, GB, belge, büyüme %, güvenlik kipi]
const REPOS = [
	["Z1", "Finans belgeleri", "CS-PRD-01", 812, 482300, 3.1, "S"],
	["Z2", "Satış belgeleri", "CS-PRD-01", 214, 126900, 2.2, "S"],
	["Z3", "Satınalma belgeleri", "CS-PRD-01", 298, 211400, 2.6, "S"],
	["Z4", "Personel özlük", "CS-PRD-02", 176, 98200, 1.4, "E"],
	["Z5", "Hukuk ve sözleşmeler", "CS-PRD-02", 64, 18730, 0.9, "E"],
	["DM", "Teknik çizimler (DMS)", "CS-PRD-02", 908, 347000, 4.0, "S"]
];
const repoTypes = (id) => read("DocType").filter((t) => t.RepoId === id && t.IsActiveEntity).length;
{
	const old = read("Repo").filter((r) => !REPOS.some((x) => x[0] === r.RepoId))
		.map((r) => Object.assign(r, { ServerId: r.RepoId === "CS" ? "CS-PRD-01" : "", SecMode: r.RepoId === "CS" ? "S" : "" }));
	write("Repo", old.concat(REPOS.map(([id, name, srv, , , , sec]) => ({ RepoId: id, Descr: name, StorageKind: "CS", Active: true,
		ServerId: srv, SecMode: sec, ...ACTIVE }))));
	const status = Object.fromEntries(SERVERS.map((s) => [s[0], s[7]]));
	write("RepoStat", old.map((r) => ({ RepoId: r.RepoId, Descr: r.Descr, ServerId: r.ServerId, SecMode: r.SecMode,
		ServerStatus: status[r.ServerId] || "", Docs: r.RepoId === "CS" ? 4 : 0, Bytes: r.RepoId === "CS" ? 1048576 : 0,
		Growth: 0, Doctypes: repoTypes(r.RepoId) }))
		.concat(REPOS.map(([id, name, srv, gb, docs, growth, sec]) => ({ RepoId: id, Descr: name, ServerId: srv, SecMode: sec,
			// Z4 prototipte "Uyarı": sunucusu çevrimiçi, deponun kendisi kapasite uyarısında (sahte veri kararı).
			ServerStatus: id === "Z4" ? "W" : status[srv], Docs: docs, Bytes: gb * GB, Growth: growth, Doctypes: repoTypes(id) }))));
	// Son 12 ay, sunucu başına yüklenen bayt (prototip: CS-PRD-01 %2.7, CS-PRD-02 %2.4 aylık büyüme).
	const months = [];
	for (let m = 0; m < 12; m++) {
		const d = new Date(Date.UTC(2026, 11 - 11 + m, 1));
		months.push(d.toISOString().slice(0, 4) + d.toISOString().slice(5, 7));
	}
	const rows = [];
	for (const [srv, total, rate] of [["CS-PRD-01", 1324, 2.7], ["CS-PRD-02", 1148, 2.4]]) {
		months.forEach((mon, i) => {
			const end = total * Math.pow(1 - rate / 100, 11 - i);
			rows.push({ ServerId: srv, YearMonth: mon, Bytes: Math.round(end * (rate / 100) / (1 + rate / 100) * GB) });
		});
	}
	write("RepoMonth", rows);
}

// ---------------------------------------------------------------- entegrasyonlar ve çağrı günlüğü
const INTS = [["ALINK", "C", ""], ["CS", "C", ""], ["HR", "C", ""], ["SSO", "C", ""], ["MAIL", "C", ""], ["ESIGN", "P", ""],
	["OCR", "P", ""], ["API", "C", ""], ["SCAN", "C", ""]];
write("IntCfg", INTS.map(([code, st, dest], i) => ({ Code: code, Status: st, Dest: dest, Settings: "", Sort: i + 1 })));
{
	const log = [
		[0, "09:31:12", "CS", "get · Z1", 38, "S", "", "CS-PRD-01"],
		[0, "09:30:58", "ALINK", "ARCHIV_CONNECTION_INSERT", 112, "S", "", ""],
		[0, "09:29:40", "MAIL", "Görev atandı · MAYDIN", 210, "S", "", ""],
		[0, "09:12:05", "CS", "create · Z4", 5012, "E", "HTTP_COMMUNICATION_FAILURE", "CS-PRD-02"],
		[0, "08:55:31", "API", "POST /documents", 640, "S", "", ""],
		[0, "02:00:00", "HR", "Gece eşitleme · 2 değişiklik", 18200, "S", "", ""]
	];
	// 30 günlük içerik sunucusu günlüğü: yanıt süresi (gösterge paneli) ve okuma / yazma hataları (Depolar).
	for (let d = 1; d < 30; d++) {
		for (const [srv, base] of [["CS-PRD-01", 42], ["CS-PRD-02", 58], ["CS-DR-01", 131]]) {
			log.push([d, "10:00:00", "CS", `serverInfo · ${srv}`, Math.round(base * (0.8 + rnd() * 0.5)), "S", "", srv]);
		}
		const reads = (d * 7) % 5 + (d === 8 ? 14 : 0), writes = (d * 3) % 3;
		for (let k = 0; k < reads; k++) { log.push([d, "11:" + String(10 + k).padStart(2, "0") + ":00", "CS", "get · Z1", 5000, "E", "HTTP_COMMUNICATION_FAILURE", "CS-PRD-01"]); }
		for (let k = 0; k < writes; k++) { log.push([d, "12:" + String(10 + k).padStart(2, "0") + ":00", "CS", "create · Z4", 5012, "E", "HTTP_COMMUNICATION_FAILURE", "CS-PRD-02"]); }
	}
	write("IntLog", log.map(([d, hms, code, op, ms, res, msg, srv], i) => ({ LogId: gid("0c", i + 1),
		Ts: `${dayOf(d)}T${hms}.0000000Z`, Code: code, Op: op, Ms: ms, Outcome: res, Msg: msg, ServerId: srv })));
}

// ---------------------------------------------------------------- denetim olayları (D.audit, 26 satır; tek "!" satırı 4.)
{
	const users = read("User").filter((u) => u.IsActiveEntity).map((u) => u.Uname);
	const docs = read("Document");
	const EVTS = [["V", "VIEW"], ["D", "DOWN"], ["U", "NEWVER"], ["E", "INDEX_CHG"], ["F", "APPROVE"], ["P", "PRINT"],
		["R", "CREATE"]];
	const CH = ["F", "F", "F", "G", "A"];
	const rows = [];
	for (let a = 0; a < 26; a++) {
		const u = pick(users), e = pick(EVTS), d = pick(docs);
		const h = 17 - Math.floor(a / 2.5), m = Math.floor(rnd() * 59);
		const isRole = e[0] === "R";
		rows.push({ LogId: gid("0a", a + 1), Ts: ts(BASE, `${String(h).padStart(2, "0")}:${String(m).padStart(2, "0")}`),
			Uname: a === 3 ? "JERGASHEV" : u, Code: a === 3 ? "!" : e[0], Action: a === 3 ? "DENY" : e[1],
			ObjType: isRole && a !== 3 ? "USERROLE" : "DOC", ObjId: isRole && a !== 3 ? null : d.DocId,
			Target: isRole && a !== 3 ? "" : d.Title, Channel: pick(CH),
			Ip: `10.20.${10 + Math.floor(rnd() * 40)}.${Math.floor(rnd() * 250)}` });
	}
	write("AuditEvent", rows);
}

// ---------------------------------------------------------------- çöp kutusu (6 belge, kalan 29 … 9 gün)
{
	const TRASH = [["Fatura 2026-031", "ZFI_INV", "ARAKHIMOVA"], ["Ödeme talimatı 2026-114", "ZFI_PAY", "MAYDIN"],
		["Satış sözleşmesi taslağı · Toshkent Savdo", "ZSD_CTR", "BTURSUNOV"], ["Sipariş eki PO-4500012", "ZMM_PO", "EPETROVA"],
		["Kira sözleşmesi · depo 3", "ZLG_CTR", "ZKOC"], ["Kesit çizimi rev. B", "ZDM_DRW", "ARAKHIMOVA"]];
	const ORG = "00000000-0000-0000-0000-0000000000a1";
	const rows = TRASH.map(([title, type, by], i) => ({ DocId: gid("0e", i + 1), Title: title, Doctype: type, TrashedBy: by,
		TrashedAt: ts(dayOf(1 + i * 4), "10:00"), DaysLeft: 30 - i * 4 - 1 }));
	write("Trash", rows);
	// Belgeler de Document'ta (durum T): purge / requestPurge bu satırlarda çalışır.
	const docs = read("Document").filter((d) => !rows.some((r) => r.DocId === d.DocId));
	write("Document", docs.concat(rows.map((r) => ({ DocId: r.DocId, Doctype: r.Doctype, DocTypeText: r.Doctype, Title: r.Title,
		OrgId: ORG, OrgText: "Muhasebe", ConfLevel: "1", Status: "T", CurVer: 1, CreatedBy: r.TrashedBy, CreatedAt: ts("2026-10-01", "09:00"),
		ChangedBy: r.TrashedBy, ChangedAt: r.TrashedAt, LocalLastChanged: r.TrashedAt, TrashedAt: r.TrashedAt, WfId: "",
		CheckedOutBy: "", CheckedOutByName: "", CheckedOutAt: null, CheckedOutByMe: false, FinalLock: false }))));
}

// ---------------------------------------------------------------- ayarlar (ZCL_DH_SETUP seed_system varsayılanları)
{
	const DEFAULTS = { DEFAULT_LANG: "", TIMEZONE: "Asia/Tashkent", DATE_FORMAT: "GG.AA.YYYY", CURRENCY: "UZS", VIRUS_SCAN: "X",
		PDFA: "", SHARE_DEFAULT_DAYS: "7", SESSION_MIN: "30", WATERMARK: "X", BULK_APPROVAL: "X",
		DOC_NO_FORMAT: "DOC-{YYYY}-{NNNNNN}", RETENTION_YEARS: "10", DESTROY_APPROVAL: "X" };
	const cfg = read("Config").filter((r) => !(r.ConfKey in DEFAULTS));
	for (const [k, v] of Object.entries(DEFAULTS)) { cfg.push({ ConfKey: k, ConfValue: v, ...ACTIVE }); }
	write("Config", cfg);
}

// ---------------------------------------------------------------- eylemler ve tarih kaydırma
const HEAD = "// Üretildi: ui/scripts/sys-mock.mjs. Yalnız yerel test.\n\"use strict\";\n";
const SHIFT = `// Üretilen tarihler ${BASE} gününe göre; en yeni satır bugün olacak biçimde gün eklenir.
function shift(rows, fields) {
	const base = Date.UTC(${BASE.slice(0, 4)}, ${Number(BASE.slice(5, 7)) - 1}, ${Number(BASE.slice(8, 10))});
	const now = new Date();
	const days = Math.round((Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) - base) / 86400000);
	return JSON.parse(JSON.stringify(rows)).map((r) => {
		for (const f of fields) {
			if (r[f]) { r[f] = new Date(Date.parse(r[f]) + days * 86400000).toISOString().replace("Z", "0000Z"); }
		}
		return r;
	});
}
`;
for (const [name, fields] of [["IntLog", ["Ts"]], ["AuditEvent", ["Ts"]], ["Trash", ["TrashedAt"]]]) {
	writeFileSync(join(OUT, `${name}.js`), HEAD + SHIFT +
		`module.exports = { getInitialDataSet: () => shift(require("./${name}.json"), ${JSON.stringify(fields)}) };\n`);
}
writeFileSync(join(OUT, "Server.js"), HEAD + `// test / testAll: ZCL_DH_SERVER gibi; yerelde sunucu yanıtı yok, satırdaki son durum korunur.
module.exports = {
	getInitialDataSet: () => require("./Server.json"),
	async executeAction(action, data, keys) {
		const now = new Date().toISOString().replace("Z", "0000Z");
		if (action.name === "testAll") {
			const all = await this.base.getAllEntries();
			const sum = { Ok: 0, Warn: 0, Fail: 0 };
			for (const s of all) {
				sum[s.Status === "O" ? "Ok" : s.Status === "W" ? "Warn" : "Fail"]++;
				await this.base.updateEntry({ ServerId: s.ServerId }, { LastTestAt: now });
			}
			return sum;
		}
		if (action.name !== "test") { return undefined; }
		await this.base.updateEntry(keys, { LastTestAt: now });
		const [row] = await this.base.fetchEntries(keys);
		return row;
	}
};
`);
writeFileSync(join(OUT, "IntCfg.js"), HEAD + `// test: ZCL_DH_INT_TEST gibi; planlı (P) sağlayıcı bekler, diğerleri başarılı. Çağrı günlüğüne satır eklenir.
const MS = { ALINK: 112, CS: 42, HR: 860, SSO: 18, MAIL: 210, API: 640, SCAN: 95 };
let seq = 0;
module.exports = {
	getInitialDataSet: () => require("./IntCfg.json"),
	async executeAction(action, data, keys) {
		if (action.name !== "test") { return undefined; }
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status === "P") { return { Outcome: "P", Ms: 0, Message: "PROVIDER" }; }
		const res = { Outcome: "S", Ms: MS[row.Code] || 50, Message: row.Code === "CS" ? "CS:2/1/0" : "CONFIG" };
		const oLog = await this.base.getEntityInterface("IntLog");
		await oLog.addEntry({ LogId: "00000000-0000-0000-000c-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0"),
			Ts: new Date().toISOString().replace("Z", "0000Z"), Code: row.Code, Op: "test", Ms: res.Ms, Outcome: "S", Msg: res.Message, ServerId: "" });
		return res;
	}
};
`);
console.log(`${OUT}: sistem verisi yazıldı`);
