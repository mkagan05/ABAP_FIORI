// Sahte işbirliği servisi (ZUI_DH_COLLAB): $metadata + veri + eylemler; zdh.main ve zdh.explorer için aynı
// dosyalar. Değerler prototipten (docs/prototip-envanteri.md: doc → Takip/Yorumlar/İlişkili/Kimler erişebilir/
// Erişim günlüğü; shares; bildirimler). Ayrıca gezginin ana servis Document.js'i (checkOut/checkIn).
// Üretilir; elle düzenlemeyin. Çalıştır (ui/): node scripts/collab-mock.mjs
//
// Zaman: veriler 2026-12-03 12:00 UTC'ye göre yazılır; okunurken "şimdi"ye kaydırılır.
// Sahte kullanıcı TESTUSER belgelerin birimi Muhasebe'nin yöneticisidir: kendi dış paylaşımı onaya düşmez.
import { writeFileSync, mkdirSync, rmSync } from "node:fs";
import { join } from "node:path";
const OUTS = ["zdh.main/webapp/localService/collab", "zdh.explorer/webapp/localService/collab"];
const NS = "com.sap.gateway.srvd.zui_dh_collab.v0001";
const G = "Edm.Guid", I = "Edm.Int32", T = "Edm.DateTimeOffset\" Precision=\"7", DT = "Edm.Date", STR = "Edm.String",
	BOOL = "Edm.Boolean";
const S = (n) => `Edm.String" MaxLength="${n}`;
const BASE = "2026-12-03T12:00:00Z";
const B = Date.parse(BASE);
const ME = "TESTUSER";

