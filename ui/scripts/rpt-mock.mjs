// zdh.main sahte rapor servisi (ZUI_DH_RPT): $metadata + veri. Rakamlar prototip data.js'ten
// (docs/prototip-envanteri.md: dash, reports). Üretilir; elle düzenlemeyin.
// Çalıştır (ui/): node scripts/rpt-mock.mjs
import { writeFileSync, mkdirSync, rmSync } from "node:fs";
import { join } from "node:path";
const OUT = "zdh.main/webapp/localService/rpt";
const NS = "com.sap.gateway.srvd.zui_dh_rpt.v0001";
const G = "Edm.Guid", I = "Edm.Int32", L = "Edm.Int64", B = "Edm.Boolean", T = "Edm.DateTimeOffset";
const S = (n) => `Edm.String" MaxLength="${n}`;
const D = (p, s) => `Edm.Decimal" Precision="${p}" Scale="${s}`;
const FILTERS = [["FromMonth", S(6)], ["ToMonth", S(6)], ["SectorId", G], ["RepoId", S(10)], ["Doctype", S(20)]];
// [ad, alanlar([ad, tür, anahtar?]), süzgeç alanları?]
const SETS = [
	["KpiSnap", [["SnapDate", "Edm.Date", 1], ["Kpi", S(10), 1], ["Value", D(31, 4)]]],
	["RecentActivity", [["LogId", G, 1], ["Uname", S(12), 1], ["Ts", T], ["Actor", S(12)], ["ActorName", S(80)],
		["Action", S(10)], ["DocId", G], ["Title", S(120)], ["Doctype", S(20)]]],
	["RptVolume", [["YearMonth", S(6), 1], ["RepoId", S(10), 1], ["Doctype", S(20), 1], ["DocCount", I]], true],
	["RptRepo", [["RepoId", S(10), 1], ["DocCount", I], ["Bytes", L], ["GrowthPct", D(9, 1)]], true],
	["RptSector", [["SectorId", G, 1], ["Doctype", S(20), 1], ["SectorText", S(80)], ["DocCount", I]], true],
	["RptUnit", [["SectorId", G, 1], ["OrgId", G, 1], ["SectorText", S(80)], ["OrgText", S(80)], ["DocCount", I],
		["MonthCount", I]], true],
	["RptActivity", [["Weekday", "Edm.Byte", 1], ["HourOfDay", "Edm.Byte", 1], ["Views", I], ["Downloads", I]], true],
	["RptActivityUser", [["Uname", S(12), 1], ["Name", S(80)], ["Views", I], ["Downloads", I], ["Uploads", I]], true],
	["RptQuality", [["Doctype", S(20), 1], ["DocCount", I], ["Missing", I], ["Ratio", D(7, 2)]], true],
	["RptRetention", [["CalYear", S(4), 1], ["Doctype", S(20), 1], ["Destroy", I], ["Review", I]], true],
	["RptSecurity", [["YearMonth", S(6), 1], ["Denied", I]], true],
	["RptSla", [["StepName", S(80), 1], ["AvgHours", D(11, 1)], ["SlaHours", I], ["LatePct", D(7, 1)], ["Done", I]], true],
	["RptServerMs", [["StatDate", "Edm.Date", 1], ["ServerId", S(20), 1], ["AvgMs", I], ["Calls", I]]],
	["Dash", [["Uname", S(12), 1], ["Hidden", "Edm.String"]]],
	["ReportSub", [["SubId", G, 1], ["Uname", S(12)], ["Report", S(10)], ["Filter", "Edm.String"], ["Weekday", "Edm.Byte"],
		["SendHour", "Edm.Byte"], ["Active", B]]],
	["OrgName", [["OrgId", G, 1], ["Text", S(80)]]],
	["DocTypeName", [["Doctype", S(20), 1], ["Text", S(80)]]],
	// Repo taslaklı BO'nun (ZC_DH_Repo) izdüşümüdür: gerçek serviste anahtar (RepoId, IsActiveEntity); okurken etkin kayıt süzülür.
	["Repo", [["RepoId", S(10), 1], ["IsActiveEntity", B, 1], ["Descr", S(60)], ["StorageKind", S(2)], ["Active", B]]]
];
let types = "", sets = "";
for (const [name, props0, filters] of SETS) {
	const own = new Set(props0.map((p) => p[0]));
	const props = props0.concat(filters ? FILTERS.filter((f) => !own.has(f[0])) : []);
	const keys = props.filter((p) => p[2]).map((p) => `<PropertyRef Name="${p[0]}"/>`).join("");
	const body = props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"${p[2] ? ' Nullable="false"' : ""}/>`).join("");
	types += `<EntityType Name="${name}Type"><Key>${keys}</Key>${body}</EntityType>\n`;
	sets += `<EntitySet Name="${name}" EntityType="${NS}.${name}Type"/>\n`;
}
const metadata = '<?xml version="1.0" encoding="utf-8"?>\n' +
	"<!-- Üretildi: ui/scripts/rpt-mock.mjs. Yalnız yerel test. -->\n" +
	'<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx">\n' +
	`<edmx:DataServices><Schema Namespace="${NS}" Alias="SAP__self" xmlns="http://docs.oasis-open.org/odata/ns/edm">\n` +
	types + '<EntityContainer Name="Container">\n' + sets + "</EntityContainer>\n" +
	"</Schema></edmx:DataServices></edmx:Edmx>\n";

