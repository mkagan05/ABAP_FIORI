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
	["ShareOpen", [["ShareId", G, 1], ["OpenNo", I, 1], ["OpenedAt", T], ["Ip", S(45)], ["Outcome", S(1)], ["Reason", S(10)]]],
	["ShareKpi", [["Id", S(1), 1], ["Active", I], ["ExternalCount", I], ["Expiring", I], ["OpensWeek", I], ["RecipientsWeek", I],
		["BlockedWeek", I]]],
	["ShareOpenDaily", [["StatDate", DT, 1], ["Internal", I], ["ExternalCount", I]]],
	["ShareRules", [["Id", S(1), 1], ["MaxDays", I], ["Domains", S(255)], ["ExtMaxConf", I], ["NoPwMaxConf", I],
		["ApproveConf", I], ["LinksActive", BOOL], ["DefaultDays", I]]],
	["Notification", [["NotifId", G, 1], ["Uname", S(12)], ["Kind", S(10)], ["Params", STR], ["Link", S(255)], ["CreatedAt", T],
		["IsRead", BOOL]]],
	["NotifCount", [["Uname", S(12), 1], ["Unread", I]]],
	["DocTrack", [["DocId", G, 1], ["EventNo", I, 1], ["EventAt", T], ["Kind", S(10)], ["Uname", S(12)], ["UserName", S(80)],
		["Detail", S(255)], ["OpenCount", I]]],
	["DocTrackSummary", [["DocId", G, 1], ["Holder", S(12)], ["HolderName", S(80)], ["StepName", S(80)], ["HoursInStep", I],
		["SlaHours", I], ["CurVer", I], ["CheckedOutBy", S(12)], ["CheckedOutByName", S(80)]]],
	["DocAccess", [["DocId", G, 1], ["Uname", S(12), 1], ["SourceKind", S(1), 1], ["RoleId", G, 1], ["UserName", S(80)],
		["Actions", S(20)], ["AllActions", BOOL], ["RoleName", S(80)], ["Scope", S(1)], ["ValidTo", DT]]],
	["DocAccessLog", [["LogId", G, 1], ["DocId", G], ["Ts", T], ["Uname", S(12)], ["UserName", S(80)], ["VerNo", I],
		["Action", S(10)]]],
	["UserName", [["Uname", S(12), 1], ["Name", S(80)]]],
	// M4: işaretler, izlenen değişiklikler, paragraf metni, inceleme sürümleri, belge çalışma durumu
	["Markup", [["MarkId", G, 1], ["DocId", G], ["VerNo", I], ["PageNo", I], ["Kind", S(1)], ["Geom", STR], ["Color", S(7)],
		["Text", STR], ["Stamp", S(10)], ["CreatedBy", S(12)], ["CreatedAt", T], ["CreatedByName", S(80)],
		["IsMine", BOOL]]],
	["DocChange", [["DocId", G, 1], ["VerNo", I, 1], ["ChangeId", S(20), 1], ["Kind", S(1)], ["Author", S(80)], ["ChangedAt", T],
		["Text", STR], ["Para", I]]],
	["DocText", [["DocId", G, 1], ["VerNo", I, 1], ["ParaNo", I, 1], ["Text", STR]]],
	["CollabVersion", [["DocId", G, 1], ["VerNo", I, 1], ["VerLabel", S(10)], ["IsInterim", BOOL], ["IsLocked", BOOL],
		["IsCurrent", BOOL], ["Note", S(255)], ["FileName", S(255)], ["UploadedBy", S(12)], ["UploadedByName", S(80)],
		["UploadedAt", T]]],
	// M7d: kayıtlı aramalar (ZDH_SAVED_SRCH); ölçüt JSON {q, repo, type, sector, status, conds}
	["SavedSearch", [["SrchId", G, 1], ["Uname", S(12)], ["Name", S(60)], ["Criteria", STR], ["Shared", BOOL], ["CreatedAt", T]]],
	["DocWork", [["DocId", G, 1], ["CurVer", I], ["VerLabel", S(10)], ["CheckedOutBy", S(12)], ["CheckedOutByName", S(80)],
		["FinalLocked", BOOL], ["EditSession", BOOL], ["FileKind", S(5)], ["PendingChanges", I], ["CanEdit", BOOL],
		["InFinalFlow", BOOL]]]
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
const D1 = guid(0xd1), D2 = guid(0xd2), D3 = guid(0xd3), D4 = guid(0xd4), D5 = guid(0xd5), FOLDER = guid(0xf141);
const DOCS = { [D1]: ["Fatura 2026-001", "INVOICE", 1], [D2]: ["Fatura 2026-002", "INVOICE", 1],
	[D3]: ["Sözleşme S-17", "CONTRACT", 2], [D4]: ["Ödeme talimatı · KPT01", "ZFI_PAY", 1],
	[D5]: ["SZL-2026-0219 · Buxoro Invest", "CONTRACT", 1] };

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
	CreatedByName: USERS[i % 2 ? "MAYDIN" : "ARAKHIMOVA"], CreatedAt: at(-(i + 1) * 1440 - 30), DecidedBy: "", DecidedAt: null,
	DocTitle: target === FOLDER ? "SZL-2026-0141" : DOCS[target][0], DocType: target === FOLDER ? "" : DOCS[target][1]
}));
const ShareOpen = [];
Share.forEach((s, i) => {
	for (let n = 1; n <= s.Views; n++) {
		ShareOpen.push({ ShareId: s.ShareId, OpenNo: n, OpenedAt: at(-n * 97 - i * 13), Ip: `203.0.113.${10 + i * 7 + n}`, Outcome: "O", Reason: "" });
	}
	if (i === 0 || i === 1 || i === 4) {
		ShareOpen.push({ ShareId: s.ShareId, OpenNo: s.Views + 1, OpenedAt: at(-30 - i), Ip: "198.51.100.23", Outcome: "B",
			Reason: i === 4 ? "EXPIRED" : "PASSWORD" });
	}
});
const DocGrant = [{ DocId: D2, Uname: "SIVANOV", UserName: USERS.SIVANOV, Perm: "V", ValidTo: day(28), GrantedBy: "MAYDIN",
	GrantedByName: USERS.MAYDIN, GrantedAt: at(-7 * 1440), ShareId: Share[2].ShareId }];