// ---------------------------------------------------------------- $metadata
const SETS = [
	["Comment", [["CommentId", G, 1], ["DocId", G], ["Uname", S(12)], ["CreatedAt", T], ["Text", STR], ["Mentions", STR],
		["UserName", S(80)]]],
	["Tag", [["DocId", G, 1], ["Tag", S(40), 1], ["CreatedBy", S(12)], ["CreatedAt", T]]],
	["Favorite", [["Uname", S(12), 1], ["DocId", G, 1], ["CreatedAt", T]]],
	["Follow", [["Uname", S(12), 1], ["ObjKind", S(1), 1], ["ObjId", G, 1], ["CreatedAt", T]]],
	["DocRelation", [["DocId", G, 1], ["RelDocId", G, 1], ["RelKind", S(40)], ["CreatedBy", S(12)], ["CreatedAt", T]]],
	["DocRelated", [["DocId", G, 1], ["RelDocId", G, 1], ["Source", S(1)], ["RelKind", S(40)], ["Title", S(120)],
		["Doctype", S(20)]]],
	["DocGrant", [["DocId", G, 1], ["Uname", S(12), 1], ["UserName", S(80)], ["Perm", S(1)], ["ValidTo", DT],
		["GrantedBy", S(12)], ["GrantedByName", S(80)], ["GrantedAt", T], ["ShareId", G]]],
	["Share", [["ShareId", G, 1], ["TargetKind", S(1)], ["TargetId", G], ["Kind", S(1)], ["Recipient", S(241)], ["Perm", S(1)],
		["ExpiresAt", T], ["HasPassword", BOOL], ["MaxViews", I], ["Views", I], ["Watermark", BOOL], ["OtpReq", BOOL],
		["NotifyRead", BOOL], ["Status", S(1)], ["EffStatus", S(1)], ["Subject", S(120)], ["Message", STR],
		["CreatedBy", S(12)], ["CreatedByName", S(80)], ["CreatedAt", T], ["DecidedBy", S(12)], ["DecidedAt", T],
		["DocTitle", S(120)], ["DocType", S(20)]]],
	["ShareOpen", [["ShareId", G, 1], ["OpenNo", I, 1], ["At", T], ["Ip", S(45)], ["Result", S(1)], ["Reason", S(10)]]],
	["ShareKpi", [["Id", S(1), 1], ["Active", I], ["External", I], ["Expiring", I], ["OpensWeek", I], ["RecipientsWeek", I],
		["BlockedWeek", I]]],
	["ShareOpenDaily", [["Day", DT, 1], ["Internal", I], ["External", I]]],
	["ShareRules", [["Id", S(1), 1], ["MaxDays", I], ["Domains", S(255)], ["ExtMaxConf", I], ["NoPwMaxConf", I],
		["ApproveConf", I], ["LinksActive", BOOL]]],
	["Notification", [["NotifId", G, 1], ["Uname", S(12)], ["Kind", S(10)], ["Params", STR], ["Link", S(255)], ["CreatedAt", T],
		["IsRead", BOOL]]],
	["NotifCount", [["Uname", S(12), 1], ["Unread", I]]],
	["DocTrack", [["DocId", G, 1], ["EventNo", I, 1], ["At", T], ["Kind", S(10)], ["Uname", S(12)], ["UserName", S(80)],
		["Detail", S(255)], ["OpenCount", I]]],
	["DocTrackSummary", [["DocId", G, 1], ["Holder", S(12)], ["HolderName", S(80)], ["StepName", S(80)], ["HoursInStep", I],
		["SlaHours", I], ["CurVer", I], ["CheckedOutBy", S(12)], ["CheckedOutByName", S(80)]]],
	["DocAccess", [["DocId", G, 1], ["Uname", S(12), 1], ["SourceKind", S(1), 1], ["RoleId", G, 1], ["UserName", S(80)],
		["Actions", S(20)], ["AllActions", BOOL], ["RoleName", S(80)], ["Scope", S(1)], ["ValidTo", DT]]],
	["DocAccessLog", [["LogId", G, 1], ["DocId", G], ["Ts", T], ["Uname", S(12)], ["UserName", S(80)], ["VerNo", I],
		["Action", S(10)]]],
	["UserName", [["Uname", S(12), 1], ["Name", S(80)]]]
];
const COMPLEX = {
	ShareResult: [["ShareId", G], ["Kind", S(1)], ["Recipient", S(241)], ["Status", S(1)], ["Url", S(1024)]]
};
const P = (name, type) => `<Parameter Name="${name}" Type="${type}"/>`;
const it = (set, coll) => `<Parameter Name="_it" Type="${coll ? "Collection(" : ""}${NS}.${set}Type${coll ? ")" : ""}" Nullable="false"/>`;
const self = (set) => `<ReturnType Type="${NS}.${set}Type" Nullable="false"/>`;
const OPS = [
	`<Action Name="createShare" IsBound="true">${it("Share", true)}${P("DocId", G)}${P("Kind", S(1))}${P("Recipients", S(1000))}` +
	`${P("Perm", S(1))}${P("ExpiresAt", T)}${P("Password", S(128))}${P("MaxViews", I)}${P("Watermark", BOOL)}${P("OtpReq", BOOL)}` +
	`${P("NotifyRead", BOOL)}${P("Subject", S(120))}${P("Message", STR)}` +
	`<ReturnType Type="Collection(${NS}.ShareResult)" Nullable="false"/></Action>`,
	`<Action Name="revoke" IsBound="true" EntitySetPath="_it">${it("Share")}${self("Share")}</Action>`,
	`<Action Name="approve" IsBound="true" EntitySetPath="_it">${it("Share")}${self("Share")}</Action>`,
	`<Action Name="reject" IsBound="true" EntitySetPath="_it">${it("Share")}${self("Share")}</Action>`,
	`<Action Name="markRead" IsBound="true" EntitySetPath="_it">${it("Notification")}${self("Notification")}</Action>`,
	`<Action Name="markAllRead" IsBound="true">${it("Notification", true)}</Action>`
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
const metadata = '<?xml version="1.0" encoding="utf-8"?>\n' +
	"<!-- Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test. -->\n" +
	'<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx">\n' +
	`<edmx:DataServices><Schema Namespace="${NS}" Alias="SAP__self" xmlns="http://docs.oasis-open.org/odata/ns/edm">\n` +
	types + OPS.join("\n") + '\n<EntityContainer Name="Container">\n' + sets + "</EntityContainer>\n" +
	"</Schema></edmx:DataServices></edmx:Edmx>\n";

// ---------------------------------------------------------------- veri (prototip)
const guid = (n) => `00000000-0000-0000-0000-${n.toString(16).padStart(12, "0")}`;
const at = (minutes) => new Date(B + minutes * 60000).toISOString().replace(".000Z", ".0000000Z");
const day = (days) => new Date(B + days * 86400000).toISOString().slice(0, 10);
const USERS = { DKARIMOV: "Dilshod Karimov", ARAKHIMOVA: "Aziza Rakhimova", MAYDIN: "Murat Aydın", EPETROVA: "Elena Petrova",
	BTURSUNOV: "Bekzod Tursunov", NSAIDOVA: "Nilufar Saidova", SIVANOV: "Sergey Ivanov", ZKOC: "Zeynep Koç",
	JERGASHEV: "Jasur Ergashev", OSMIRNOVA: "Olga Smirnova", SALIYEV: "Sardor Aliyev", MYUSUPOVA: "Malika Yusupova",
	[ME]: "Test Kullanıcısı" };
// Gezginin sahte belgeleri (zdh.explorer/webapp/localService/data/Document.json) + yalnız başlıkla bilinen bir belge.
const D1 = guid(0xd1), D2 = guid(0xd2), D3 = guid(0xd3), D4 = guid(0xd4), FOLDER = guid(0xf141);
const DOCS = { [D1]: ["Fatura 2026-001", "INVOICE", 1], [D2]: ["Fatura 2026-002", "INVOICE", 1],
	[D3]: ["Sözleşme S-17", "CONTRACT", 2], [D4]: ["Ödeme talimatı · KPT01", "ZFI_PAY", 1] };

// Yorumlar (doc → Yorumlar): Aziza, Murat (@Sergey), Sergey. Saatler Taşkent (UTC+5).
const Comment = [
	["ARAKHIMOVA", "Masraf yerini EN110010 olarak düzelttim, irsaliye ekte.", "", "2026-12-02T06:04:00Z"],
	["MAYDIN", "@Sergey Ivanov tutar sözleşme limitinin üstünde, kontrol eder misiniz?", "SIVANOV", "2026-12-02T09:31:00Z"],
	["SIVANOV", "Ek protokol var, Ekler klasöründe. Uygun.", "", "2026-12-03T03:12:00Z"]
].map(([u, text, mentions, ts], i) => ({ CommentId: guid(0xc0 + i), DocId: D1, Uname: u, CreatedAt: ts.replace("Z", ".0000000Z"),
	Text: text, Mentions: mentions, UserName: USERS[u] }));
// Etiketler anahtar sırasıyla (sistemde de öyle okunur).
const Tag = ["2026-Q4", "bakım"].map((t) => ({ DocId: D1, Tag: t, CreatedBy: "ARAKHIMOVA", CreatedAt: at(-1440) }));
const Favorite = [{ Uname: ME, DocId: D1, CreatedAt: at(-2880) }];
const Follow = [{ Uname: ME, ObjKind: "D", ObjId: D1, CreatedAt: at(-2880) }];
const DocRelation = [{ DocId: D1, RelDocId: D4, RelKind: "Önceki fatura", CreatedBy: "ARAKHIMOVA", CreatedAt: at(-2000) }];
const DocRelated = [[D2, "S", "Satınalma siparişi eki"], [D3, "C", "Bağlı sözleşme"], [D4, "M", "Önceki fatura"]]
	.map(([rel, src, kind]) => ({ DocId: D1, RelDocId: rel, Source: src, RelKind: kind, Title: DOCS[rel][0], Doctype: DOCS[rel][1] }));

// Paylaşımlar (D.shares): [hedef, alıcı, tür, izin, bitiş gün, parola, açılış, durum]
const SHARES = [
	[D1, "legal@navoimetall.uz", "E", "V", 7, true, 6, "A"],
	[FOLDER, "audit@kpmg-example.uz", "L", "D", 2, true, 14, "A"],
	[D2, "SIVANOV", "I", "V", 28, false, 3, "A"],
	[D2, "info@buxoroinvest.uz", "E", "V", 1, false, 1, "A"],
	[D1, "", "L", "V", -5, true, 10, "A"],
	[D3, "tender@samarqandkabel.uz", "E", "D", -13, false, 0, "X"]
];
const Share = SHARES.map(([target, to, kind, perm, days, pw, views, st], i) => ({
	ShareId: guid(0x5a0 + i), TargetKind: target === FOLDER ? "F" : "D", TargetId: target, Kind: kind, Recipient: to, Perm: perm,
	ExpiresAt: at(days * 1440), HasPassword: pw, MaxViews: kind === "I" ? 0 : 20, Views: views, Watermark: kind !== "I",
	OtpReq: kind === "E", NotifyRead: i === 0, Status: st, EffStatus: st === "A" && days < 0 ? "E" : st, Subject: "",
	Message: i === 0 ? "Ek protokol için görüşünüzü rica ederiz." : "", CreatedBy: i % 2 ? "MAYDIN" : "ARAKHIMOVA",
	CreatedByName: USERS[i % 2 ? "MAYDIN" : "ARAKHIMOVA"], CreatedAt: at(days * 1440 - 7 * 1440), DecidedBy: "", DecidedAt: null,
	DocTitle: target === FOLDER ? "SZL-2026-0141 (klasör)" : DOCS[target][0], DocType: target === FOLDER ? "" : DOCS[target][1]
}));
const ShareOpen = [];
Share.forEach((s, i) => {
	for (let n = 1; n <= s.Views; n++) {
		ShareOpen.push({ ShareId: s.ShareId, OpenNo: n, At: at(-n * 97 - i * 13), Ip: `203.0.113.${10 + i * 7 + n}`, Result: "O", Reason: "" });
	}
	if (i === 0 || i === 1 || i === 4) {
		ShareOpen.push({ ShareId: s.ShareId, OpenNo: s.Views + 1, At: at(-30 - i), Ip: "198.51.100.23", Result: "B",
			Reason: i === 4 ? "EXPIRED" : "PASSWORD" });
	}
});
const DocGrant = [{ DocId: D2, Uname: "SIVANOV", UserName: USERS.SIVANOV, Perm: "V", ValidTo: day(28), GrantedBy: "MAYDIN",
	GrantedByName: USERS.MAYDIN, GrantedAt: at(-7 * 1440), ShareId: Share[2].ShareId }];
const ShareKpi = [{ Id: "1", Active: 37, External: 21, Expiring: 4, OpensWeek: 268, RecipientsWeek: 44, BlockedWeek: 3 }];
const ShareOpenDaily = [];
for (let i = 0; i < 14; i++) {
	ShareOpenDaily.push({ Day: day(i - 13), Internal: 12 + (i * 7) % 11, External: 4 + (i * 5) % 9 });
}
const ShareRules = [{ Id: "1", MaxDays: 30, Domains: "*.uz,*.gov.uz", ExtMaxConf: 1, NoPwMaxConf: 0, ApproveConf: 1,
	LinksActive: true }];

// Bildirimler: görev atama, @bahsetme (okunmamış), paylaşım okundu.
const Notification = [
	["TASK", ["Müdür + finans direktörü", DOCS[D1][0]], `tasks?t=${guid(0x7a00)}`, -20, false],
	["MENTION", [DOCS[D1][0], USERS.MAYDIN], `doc/${D1}`, -150, false],
	["SHARE_READ", [DOCS[D1][0], "legal@navoimetall.uz"], `doc/${D1}`, -1430, true]
].map(([kind, params, link, min, read], i) => ({ NotifId: guid(0x40 + i), Uname: ME, Kind: kind, Params: JSON.stringify(params),
	Link: link, CreatedAt: at(min), IsRead: read }));
const NotifCount = [{ Uname: ME, Unread: Notification.filter((n) => !n.IsRead).length }];

// Takip (doc → Takip): olaylar zaman sırasıyla.
const TRACK = [
	["2026-11-28T04:14:00Z", "UPLOAD", "ARAKHIMOVA", "v1 · Fiori", 0],
	["2026-11-28T04:20:00Z", "OPEN", "ARAKHIMOVA", "", 1],
	["2026-11-28T06:02:00Z", "INDEX", "ARAKHIMOVA", "Masraf yeri", 0],
	["2026-11-28T06:03:00Z", "FLOW", "ARAKHIMOVA", "Gelen fatura onayı · v3", 0],
	["2026-11-28T10:47:00Z", "DECIDE", "MAYDIN", "A · Birim müdürü onayı", 0],
	["2026-11-30T08:10:00Z", "VERSION", "ARAKHIMOVA", "v2", 0],
	["2026-12-02T05:30:00Z", "MAIL", "ARAKHIMOVA", "legal@navoimetall.uz", 0],
	["2026-12-02T06:04:00Z", "COMMENT", "ARAKHIMOVA", "", 0],
	["2026-12-02T07:11:00Z", "OPEN", "", "legal@navoimetall.uz", 2],
	["2026-12-02T09:31:00Z", "COMMENT", "MAYDIN", "", 0],
	["2026-12-03T03:12:00Z", "COMMENT", "SIVANOV", "", 0]
];
const DocTrack = TRACK.map(([ts, kind, u, detail, count], i) => ({ DocId: D1, EventNo: i + 1, At: ts.replace("Z", ".0000000Z"),
	Kind: kind, Uname: u, UserName: USERS[u] || "", Detail: detail, OpenCount: count }));
const DocTrackSummary = [D1, D2, D3].map((d, i) => ({ DocId: d, Holder: i ? "" : "SIVANOV", HolderName: i ? "" : USERS.SIVANOV,
	StepName: i ? "" : "Müdür + finans direktörü", HoursInStep: i ? 0 : 22, SlaHours: i ? 0 : 24, CurVer: i === 0 ? 2 : 1,
	CheckedOutBy: "", CheckedOutByName: "" }));

// Kimler erişebilir: rol + kapsam, yönetici tüm eylemler.
const ACCESS = [["ARAKHIMOVA", "R", "RD,UP,CH", "Belge sorumlusu", "U", 0xc4], ["MAYDIN", "R", "RD,SH", "Birim yöneticisi", "U", 0xc3],
	["SIVANOV", "R", "RD", "Finans onaycısı", "A", 0xc5], ["OSMIRNOVA", "R", "RD", "Denetçi", "A", 0xc7],
	["DKARIMOV", "A", "RD,UP,CH,DL,SH", "", "", 0]];
const DocAccess = ACCESS.map(([u, src, acts, role, scope, rid]) => ({ DocId: D1, Uname: u, SourceKind: src,
	RoleId: rid ? guid(rid) : "00000000-0000-0000-0000-000000000000", UserName: USERS[u], Actions: acts,
	AllActions: acts === "RD,UP,CH,DL,SH", RoleName: role, Scope: scope, ValidTo: null }));
// Erişim günlüğü: D.audit'in ilk 7'si (prototip data.js), belgeye uyarlanmış.
const AUDIT = [["17:57", "JERGASHEV", "VIEW"], ["17:53", "ARAKHIMOVA", "UPLOAD"], ["17:47", "SIVANOV", "DENY"],
	["16:30", "JERGASHEV", "DENY"], ["16:49", "DKARIMOV", "PRINT"], ["15:01", "ZKOC", "APPROVE"], ["15:33", "EPETROVA", "PRINT"]];
const DocAccessLog = AUDIT.map(([hm, u, action], i) => {
	const [h, m] = hm.split(":").map(Number);
	return { LogId: guid(0xa10 + i), DocId: D1, Ts: `2026-12-03T${String(h - 5).padStart(2, "0")}:${String(m).padStart(2, "0")}:00.0000000Z`,
		Uname: u, UserName: USERS[u], VerNo: 2, Action: action };
});
const DATA = { Comment, Tag, Favorite, Follow, DocRelation, DocRelated, DocGrant, Share, ShareOpen, ShareKpi, ShareOpenDaily,
	ShareRules, Notification, NotifCount, DocTrack, DocTrackSummary, DocAccess, DocAccessLog,
	UserName: Object.entries(USERS).map(([u, n]) => ({ Uname: u, Name: n })) };

// ---------------------------------------------------------------- eylemler
const HEAD = "// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.\n\"use strict\";\n";
const COMMON = HEAD + `const BASE = Date.parse("${BASE}");
const USERS = ${JSON.stringify(USERS)};
const ME = "${ME}";
const DOCS = ${JSON.stringify(DOCS)};
const iso = (ms) => new Date(ms).toISOString().replace(/\\.(\\d{3})Z$/, ".$10000Z");
function shiftRows(rows, fields, days) {
	const d = Date.now() - BASE;
	return rows.map((r) => {
		const o = Object.assign({}, r);
		for (const f of fields) {
			if (!o[f]) { continue; }
			o[f] = days ? new Date(Date.parse(o[f]) + Math.round(d / 86400000) * 86400000).toISOString().slice(0, 10)
				: iso(Date.parse(o[f]) + d);
		}
		return o;
	});
}
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
let seq = 0;
function newId() {
	seq++;
	return "00000000-0000-0000-0002-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + seq.toString(16).padStart(4, "0");
}
module.exports = { shiftRows, fail, iso, newId, USERS, ME, DOCS };
`;
const files = {
	"Comment.js": `const { shiftRows, fail, iso, newId, USERS, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Comment.json"), ["CreatedAt"]),
	async addEntry(entry) {
		const text = (entry.Text || "").trim();
		if (!text) { fail(this, "109", "Yorum boş olamaz"); }
		if (text.length > 1000) { fail(this, "113", "Yorum en çok 1000 karakter olabilir"); }
		Object.assign(entry, { CommentId: entry.CommentId || newId(), Uname: ME, UserName: USERS[ME], CreatedAt: iso(Date.now()) });
		return this.base.addEntry(entry);
	}
};
`,
	"Tag.js": `const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Tag.json"), ["CreatedAt"]),
	async addEntry(entry) {
		const tag = String(entry.Tag || "");
		if (!tag.trim() || tag !== tag.toLowerCase() || /[#\s]/.test(tag) || tag.length > 40) {
			fail(this, "011", "Etiket geçersiz: " + tag);
		}
		const all = await this.base.getAllEntries();
		if (all.filter((t) => t.DocId === entry.DocId).length >= 20) { fail(this, "110", "Etiket sınırı: belge başına 20"); }
		Object.assign(entry, { Tag: entry.Tag.trim(), CreatedBy: ME, CreatedAt: iso(Date.now()) });
		return this.base.addEntry(entry);
	}
};
`,
	"Favorite.js": `const { shiftRows, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Favorite.json"), ["CreatedAt"]),
	async addEntry(entry) {
		return this.base.addEntry(Object.assign(entry, { Uname: ME, CreatedAt: iso(Date.now()) }));
	}
};
`,
	"Follow.js": `const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Follow.json"), ["CreatedAt"]),
	async addEntry(entry) {
		if (["D", "F"].indexOf(entry.ObjKind) < 0) { fail(this, "040", "Bu nesne takip edilemez"); }
		return this.base.addEntry(Object.assign(entry, { Uname: ME, CreatedAt: iso(Date.now()) }));
	}
};
`,
	"DocRelation.js": `const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./DocRelation.json"), ["CreatedAt"]),
	async addEntry(entry) {
		if (entry.DocId === entry.RelDocId) { fail(this, "111", "Belge kendisiyle ilişkilendirilemez"); }
		Object.assign(entry, { CreatedBy: ME, CreatedAt: iso(Date.now()) });
		const oRelated = await this.base.getEntityInterface("DocRelated");
		await oRelated.addEntry({ DocId: entry.DocId, RelDocId: entry.RelDocId, Source: "M", RelKind: entry.RelKind || "",
			Title: "", Doctype: "" });
		return this.base.addEntry(entry);
	}
};
`,
	"DocGrant.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(shiftRows(require("./DocGrant.json"), ["GrantedAt"]), ["ValidTo"], true) };
`,
	"ShareOpen.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./ShareOpen.json"), ["At"]) };
`,
	"ShareOpenDaily.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./ShareOpenDaily.json"), ["Day"], true) };