// ---------------------------------------------------------------- veri (prototip)
const guid = (n) => `00000000-0000-0000-0000-${n.toString(16).padStart(12, "0")}`;
// Hacim ve güvenlik: bu yılın 12 ayı (rapor varsayılanı: bugün dahil son 12 ay).
const MONTHS = ["202601", "202602", "202603", "202604", "202605", "202606", "202607", "202608", "202609", "202610", "202611", "202612"];
// KPI görüntüleri: önceki 12 ay sonu + bugün.
const SNAP_MONTHS = ["202512", "202601", "202602", "202603", "202604", "202605", "202606", "202607", "202608", "202609", "202610", "202611"];
const SECTORS = [["EN", "Enerji"], ["IN", "İnşaat"], ["TX", "Tekstil"], ["LG", "Lojistik"], ["HQ", "Merkez"]]
	.map(([code, text], i) => ({ id: guid(0xa0 + i), code, text }));
const UNITS = [["EN", "Muhasebe"], ["EN", "Satınalma"], ["EN", "Hukuk"], ["IN", "Satış"], ["IN", "İnsan kaynakları"],
	["IN", "Proje ve teknik"], ["TX", "Muhasebe"], ["TX", "Hukuk"], ["LG", "Satınalma"], ["LG", "İnsan kaynakları"],
	["HQ", "Finans"], ["HQ", "Bilgi teknolojileri"], ["HQ", "İç denetim"]]
	.map(([sec, text], j) => ({ id: guid(0xb0 + j), sector: SECTORS.find((s) => s.code === sec), text }));
// [id, ad, depo, belge, eksik, saklama işlemi]
const TYPES = [["ZFI_INV", "Gelen fatura", "Z1", 402100, 512, "R"], ["ZFI_PAY", "Ödeme belgesi", "Z1", 80200, 96, "R"],
	["ZSD_CTR", "Satış sözleşmesi", "Z2", 126900, 214, "K"], ["ZMM_PO", "Satınalma siparişi eki", "Z3", 211400, 288, "R"],
	["ZHR_PER", "Personel özlük belgesi", "Z4", 98200, 77, "K"], ["ZLG_CTR", "Hukuki sözleşme", "Z5", 18730, 16, "K"],
	["ZDM_DRW", "Teknik çizim", "DM", 347000, 0, "M"]];
// [id, ad, GB, belge, aylık büyüme %]
const REPOS = [["Z1", "Finans belgeleri", 812, 482300, 3.1], ["Z2", "Satış belgeleri", 214, 126900, 2.2],
	["Z3", "Satınalma belgeleri", 298, 211400, 2.6], ["Z4", "Personel özlük", 176, 98200, 1.4],
	["Z5", "Hukuk ve sözleşmeler", 64, 18730, 0.9], ["DM", "Teknik çizimler (DMS)", 908, 347000, 4.0]];