const ShareKpi = [{ Id: "1", Active: 37, ExternalCount: 21, Expiring: 4, OpensWeek: 268, RecipientsWeek: 44, BlockedWeek: 3 }];
const ShareOpenDaily = [];
for (let i = 0; i < 14; i++) {
	ShareOpenDaily.push({ StatDate: day(i - 13), Internal: 12 + (i * 7) % 11, ExternalCount: 4 + (i * 5) % 9 });
}
const ShareRules = [{ Id: "1", MaxDays: 30, Domains: "*.uz,*.gov.uz", ExtMaxConf: 1, NoPwMaxConf: 0, ApproveConf: 1,
	LinksActive: true, DefaultDays: 7 }];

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
const DocTrack = TRACK.map(([ts, kind, u, detail, count], i) => ({ DocId: D1, EventNo: i + 1, EventAt: ts.replace("Z", ".0000000Z"),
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
// ---------------------------------------------------------------- M4: işaretleme ve belge inceleme
// D1 (PDF, v2) 1. sayfasında üç işaret: sarı vurgu (tutar satırı), not, GÖRÜLDÜ damgası.
const Markup = [
	["H", { x: 0.12, y: 0.41, w: 0.46, h: 0.035 }, "#FFD400", "", "", "ARAKHIMOVA", -300],
	["N", { x: 0.71, y: 0.43 }, "#E9730C", "KDV tutarı kontrol edilsin", "", "MAYDIN", -200],
	["S", { x: 0.64, y: 0.08 }, "#00A3A3", "", "SEEN", "SIVANOV", -60]
].map(([kind, geom, color, text, stamp, u, min], i) => ({ MarkId: guid(0xb10 + i), DocId: D1, VerNo: 2, PageNo: 1, Kind: kind,
	Geom: JSON.stringify(geom), Color: color, Text: text, Stamp: stamp, CreatedBy: u, CreatedAt: at(min), CreatedByName: USERS[u] }));
// SZL-2026-0219 (D5): prototip "Belge inceleme". v0.4 Hukuk turu 2 çalışma kopyası; c1–c6 kabul bekler.
const EXT = "Buxoro Invest (dış)";
const CHG = [
	["c1", 2, "D", "30 (otuz)", USERS.ZKOC, -180],
	["c2", 2, "I", "45 (kırk beş)", USERS.ZKOC, -179],
	["c3", 3, "I", " Gecikme cezası, sözleşme bedelinin %10'unu aşamaz.", EXT, -1320],
	["c4", 4, "D", "Taşkent Ticaret Mahkemesi", USERS.ZKOC, -170],
	["c5", 4, "I", "Taşkent Uluslararası Tahkim Merkezi (TIAC)", USERS.ZKOC, -169],
	["c6", 5, "I", " Kişisel veriler Özbekistan Kişisel Veriler Kanunu'na uygun işlenir.", USERS.MAYDIN, -90]
];
const DocChange = CHG.map(([id, para, kind, text, author, min]) => ({ DocId: D5, VerNo: 4, ChangeId: id, Kind: kind,
	Author: author, ChangedAt: at(min), Text: text, Para: para }));
const PARAS = [
	["Madde 1 · Konu", "Satıcı, ekteki şartnameye uygun 2.400 adet beton blok ve montaj hizmetini Alıcı'ya teslim eder."],
	["Madde 4 · Ödeme", "Alıcı, faturanın tebliğinden itibaren {c1}{c2} gün içinde ödemeyi Satıcı'nın banka hesabına yapar."],
	["Madde 7 · Gecikme", "Teslimin gecikmesi halinde Satıcı, geciken her gün için sözleşme bedelinin %0,1'i oranında ceza öder.{c3}"],
	["Madde 11 · Uyuşmazlıklar", "Bu sözleşmeden doğan uyuşmazlıklarda {c4}{c5} yetkilidir."],
	["Madde 12 · Gizlilik", "Taraflar sözleşme kapsamında edindikleri bilgileri üçüncü kişilerle paylaşmaz.{c6}"]
];
// v0.3: değişiklikler öncesi (silinenler yerinde, eklenenler yok); v0.4: kabul edilmiş görünüm (sunucu paragraphs gibi).
const paraText = (accepted) => PARAS.map(([head, body]) => head + "\n" + body.replace(/\{(c\d)\}/g, (_, id) => {
	const c = CHG.find((x) => x[0] === id);
	return (c[2] === "I") === accepted ? c[3] : "";
}));
const DocText = [3, 4].flatMap((ver) => paraText(ver === 4).map((text, i) => ({ DocId: D5, VerNo: ver, ParaNo: i + 1, Text: text })));
const VERS = [["v0.1", "BTURSUNOV", "İlk taslak (satış)", "2026-12-01T05:12:00Z"],
	["v0.2", "ZKOC", "Hukuk turu 1 · 7 değişiklik kabul edildi", "2026-12-01T11:40:00Z"],
	["v0.3", "BTURSUNOV", "Karşı taraf görüşü · 1 öneri, 3 yorum", "2026-12-02T09:05:00Z"],
	["v0.4", "ZKOC", "Hukuk turu 2 · çalışma kopyası", "2026-12-03T04:20:00Z"]];
const CollabVersion = VERS.map(([label, u, note, ts], i) => ({ DocId: D5, VerNo: i + 1, VerLabel: label, IsInterim: true,
	IsLocked: false, IsCurrent: i === 3, Note: note, FileName: "SZL-2026-0219.docx", UploadedBy: u, UploadedByName: USERS[u],
	UploadedAt: ts.replace("Z", ".0000000Z") }));
const work = (doc, ver, label, kind, extra) => Object.assign({ DocId: doc, CurVer: ver, VerLabel: label, CheckedOutBy: "",
	CheckedOutByName: "", FinalLocked: false, EditSession: false, FileKind: kind, PendingChanges: 0, CanEdit: true,
	InFinalFlow: false }, extra || {});
const DocWork = [work(D1, 2, "v2.0", "PDF"), work(D2, 1, "v1.0", "PDF"),
	work(D3, 1, "v1.0", "OTHER", { CheckedOutBy: "SIVANOV", CheckedOutByName: USERS.SIVANOV }),
	work(D5, 4, "v0.4", "DOCX", { PendingChanges: CHG.length, InFinalFlow: true })];

// Prototipin dört kayıtlı araması (screens.js data-sq), paylaşılan.
const SAVED = [["Akıştaki faturalar", { type: "ZFI_INV", status: "F" }], ["Hukuki sözleşmeler", { type: "ZLG_CTR" }],
	["Taslak belgeler", { status: "D" }], ["Personel özlük", { type: "ZHR_PER" }]];
const SavedSearch = SAVED.map(([name, c], i) => ({ SrchId: guid(0x5500 + i + 1), Uname: "MAYDIN", Name: name,
	Criteria: JSON.stringify(Object.assign({ q: "", repo: "", type: "", sector: "", status: "", conds: [] }, c)), Shared: true,
	CreatedAt: at(-10000 + i) }));
const DATA = { SavedSearch, Comment, Tag, Favorite, Follow, DocRelation, DocRelated, DocGrant, Share, ShareOpen, ShareKpi, ShareOpenDaily,
	ShareRules, Notification, NotifCount, DocTrack, DocTrackSummary, DocAccess, DocAccessLog,
	UserName: Object.entries(USERS).map(([u, n]) => ({ Uname: u, Name: n })),
	Markup, DocChange, DocText, CollabVersion, DocWork };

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
	"Favorite.js": `const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Favorite.json"), ["CreatedAt"]),
	async addEntry(entry) {
		// Sunucu validateOwn: anahtardaki kullanıcı oturum kullanıcısı değilse 040.
		if (entry.Uname !== ME) { fail(this, "040", "Bu işlem için yetkiniz yok"); }
		return this.base.addEntry(Object.assign(entry, { CreatedAt: iso(Date.now()) }));
	}
};
`,
	"SavedSearch.js": `const { shiftRows, fail, iso, newId, ME } = require("./_common");
// ZBP_R_DH_SAVEDSEARCH gibi: kişi kendi aramasını ekler ve siler; kendi ve paylaşılan aramaları görür.
module.exports = {
	getInitialDataSet: () => shiftRows(require("./SavedSearch.json"), ["CreatedAt"]),
	async getAllEntries(req) {
		return ((await this.base.getAllEntries(req)) || []).filter((r) => r.Uname === ME || r.Shared);
	},
	async addEntry(entry) {
		const name = String(entry.Name || "").trim();
		if (!name) { fail(this, "168", "Name alanı boş"); }
		if (String(entry.Criteria || "").length > 4000) { fail(this, "011", "Criteria alanı için geçersiz değer"); }
		return this.base.addEntry(Object.assign(entry, { SrchId: entry.SrchId || newId(), Name: name, Uname: ME,
			Shared: !!entry.Shared, CreatedAt: iso(Date.now()) }));
	},
	async removeEntry(keys) {
		const [row] = (await this.base.fetchEntries(keys)) || [];
		if (row && row.Uname !== ME) { fail(this, "040", "Bu işlem için yetkiniz yok"); }
		return this.base.removeEntry(keys);
	}
};
`,
	"Follow.js": `const { shiftRows, fail, iso, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Follow.json"), ["CreatedAt"]),
	async addEntry(entry) {
		if (["D", "F"].indexOf(entry.ObjKind) < 0) { fail(this, "040", "Bu nesne takip edilemez"); }
		// ZR_DH_Follow: Uname anahtar ve zorunlu; yalnız kendi satırı (validate_own 040).
		if (entry.Uname !== ME) { fail(this, "040", "Yalnız kendi takibiniz eklenebilir"); }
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
module.exports = { getInitialDataSet: () => shiftRows(require("./ShareOpen.json"), ["OpenedAt"]) };
`,
	"ShareOpenDaily.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./ShareOpenDaily.json"), ["StatDate"], true) };
