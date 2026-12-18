// zdh.main sahte evrak servisi (ZUI_DH_REG): $metadata + veri + eylemler. Değerler prototip data.js'ten
// (docs/prototip-envanteri.md: evrak; D.registry üretim kuralı, D.units, D.sectors, D.users).
// Üretilir; elle düzenlemeyin. Çalıştır (ui/): node scripts/reg-mock.mjs
//
// Zaman: tarihler sabittir (2026-12-08'e göre); süresi geçti ve gecikme günleri bu güne göre yazılır.
import { writeFileSync, mkdirSync, rmSync } from "node:fs";
import { join } from "node:path";
import { docx } from "./mini-docx.mjs";
const OUT = "zdh.main/webapp/localService/reg";
const NS = "com.sap.gateway.srvd.zui_dh_reg.v0001";
const G = "Edm.Guid", I = "Edm.Int32", T = "Edm.DateTimeOffset\" Precision=\"7", DT = "Edm.Date", B = "Edm.Boolean";
const S = (n) => `Edm.String" MaxLength="${n}`;
const TODAY = "2026-12-08";
const ME = "TESTUSER";

// ---------------------------------------------------------------- $metadata (ZC_DH_Registry ve yanları)
const SETS = [
	["Registry", [["RegId", G, 1], ["RegNo", S(20)], ["Dir", S(1)], ["RegDate", DT], ["Party", S(80)], ["ExtNo", S(40)],
		["Subject", S(120)], ["Rtype", S(2)], ["Channel", S(1)], ["OrgId", G], ["OrgPath", S(200)], ["Resp", S(12)],
		["RespName", S(80)], ["DueRule", S(3)], ["DueDate", DT], ["Status", S(1)], ["StatusShown", S(1)], ["IsOverdue", B],
		["OverdueDays", I], ["ConfLevel", S(1)], ["RefId", G], ["RefNo", S(20)], ["FolderId", G], ["FolderPath", S(200)],
		["MainDocId", G], ["AttCount", I], ["CreatedBy", S(12)], ["CreatedByName", S(80)], ["CreatedAt", T], ["ChangedAt", T]]],
	["RegDoc", [["RegId", G, 1], ["DocId", G, 1], ["IsMain", B], ["Title", S(120)], ["Doctype", S(20)], ["CurVer", I],
		["FileName", S(255)], ["Mime", S(128)], ["FileSize", "Edm.Int64"]]],
	["RegLog", [["RegId", G, 1], ["LogNo", I, 1], ["Ts", T], ["Event", S(1)], ["Uname", S(12)], ["UserName", S(80)],
		["OrgId", G], ["OrgPath", S(80)], ["Resp", S(12)], ["RespName", S(80)], ["Note", S(255)]]],
	["RegKpi", [["Id", S(1), 1], ["TodayIn", I], ["YesterdayIn", I], ["Waiting", I], ["DueThisWeek", I], ["Overdue", I],
		["OldestOverdueDays", I], ["MonthOut", I], ["PendingOut", I]]],
	["LetterTemplate", [["TplId", G, 1], ["Name", S(80)], ["Descr", S(255)], ["FileName", S(255)], ["Content", "Edm.Binary"],
		["Active", B], ["ChangedBy", S(12)], ["ChangedAt", T], ["LocalLastChanged", T]]],
	["UserName", [["Uname", S(12), 1], ["Name", S(80)]]],
	["OrgName", [["OrgId", G, 1], ["Text", S(80)]]],
	["FolderName", [["FolderId", G, 1], ["Text", S(80)]]]
];
const COMPLEX = { RegKey: [["RegId", G]] };
const P = (name, type) => `<Parameter Name="${name}" Type="${type}"/>`;
const IT = `<Parameter Name="_it" Type="${NS}.RegistryType" Nullable="false"/>`;
const SELF = `<ReturnType Type="${NS}.RegistryType" Nullable="false"/>`;
const act = (name, params, ret = SELF) =>
	`<Action Name="${name}" IsBound="true"${ret === SELF ? ' EntitySetPath="_it"' : ""}>${IT}${params}${ret}</Action>`;