const INFLOW = {
	Z1: [13.1, 13.6, 14.2, 13.4, 14.8, 15.2, 14.1, 14.9, 15.6, 15.3, 15.9, 16.4], Z2: [3.1, 3.3, 3.5, 3.2, 3.6, 3.9, 3.4, 3.7, 3.9, 3.8, 4.0, 4.2],
	Z3: [5.4, 5.6, 6.0, 5.5, 6.1, 6.3, 5.9, 6.2, 6.5, 6.4, 6.6, 6.9], Z4: [1.6, 1.7, 2.4, 1.8, 1.9, 2.0, 1.7, 2.6, 2.1, 1.9, 2.0, 2.1],
	Z5: [0.4, 0.5, 0.5, 0.4, 0.6, 0.6, 0.5, 0.6, 0.6, 0.7, 0.6, 0.7], DM: [6.9, 7.1, 7.4, 7.0, 7.6, 7.9, 7.3, 7.8, 8.1, 7.9, 8.3, 8.6]
};
const GB = 1024 ** 3;
const sum = (a) => a.reduce((x, y) => x + y, 0);

// Ay sonu görüntüleri + bugün (08.12.2026)
const SP = {
	DOCS: [1110, 1131, 1150, 1170, 1186, 1203, 1219, 1234, 1248, 1261, 1272, 1284].map((v) => v * 1000),
	BYTES: [1.9, 1.95, 2.0, 2.05, 2.1, 2.14, 2.19, 2.24, 2.28, 2.32, 2.37, 2.41].map((v) => Math.round(v * 1024 * GB)),
	UPLM: [29, 31, 33, 30, 34, 36, 32, 35, 37, 36, 36.6, 38.9].map((v) => Math.round(v * 1000)),
	MISS: [1800, 1720, 1650, 1600, 1510, 1490, 1420, 1380, 1330, 1290, 1240, 1203],
	PEND: [120, 131, 118, 140, 152, 139, 128, 133, 149, 160, 151, 146],
	SLA: [94, 95.1, 93.8, 92, 91.4, 93.3, 94.2, 93.6, 92.1, 91.7, 92.8, 92.4]
};
const monthEnd = (m) => new Date(Date.UTC(+m.slice(0, 4), +m.slice(4), 0)).toISOString().slice(0, 10);
const KpiSnap = [];
for (const [kpi, values] of Object.entries(SP)) {
	SNAP_MONTHS.forEach((m, i) => KpiSnap.push({ SnapDate: monthEnd(m), Kpi: kpi, Value: values[i] }));
	const today = { DOCS: 1284530, BYTES: Math.round(2.42 * 1024 * GB), UPLM: 9840, MISS: 1203, PEND: 146, SLA: 92.4 }[kpi];
	KpiSnap.push({ SnapDate: "2026-12-08", Kpi: kpi, Value: today });
}