`,
	"DocAccessLog.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./DocAccessLog.json"), ["Ts"]) };
`,
	// İşaretler: belgeyi gören ekler; günceller ve siler yalnız sahibi (sunucuda yönetici de siler).
	"Markup.js": `const { shiftRows, fail, iso, newId, USERS, ME } = require("./_common");
const KINDS = { H: ["x", "y", "w", "h"], N: ["x", "y"], S: ["x", "y"], D: ["pts"] };
function check(base, m) {
	if (!(m.PageNo >= 1)) { fail(base, "130", "İşaret geçersiz: PAGE"); }
	if (!KINDS[m.Kind]) { fail(base, "130", "İşaret geçersiz: KIND"); }
	let g;
	try { g = JSON.parse(m.Geom || ""); } catch (e) { fail(base, "130", "İşaret geçersiz: GEOM"); }
	const nums = m.Kind === "D" ? [].concat.apply([], g.pts || []) : KINDS[m.Kind].map((k) => g[k]);
	if ((m.Kind === "D" && !((g.pts || []).length >= 2 && g.pts.length <= 500)) ||
		nums.some((n) => typeof n !== "number" || n < 0 || n > 1)) { fail(base, "130", "İşaret geçersiz: GEOM"); }
	if ((m.Text || "").length > 500) { fail(base, "130", "İşaret geçersiz: TEXT"); }
}
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Markup.json"), ["CreatedAt"]).map((m) => Object.assign(m, { IsMine: m.CreatedBy === ME })),
	async addEntry(entry) {
		check(this, entry);
		Object.assign(entry, { MarkId: entry.MarkId || newId(), CreatedBy: ME, CreatedByName: USERS[ME], CreatedAt: iso(Date.now()),
			IsMine: true });
		return this.base.addEntry(entry);
	},
	async updateEntry(keys, data) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.CreatedBy !== ME) { fail(this, "131", "Yalnız işareti ekleyen ya da yönetici silebilir"); }
		check(this, Object.assign({}, row, data));
		return this.base.updateEntry(keys, data);
	},
	async removeEntry(keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (row && row.CreatedBy !== ME) { fail(this, "131", "Yalnız işareti ekleyen ya da yönetici silebilir"); }
		return this.base.removeEntry(keys);
	}
};
`,
	"DocChange.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./DocChange.json"), ["ChangedAt"]) };