`,
	"DocAccessLog.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./DocAccessLog.json"), ["Ts"]) };
`,
	"DocTrack.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./DocTrack.json"), ["At"]) };
`,
	"Notification.js": `const { shiftRows, fail, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Notification.json"), ["CreatedAt"]),
	async executeAction(action, data, keys) {
		if (action.name === "markAllRead") {
			const all = await this.base.getAllEntries();
			for (const n of all.filter((r) => r.Uname === ME && !r.IsRead)) {
				await this.base.updateEntry({ NotifId: n.NotifId }, { IsRead: true });
			}
			return undefined;
		}
		const [row] = await this.base.fetchEntries(keys);
		if (row.Uname !== ME) { fail(this, "040", "Yetkiniz yok"); }
		await this.base.updateEntry(keys, { IsRead: true });
		return Object.assign({}, row, { IsRead: true });
	}
};
`,
	// Okunmamış sayısı bildirimlerden hesaplanır (sistemde de görünüm sayar).
	"NotifCount.js": `const { ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => require("./NotifCount.json"),
	async onAfterRead(data) {
		const oNotif = await this.base.getEntityInterface("Notification");
		const unread = (await oNotif.getAllEntries()).filter((n) => n.Uname === ME && !n.IsRead).length;
		return Array.isArray(data) ? data.map((r) => Object.assign({}, r, { Unread: unread }))
			: Object.assign({}, data, { Unread: unread });
	}
};
`,
	"Share.js": `const { shiftRows, fail, iso, newId, USERS, ME, DOCS } = require("./_common");