const OPS = [
	act("register", ""),
	act("route", P("OrgId", G) + P("Resp", S(12)) + P("Note", S(255))),
	act("reply", "", `<ReturnType Type="${NS}.RegKey" Nullable="false"/>`),
	act("send", ""),
	act("close", P("Note", S(255))),
	act("fileToCabinet", P("FolderId", G)),
	act("attach", P("DocId", G) + P("IsMain", B))
];
let types = "", sets = "";
for (const [name, props] of SETS) {
	const keys = props.filter((p) => p[2]).map((p) => `<PropertyRef Name="${p[0]}"/>`).join("");
	const body = props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"${p[2] ? ' Nullable="false"' : ""}/>`).join("");
	types += `<EntityType Name="${name}Type"><Key>${keys}</Key>${body}</EntityType>\n`;
	sets += `<EntitySet Name="${name}" EntityType="${NS}.${name}Type"/>\n`;
}
for (const [name, props] of Object.entries(COMPLEX)) {
	types += `<ComplexType Name="${name}">${props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"/>`).join("")}</ComplexType>\n`;
}
// ETag (C10): BDEF etag master ChangedAt → küme Core.OptimisticConcurrency taşır. Sahte sunucu ETag doğrulamaz
// (validateETag kapalı); ekran ETag yoksa If-Match "*" gönderir.
const ETAG = '<Annotations Target="SAP__self.Container/Registry"><Annotation Term="SAP__core.OptimisticConcurrency">' +
	'<Collection><PropertyPath>ChangedAt</PropertyPath></Collection></Annotation></Annotations>\n';
const metadata = '<?xml version="1.0" encoding="utf-8"?>\n' +
	"<!-- Üretildi: ui/scripts/reg-mock.mjs. Yalnız yerel test. -->\n" +
	'<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx">\n' +
	'<edmx:Reference Uri="https://oasis-tcs.github.io/odata-vocabularies/vocabularies/Org.OData.Core.V1.xml">' +
	'<edmx:Include Namespace="Org.OData.Core.V1" Alias="SAP__core"/></edmx:Reference>\n' +
	`<edmx:DataServices><Schema Namespace="${NS}" Alias="SAP__self" xmlns="http://docs.oasis-open.org/odata/ns/edm">\n` +
	types + OPS.join("\n") + '\n<EntityContainer Name="Container">\n' + sets + "</EntityContainer>\n" +
	ETAG + "</Schema></edmx:DataServices></edmx:Edmx>\n";

// ---------------------------------------------------------------- veri (prototip D.registry)
const guid = (n) => `00000000-0000-0000-0000-${n.toString(16).padStart(12, "0")}`;
const USERS = { DKARIMOV: "Dilshod Karimov", EPETROVA: "Elena Petrova", BTURSUNOV: "Bekzod Tursunov",
	SIVANOV: "Sergey Ivanov", ZKOC: "Zeynep Koç", JERGASHEV: "Jasur Ergashev", MAYDIN: "Murat Aydın", [ME]: "Test Kullanıcısı" };
// Birimler (D.units) — yol "sektör / birim", yönetici
const UNITS = [["EN-HK", "Enerji", "Hukuk", "ZKOC"], ["HQ-FN", "Merkez", "Finans", "SIVANOV"],
	["EN-SA", "Enerji", "Satınalma", "EPETROVA"], ["IN-SL", "İnşaat", "Satış", "BTURSUNOV"], ["TX-HK", "Tekstil", "Hukuk", "ZKOC"],
	["EN-MH", "Enerji", "Muhasebe", "MAYDIN"]]
	.map(([code, sector, name, mgr], k) => ({ code, OrgId: guid(0x6a0 + k), Text: name, path: sector + " / " + name, mgr }));
const FOLDERS = [["Gelen-giden evrak", 0xf100], ["2026", 0xf101], ["Kasım", 0xf111], ["Aralık", 0xf112],
	["Sözleşmeler / Navoi Metall / Yazışmalar", 0xf200], ["Vergi / 2026 / Yazışmalar", 0xf201]]
	.map(([Text, n]) => ({ FolderId: guid(n), Text }));
const SENDERS = ["Toshkent shahar hokimligi", "Soliq qo'mitasi", "Navoi Metall", "Chilonzor Qurilish", "Markaziy bank",
	"Buxoro Invest", "Samarqand Kabel"];
const SUBJECTS = ["Vergi incelemesi bilgi talebi", "Sözleşme ek protokolü", "Fiyat güncellemesi bildirimi", "İhale davet mektubu",
	"Ödeme hatırlatması", "Ruhsat yenileme", "Teminat mektubu iadesi"];
const RTYPES = ["RY", "DL", "TB", "TK", "FT"];
const CHANNELS = ["K", "E", "M", "R"];
const WHO = ["ZKOC", "SIVANOV", "EPETROVA", "BTURSUNOV", "ZKOC"];
// Gelen: Kaydedildi, Havale edildi, Cevap bekliyor, Cevaplandı, Kapatıldı, Süresi geçti
const RSTAT = ["H", "H", "W", "A", "C", "H"];
const DAYS = ["2026-12-03", "2026-12-02", "2026-12-01", "2026-11-29", "2026-11-28", "2026-11-27"];
const daysBetween = (a, b) => Math.round((Date.parse(b) - Date.parse(a)) / 86400000);
const ts = (date, hm) => `${date}T${hm}:00.0000000Z`;

const Registry = [], RegDoc = [], RegLog = [];
const logs = {};
const addLog = (r, event, user, extra = {}) => {
	logs[r.RegId] = (logs[r.RegId] || 0) + 1;
	RegLog.push(Object.assign({ RegId: r.RegId, LogNo: logs[r.RegId], Ts: ts(r.RegDate, "09:10"), Event: event, Uname: user,
		UserName: USERS[user] || user, OrgId: r.OrgId, OrgPath: "", Resp: r.Resp, RespName: r.RespName, Note: "" }, extra));
};
for (let i = 0; i < 16; i++) {
	const out = i % 3 === 2;
	const unit = UNITS[i % 5];
	const no = (out ? "GDN" : "GLN") + "-2026-00" + (4530 - i);
	const date = DAYS[Math.floor(i / 3)];
	const status = out ? (i % 2 ? "S" : "P") : RSTAT[i % 6];
	// "Süresi geçti": havale edildi, cevap tarihi geçmiş
	const due = out ? null : (i % 6 === 5 ? "2026-12-0" + (1 + (i % 4)) : `2026-12-${10 + (i % 15)}`);
	const overdue = !out && (status === "H" || status === "W") && due < TODAY;
	const r = {
		RegId: guid(0x7000 + i), RegNo: no, Dir: out ? "O" : "I", RegDate: date, Party: SENDERS[i % 7],
		ExtNo: out ? "" : `№ ${1200 - i * 7}/${10 + i}`, Subject: SUBJECTS[i % 7], Rtype: out ? "" : RTYPES[i % 5],
		Channel: out ? "" : CHANNELS[i % 4], OrgId: unit.OrgId, OrgPath: unit.path, Resp: WHO[i % 5], RespName: USERS[WHO[i % 5]],
		DueRule: out ? "" : "W10", DueDate: due, Status: status, StatusShown: overdue ? "X" : status, IsOverdue: overdue,
		OverdueDays: overdue ? daysBetween(due, TODAY) : 0, ConfLevel: i % 5 === 1 ? "2" : "1",
		RefId: out ? guid(0x7000 + i - 1) : null, RefNo: out ? "GLN-2026-00" + (4531 - i) : "",
		FolderId: guid(date < "2026-12-01" ? 0xf111 : 0xf112),
		FolderPath: "Gelen-giden evrak / 2026 / " + (date < "2026-12-01" ? "Kasım" : "Aralık"),
		MainDocId: guid(0x7100 + i * 4), AttCount: 1 + (i % 4), CreatedBy: "JERGASHEV", CreatedByName: USERS.JERGASHEV,
		CreatedAt: ts(date, "09:10"), ChangedAt: ts(date, "09:10")
	};
	Registry.push(r);
	for (let k = 0; k < r.AttCount; k++) {
		RegDoc.push({ RegId: r.RegId, DocId: guid(0x7100 + i * 4 + k), IsMain: k === 0,
			Title: k === 0 ? `${no} · ${r.Subject}` : `Ek ${k} · ${r.Subject}`, Doctype: out ? "ZEV_OUT" : "ZEV_IN", CurVer: 1,
			FileName: k === 0 ? `${no}.pdf` : `${no}-ek${k}.pdf`, Mime: "application/pdf", FileSize: 180000 + k * 42000 });
	}
	addLog(r, "R", "JERGASHEV", { OrgPath: "Evrak birimi" });
	if (!out) {
		addLog(r, "H", unit.mgr, { Ts: ts(date, "09:40"), OrgPath: unit.path });
		if (["W", "A"].indexOf(status) >= 0) { addLog(r, "Y", r.Resp, { Ts: ts(date, "14:05"), OrgPath: unit.path }); }
		if (status === "A") { addLog(r, "A", r.Resp, { Ts: ts(date, "16:30"), OrgPath: unit.path, Note: "GDN-2026-004522" }); }
		if (status === "C") { addLog(r, "C", r.Resp, { Ts: ts(date, "16:30"), OrgPath: unit.path }); }
	} else if (status === "S") {
		addLog(r, "S", r.Resp, { Ts: ts(date, "15:20"), OrgPath: unit.path });
	}
}
// Prototip KPI'ları (18/23, 42/11, 6/9, 214/9)
const RegKpi = [{ Id: "X", TodayIn: 18, YesterdayIn: 23, Waiting: 42, DueThisWeek: 11, Overdue: 6, OldestOverdueDays: 9,
	MonthOut: 214, PendingOut: 9 }];
const UserName = Object.entries(USERS).map(([Uname, Name]) => ({ Uname, Name }));
const OrgName = UNITS.map((u) => ({ OrgId: u.OrgId, Text: u.path }));
// Giden yazı şablonları (M8 Task 3-4): gerçek küçük DOCX; "{{EvrakNo}}" Word'deki gibi iki parçaya bölünmüş.
const para = (...runs) => "<w:p>" + runs.map((t) => `<w:r><w:t xml:space="preserve">${t}</w:t></w:r>`).join("") + "</w:p>";
const LETTER = [para("Sayı: {{Evrak", "No}}"), para("Tarih: {{Tarih}}"), para("İlgi: {{Ilgi}}"), para("Sayın {{Alici}}"),
	para("Konu: {{Konu}}"), para("Saygılarımızla,"), para("{{Hazirlayan}} · {{Birim}}")];
const REPLY = [para("{{Birim}}"), para("Sayı: {{EvrakNo}} · {{Tarih}}"), para("{{Alici}}"), para("İlgi: {{Ilgi}} sayılı yazınız"),
	para("Konu: {{Konu}}"), para("{{Hazirlayan}}")];
const LetterTemplate = [
	["Genel giden yazı", "Antetli resmî yazı: sayı, tarih, alıcı, konu", "Genel-giden-yazi.docx", LETTER, 0xa001],
	["Cevap yazısı", "Gelen evraka cevap; İlgi alanı dolu", "Cevap-yazisi.docx", REPLY, 0xa002]
].map(([Name, Descr, FileName, body, n]) => ({ TplId: guid(n), Name, Descr, FileName, Content: docx(body).toString("base64"),
	Active: true, ChangedBy: "ZKOC", ChangedAt: "2026-11-02T09:00:00.0000000Z", LocalLastChanged: "2026-11-02T09:00:00.0000000Z" }));
const DATA = { Registry, RegDoc, RegLog, RegKpi, LetterTemplate, UserName, OrgName, FolderName: FOLDERS };

rmSync(OUT, { recursive: true, force: true });
mkdirSync(join(OUT, "data"), { recursive: true });
writeFileSync(join(OUT, "metadata.xml"), metadata);
for (const [name, rows] of Object.entries(DATA)) {
	writeFileSync(join(OUT, "data", `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
}