`,
	// Arka uç (ZCL_DH_Q_COLLAB) tek sürümün paragraflarını döndürür: "VerNo eq n" süzgeci varsa o sürüm, yoksa
	// belgenin geçerli (en yüksek) sürümü. Sahte servis de öyle davranır ki ekran sürümleri ayrı ayrı okusun.
	"DocText.js": `module.exports = {
	getInitialDataSet: () => require("./DocText.json"),
	async getAllEntries(odataRequest) {
		const all = await this.base.getAllEntries(odataRequest);
		const url = odataRequest && odataRequest.url ? decodeURIComponent(String(odataRequest.url)) : "";
		if (!url) { return all; }
		const asked = /VerNo eq (\\d+)/.exec(url);
		const cur = {};
		for (const r of all) { cur[r.DocId] = Math.max(cur[r.DocId] || 0, r.VerNo); }
		return all.filter((r) => r.VerNo === (asked ? Number(asked[1]) : cur[r.DocId]));
	}
};
`,
	"CollabVersion.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./CollabVersion.json"), ["UploadedAt"]) };
`,
	"DocTrack.js": `const { shiftRows } = require("./_common");
module.exports = { getInitialDataSet: () => shiftRows(require("./DocTrack.json"), ["EventAt"]) };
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

// Gezgin: ana servisin Document'i için teslim al / teslim et ve M4 eylemleri (kalıcı veri Document.json'da kalır).
// editOnline sahte OnlyOffice'i (test/fakeOnlyOffice/api.js) döner; decideChanges ve forceSave işbirliği servisindeki
// (ui5.yaml alias: collab) DocChange, CollabVersion, DocText ve DocWork kümelerini günceller.
const EXPLORER_DOC = HEAD + `const ME = "KAGAN";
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
			if (!/\\.docx$/i.test(cur.FileName || "")) { fail(this, "134", "Bu dosyada değişiklik izleme yok"); }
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