const RptVolume = [];
for (const [repo, series] of Object.entries(INFLOW)) {
	const types = TYPES.filter((t) => t[2] === repo);
	const total = sum(types.map((t) => t[3]));
	MONTHS.forEach((m, i) => types.forEach((t) => RptVolume.push({
		YearMonth: m, RepoId: repo, Doctype: t[0], DocCount: Math.round(series[i] * 1000 * t[3] / total)
	})));
}
const RptRepo = REPOS.map(([id, , gb, docs, growth]) => ({ RepoId: id, DocCount: docs, Bytes: gb * GB, GrowthPct: growth }));
const MATRIX = { HQ: [30, 12, 61, 8, 9, 0, 0], LG: [8, 2, 18, 41, 6, 0, 0], TX: [5, 9, 14, 66, 3, 5, 0], IN: [9, 3, 70, 22, 32, 2, 347], EN: [10, 2, 49, 54, 12, 4, 0] };
const RptSector = [];
for (const s of SECTORS) {
	TYPES.forEach((t, i) => MATRIX[s.code][i] && RptSector.push({ SectorId: s.id, Doctype: t[0], SectorText: s.text, DocCount: MATRIX[s.code][i] * 1000 }));
}
const RptUnit = UNITS.map((u, j) => ({
	SectorId: u.sector.id, OrgId: u.id, SectorText: u.sector.text, OrgText: u.text,
	DocCount: 42000 + (j * 13711) % 90000, MonthCount: 900 + (j * 377) % 2400
}));
const RptActivity = [];
for (let d = 1; d <= 7; d++) {
	const w = d <= 5 ? 1 : 0.15;
	for (let h = 0; h < 24; h++) {
		const v = Math.round(w * 400 * Math.max(0.03, Math.sin((h - 7) / 3.6)) + (h * d) % 13);
		RptActivity.push({ Weekday: d, HourOfDay: h, Views: Math.round(v * 0.8), Downloads: v - Math.round(v * 0.8) });
	}
}
const USERS = [["DKARIMOV", "Dilshod Karimov"], ["ARAKHIMOVA", "Aziza Rakhimova"], ["MAYDIN", "Murat Aydın"],
	["EPETROVA", "Elena Petrova"], ["BTURSUNOV", "Bekzod Tursunov"], ["NSAIDOVA", "Nilufar Saidova"],
	["SIVANOV", "Sergey Ivanov"], ["ZKOC", "Zeynep Koç"]];
const RptActivityUser = USERS.map(([u, n], i) => ({
	Uname: u, Name: n, Views: 120 + (i * 97) % 400, Downloads: 20 + (i * 31) % 90, Uploads: (i * 13) % 60
}));
const RptQuality = TYPES.map((t) => ({ Doctype: t[0], DocCount: t[3], Missing: t[4], Ratio: Math.round(t[4] / t[3] * 10000) / 100 }));
const DESTROY = [8200, 11400, 12900, 15100, 17800], REVIEW = [2100, 2600, 3300, 3100, 4200];
const RptRetention = [];
const share = (kind) => { const ts = TYPES.filter((t) => (kind === "R") === (t[5] === "R")); const tot = sum(ts.map((t) => t[3])); return ts.map((t) => [t[0], t[3] / tot]); };
[2027, 2028, 2029, 2030, 2031].forEach((y, i) => {
	const rows = {};
	for (const [id, f] of share("R")) { rows[id] = { CalYear: String(y), Doctype: id, Destroy: Math.round(DESTROY[i] * f), Review: 0 }; }
	for (const [id, f] of share("K")) { rows[id] = { CalYear: String(y), Doctype: id, Destroy: 0, Review: Math.round(REVIEW[i] * f) }; }
	RptRetention.push(...Object.values(rows));
});
// Prototip reports "sla": adım, ortalama (sa), SLA (sa), gecikme oranı.
const RptSla = [["İndeks kontrolü", 3.2, 8, 4, 412], ["Birim müdürü onayı", 11.8, 16, 9, 233], ["Müdür + finans direktörü", 21.4, 24, 17, 96],
	["Hukuk incelemesi", 29.6, 24, 38, 58], ["İK doğrulaması", 6.1, 8, 3, 141]]
	.map(([n, a, h, l, d]) => ({ StepName: n, AvgHours: a, SlaHours: h, LatePct: l, Done: d }));
const RptSecurity = [41, 38, 52, 47, 33, 29, 36, 61, 44, 39, 35, 28].map((v, i) => ({ YearMonth: MONTHS[i], Denied: v }));
const ACT = [["MAYDIN", "Murat Aydın", "UPDATE", "Fatura 2026/11-0815", "ZFI_INV", "09:42"],
	["ARAKHIMOVA", "Aziza Rakhimova", "CREATE", "Ödeme emri 4471", "ZFI_PAY", "09:31"],
	["ZKOC", "Zeynep Koç", "NEWVER", "Kira sözleşmesi Tashkent City", "ZLG_CTR", "09:05"],
	["BTURSUNOV", "Bekzod Tursunov", "CREATE", "Satış sözleşmesi SC-2026-118", "ZSD_CTR", "08:47"],
	["EPETROVA", "Elena Petrova", "UPDATE", "PO 4500018822 teklif", "ZMM_PO", "08:20"],
	["SIVANOV", "Sergey Ivanov", "TRASH", "Mükerrer fatura 2026/11-0799", "ZFI_INV", "08:02"]];