// ---------------------------------------------------------------- eylemler (Ruling 2, 9; ZCL_DH_REG özeti)
const HEAD = "// Üretildi: ui/scripts/reg-mock.mjs. Yalnız yerel test.\n\"use strict\";\n";
const COMMON = HEAD + `const USERS = ${JSON.stringify(USERS)};
const UNITS = ${JSON.stringify(UNITS)};
const FOLDERS = ${JSON.stringify(FOLDERS)};
const ME = "${ME}";
const iso = (ms) => new Date(ms).toISOString().replace(/\\.(\\d{3})Z$/, ".$10000Z");
const today = () => new Date().toISOString().slice(0, 10);
let counter = { I: 4531, O: 4531 };
function nextNo(dir) {
	const n = counter[dir]++;
	return (dir === "I" ? "GLN" : "GDN") + "-" + today().slice(0, 4) + "-" + String(n).padStart(6, "0");
}
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
// İş günü: hafta içi (REG_CALENDAR boş); W3/W10 kayıt gününden sonraki iş günleri, D30 takvim günü.
function dueDate(from, rule) {
	if (!rule) { return null; }
	const d = new Date(from + "T00:00:00Z");
	if (rule === "D30") { d.setUTCDate(d.getUTCDate() + 30); return d.toISOString().slice(0, 10); }
	let left = rule === "W3" ? 3 : 10;
	while (left > 0) {
		d.setUTCDate(d.getUTCDate() + 1);
		if (d.getUTCDay() !== 0 && d.getUTCDay() !== 6) { left--; }
	}
	return d.toISOString().slice(0, 10);
}
const MONTHS = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"];
async function addLog(base, row, event, extra) {
	const oLog = await base.base.getEntityInterface("RegLog");
	const all = await oLog.getAllEntries();
	const no = all.filter((l) => l.RegId === row.RegId).reduce((m, l) => Math.max(m, l.LogNo), 0) + 1;
	const unit = UNITS.find((u) => u.OrgId === row.OrgId);
	await oLog.addEntry(Object.assign({ RegId: row.RegId, LogNo: no, Ts: iso(Date.now()), Event: event, Uname: ME,
		UserName: USERS[ME], OrgId: row.OrgId, OrgPath: unit ? unit.path : "", Resp: row.Resp, RespName: USERS[row.Resp] || row.Resp,
		Note: "" }, extra || {}));
}
const unitOf = (id) => UNITS.find((u) => u.OrgId === id);
// check_transition (Ruling 2)
const MATRIX = { I: { register: ["D", "H"], route: ["HW", "H"], reply: ["HW", "W"], close: ["HWA", "C"] },
	O: { register: ["D", "P"], send: ["P", "S"] } };
function transition(base, row, action) {
	const m = (MATRIX[row.Dir] || {})[action];
	if (!m || m[0].indexOf(row.Status) < 0) { fail(base, "140", "Bu durumda yapılamaz: " + row.Status + " → " + action); }
	return m[1];
}
function required(base, row) {
	const need = ["Party", "Subject", "OrgId"].concat(row.Dir === "I" ? ["Rtype", "Channel"] : []);
	const miss = need.find((f) => !row[f]);
	if (miss) { fail(base, "137", "Zorunlu alan boş: " + miss); }
}
module.exports = { USERS, UNITS, FOLDERS, ME, iso, today, nextNo, fail, dueDate, MONTHS, addLog, unitOf, transition, required };
`;
writeFileSync(join(OUT, "data", "_common.js"), COMMON);