const LINK = "https://dochub.example/s/7KQ2-M9XA";
function allowed(email, domains) {
	const host = email.split("@")[1].toLowerCase();
	const list = domains.split(",").map((d) => d.trim().toLowerCase()).filter(Boolean);
	return !list.length || list.some((d) => d.startsWith("*.") ? host === d.slice(2) || host.endsWith(d.slice(1)) : host === d);
}
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Share.json"), ["ExpiresAt", "CreatedAt", "DecidedAt"]),
	async executeAction(action, data, keys) {
		if (action.name === "createShare") {
			// Arka uçla aynı sıra ve iletiler (ZCL_DH_SHARE=>prepare).
			const oRules = await this.base.getEntityInterface("ShareRules");
			const rules = (await oRules.getAllEntries())[0];
			const doc = DOCS[data.DocId];
			if (!doc) { fail(this, "100", "Belgeyi paylaşma izniniz yok"); }
			const external = data.Kind === "E" || data.Kind === "L";
			if (external && !rules.LinksActive) { fail(this, "101", "Dış paylaşım adresi tanımlı değil (SHARE_BASE_URL)"); }
			if (external && doc[2] > rules.ExtMaxConf) { fail(this, "102", "Bu gizlilikteki belge dışarı paylaşılamaz"); }
			const seconds = (Date.parse(data.ExpiresAt) - Date.now()) / 1000;
			if (!(seconds > 0) || (external && seconds > rules.MaxDays * 86400 + 60)) {
				fail(this, "104", "Paylaşım süresi en çok " + rules.MaxDays + " gün");
			}
			if (data.Kind === "L" && doc[2] > rules.NoPwMaxConf && !data.Password) { fail(this, "105", "Bu gizlilikte parola zorunlu"); }
			let to = (data.Recipients || "").split(/[,;\\s]+/).filter(Boolean);
			if (data.Kind === "L") { to = [""]; } else if (!to.length) { fail(this, "106", "Geçerli bir e-posta adresi yazın: "); }
			if (data.Kind === "E") {
				for (const m of to) {
					if (!/^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$/.test(m)) { fail(this, "106", "Geçerli bir e-posta adresi yazın: " + m); }
					if (!allowed(m, rules.Domains)) { fail(this, "103", "Alan adı izinli değil: " + m.split("@")[1]); }
				}
			}
			const result = [];
			for (const r of to) {
				const row = { ShareId: newId(), TargetKind: "D", TargetId: data.DocId, Kind: data.Kind, Recipient: r, Perm: data.Perm,
					ExpiresAt: data.ExpiresAt, HasPassword: !!data.Password, MaxViews: data.MaxViews || 0, Views: 0,
					Watermark: !!data.Watermark, OtpReq: !!data.OtpReq || (data.Kind === "E" && doc[2] > rules.NoPwMaxConf),
					NotifyRead: !!data.NotifyRead, Status: "A", EffStatus: "A", Subject: data.Subject || "", Message: data.Message || "",
					CreatedBy: ME, CreatedByName: USERS[ME], CreatedAt: iso(Date.now()), DecidedBy: "", DecidedAt: null,
					DocTitle: doc[0], DocType: doc[1] };
				await this.base.addEntry(row);
				if (data.Kind === "I") {
					const oGrant = await this.base.getEntityInterface("DocGrant");
					await oGrant.addEntry({ DocId: data.DocId, Uname: r.toUpperCase(), UserName: USERS[r.toUpperCase()] || r,
						Perm: data.Perm, ValidTo: data.ExpiresAt.slice(0, 10), GrantedBy: ME, GrantedByName: USERS[ME],
						GrantedAt: row.CreatedAt, ShareId: row.ShareId });
				}
				result.push({ ShareId: row.ShareId, Kind: row.Kind, Recipient: r, Status: "A", Url: data.Kind === "L" ? LINK : "" });
			}
			return result;
		}
		const [row] = await this.base.fetchEntries(keys);
		let patch;
		if (action.name === "revoke") {
			if (row.CreatedBy !== ME && row.CreatedBy !== "ARAKHIMOVA" && row.CreatedBy !== "MAYDIN") {
				fail(this, "100", "Belgeyi paylaşma izniniz yok");
			}
			patch = { Status: "X", EffStatus: "X" };
		} else {
			if (row.Status !== "P") { fail(this, "108", "Yalnız birim yöneticisi onaylayabilir"); }
			const st = action.name === "approve" ? "A" : "J";
			patch = { Status: st, EffStatus: st, DecidedBy: ME, DecidedAt: iso(Date.now()) };
		}
		await this.base.updateEntry(keys, patch);
		return Object.assign({}, row, patch);
	}
};
`
};

// Gezgin: ana servisin Document'i için teslim al / teslim et (kalıcı veri Document.json'da kalır).
const EXPLORER_DOC = HEAD + `const ME = "KAGAN";
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
module.exports = {
	getInitialDataSet: () => require("./Document.json"),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		let patch;
		if (action.name === "checkOut") {
			if (row.CheckedOutBy) { fail(this, "098", "Belge zaten teslim alındı"); }
			patch = { CheckedOutBy: ME, CheckedOutByName: "Kağan", CheckedOutByMe: true,
				CheckedOutAt: new Date().toISOString().replace(/\\.(\\d{3})Z$/, ".$10000Z") };
		} else if (action.name === "checkIn") {
			if (!row.CheckedOutBy) { fail(this, "099", "Belge teslim alınmamış"); }
			patch = { CheckedOutBy: "", CheckedOutByName: "", CheckedOutByMe: false, CheckedOutAt: null };
		} else {
			return data;
		}
		await this.base.updateEntry(keys, patch);
		return Object.assign({}, row, patch);
	}
};
`;

// ---------------------------------------------------------------- yazım
for (const OUT of OUTS) {
	rmSync(OUT, { recursive: true, force: true });
	mkdirSync(join(OUT, "data"), { recursive: true });
	writeFileSync(join(OUT, "metadata.xml"), metadata);
	for (const [name, rows] of Object.entries(DATA)) {
		writeFileSync(join(OUT, "data", `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
	}
	writeFileSync(join(OUT, "data", "_common.js"), COMMON);
	for (const [name, body] of Object.entries(files)) {
		writeFileSync(join(OUT, "data", name), HEAD + body);
	}
}
writeFileSync("zdh.explorer/webapp/localService/data/Document.js", EXPLORER_DOC);
console.log(`${OUTS.join(", ")} yazıldı (${Object.keys(DATA).length} küme); zdh.explorer Document.js`);