const RecentActivity = ACT.map(([u, n, a, t, dt, hm], i) => ({
	LogId: guid(0xe0 + i), Uname: "TESTUSER", Ts: `2026-12-08T${hm}:00Z`, Actor: u, ActorName: n, Action: a,
	DocId: guid(0xd0 + i), Title: t, Doctype: dt
}));
const OrgName = SECTORS.map((s) => ({ OrgId: s.id, Text: s.text })).concat(UNITS.map((u) => ({ OrgId: u.id, Text: u.text })));
const DocTypeName = TYPES.map((t) => ({ Doctype: t[0], Text: t[1] }));
const Repo = REPOS.map(([id, name]) => ({ RepoId: id, IsActiveEntity: true, Descr: name, StorageKind: "CS", Active: true }));
// Sunucu yanıt süresi: son 30 gün × 3 içerik sunucusu (gösterge paneli kartı; prototip 42 / 58 / 131 ms).
const RptServerMs = [];
for (let d = 29; d >= 0; d--) {
	const day = new Date(Date.UTC(2026, 11, 8) - d * 86400000).toISOString().slice(0, 10);
	[["CS-PRD-01", 42], ["CS-PRD-02", 58], ["CS-DR-01", 131]].forEach(([id, ms], k) => RptServerMs.push({
		StatDate: day, ServerId: id, AvgMs: Math.round(ms * (0.85 + ((d * 7 + k * 3) % 11) / 30)), Calls: 900 - k * 300 + (d * 13) % 120 }));
}

const DATA = { KpiSnap, RecentActivity, RptVolume, RptRepo, RptSector, RptUnit, RptActivity, RptActivityUser, RptQuality,
	RptRetention, RptSecurity, RptSla, RptServerMs, Dash: [], ReportSub: [], OrgName, DocTypeName, Repo };
rmSync(OUT, { recursive: true, force: true });
mkdirSync(join(OUT, "data"), { recursive: true });
writeFileSync(join(OUT, "metadata.xml"), metadata);
for (const [name, rows] of Object.entries(DATA)) {
	writeFileSync(join(OUT, "data", `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
}
// Rapor kümeleri: süzgeç alanı satırda yoksa (FromMonth, SectorId …) süzme yok sayılır; arka uçta
// sorgu sınıfı (ZCL_DH_Q_REPORT) süzer. Satırda olan alanlar (RepoId, Doctype …) gerçekten süzülür.
const HEAD = "// Üretildi: ui/scripts/rpt-mock.mjs. Yalnız yerel test.\n";
for (const [name, , filters] of SETS.filter((x) => x[2])) {
	writeFileSync(join(OUT, "data", `${name}.js`), HEAD +
		`const rows = require("./${name}.json");\n` +
		"module.exports = {\n" +
		"\tgetInitialDataSet: () => JSON.parse(JSON.stringify(rows)),\n" +
		"\tcheckFilterValue(type, value, literal, operator, request) {\n" +
		"\t\treturn value === null || value === undefined ? true : this.base.checkFilterValue(type, value, literal, operator, request);\n" +
		"\t}\n};\n");
}
// Abonelik: anahtar (SubId) sunucuda üretilir.
writeFileSync(join(OUT, "data", "ReportSub.js"), HEAD + "module.exports = {\n\tgetInitialDataSet: () => [],\n" +
	"\taddEntry(entry, request) {\n\t\treturn this.base.addEntry(entry, request);\n\t}\n};\n");
console.log(`${OUT} yazıldı (${Object.keys(DATA).length} küme)`);