const files = {
	"Registry.js": `const c = require("./_common");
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
			CreatedAt: now, ChangedAt: now })));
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
`
};
files["LetterTemplate.js"] = `const c = require("./_common");
const rows = require("./LetterTemplate.json");
// ZCL_DH_LETTER check_file: ad ve içerik zorunlu (168), yalnız .docx (002), en çok 2 MB (003).
function check(base, row) {
	if (!String(row.Name || "").trim()) { c.fail(base, "168", "Zorunlu alan boş: Name"); }
	if (!row.Content) { c.fail(base, "168", "Zorunlu alan boş: Content"); }
	if (!/\\.docx$/i.test(row.FileName || "")) { c.fail(base, "002", "Dosya türüne izin verilmiyor: " + (row.FileName || "")); }
	if (Math.floor(String(row.Content).length * 3 / 4) > 2 * 1024 * 1024) { c.fail(base, "003", "Dosya 2 MB sınırını aşıyor"); }
}
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const all = await this.base.getAllEntries();
		const row = Object.assign({ Descr: "", Active: true }, entry, {
			TplId: entry.TplId || "00000000-0000-0000-0000-" + (0xa100 + all.length).toString(16).padStart(12, "0"),
			ChangedBy: c.ME, ChangedAt: c.iso(Date.now()), LocalLastChanged: c.iso(Date.now()) });
		check(this, row);
		return this.base.addEntry(row);
	},
	async updateEntry(keys, patch) {
		const [row] = await this.base.fetchEntries(keys);
		const merged = Object.assign({}, row, patch, { ChangedBy: c.ME, ChangedAt: c.iso(Date.now()) });
		check(this, merged);
		return this.base.updateEntry(keys, merged);
	}
};
`;
for (const [name, body] of Object.entries(files)) {
	writeFileSync(join(OUT, "data", name), HEAD + body);
}
console.log(`${OUT} yazıldı (${Object.keys(DATA).length} küme)`);
