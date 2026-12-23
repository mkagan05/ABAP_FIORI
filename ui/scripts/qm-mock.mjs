// zdh.main sahte kalite servisi (ZUI_DH_QM): $metadata + veri + eylemler. Değerler prototip screens5.js'ten
// (docs/prototip-envanteri.md: qpanel, qdocs, qcr, qack; D.qdocs, D.qrevs, D.qdist, D.qcrs, D.qacks).
// Üretilir; elle düzenlemeyin. Çalıştır (ui/): node scripts/qm-mock.mjs
//
// Zaman: prototipin günü 2026-12-04; gecikme ve yaklaşan gözden geçirme bu güne göre yazılır.
// Okuma onayı sayıları (AckDone/AckTotal/AckLate) prototipteki toplamlardır; onay listesi örnek satırlardır.
import { writeFileSync, mkdirSync, rmSync } from "node:fs";
import { join } from "node:path";
const OUT = "zdh.main/webapp/localService/qm";
const NS = "com.sap.gateway.srvd.zui_dh_qm.v0001";
const G = "Edm.Guid", I = "Edm.Int32", I2 = "Edm.Int16", T = "Edm.DateTimeOffset\" Precision=\"7", DT = "Edm.Date",
	B = "Edm.Boolean";
const S = (n) => `Edm.String" MaxLength="${n}`;
const TODAY = "2026-12-04";
const ME = "TESTUSER";

// ---------------------------------------------------------------- $metadata (ZC_DH_QDoc ve yanları)
const SETS = [
	["QDoc", [["QdocId", G, 1], ["Code", S(20)], ["DocId", G], ["DocTitle", S(120)], ["Cat", S(2)], ["ProcCode", S(60)],
		["OrgId", G], ["OrgPath", S(80)], ["Rev", I2], ["Status", S(1)], ["EffDate", DT], ["ReviewMonths", I2],
		["NextReview", DT], ["ReviewLate", B], ["ReviewSoon", B], ["AckReq", B], ["CrId", G], ["CrNo", S(20)],
		["WdReason", S(255)], ["Owner", S(12)], ["OwnerName", S(80)], ["AckDone", I], ["AckTotal", I], ["AckLate", I],
		["CanEdit", B], ["CreatedAt", T], ["ChangedAt", T]]],
	["QDist", [["QdocId", G, 1], ["DistId", G, 1], ["Kind", S(1)], ["Who", S(40)], ["WhoText", S(80)], ["AckReq", B]]],
	["QRev", [["QdocId", G, 1], ["Rev", I2, 1], ["EffFrom", DT], ["EffTo", DT], ["Summary", S(255)], ["RelBy", S(12)],
		["RelByName", S(80)], ["RelAt", T]]],
	["QCr", [["CrId", G, 1], ["CrNo", S(20)], ["QdocId", G], ["QdocCode", S(20)], ["QdocTitle", S(120)], ["Reason", S(1)],
		["Prio", S(1)], ["Status", S(1)], ["Text", S(255)], ["CreatedBy", S(12)], ["CreatedByName", S(80)], ["CreatedAt", T],
		["DecBy", S(12)], ["DecByName", S(80)], ["DecAt", T], ["DecNote", S(255)], ["CanDecide", B]]],
	["QAck", [["QdocId", G, 1], ["Rev", I2, 1], ["Uname", S(12), 1], ["UserName", S(80)], ["QdocCode", S(20)],
		["QdocTitle", S(120)], ["DocId", G], ["DueDate", DT], ["Status", S(1)], ["StatusShown", S(1)], ["AckAt", T],
		["IsMine", B]]],
	["RoleName", [["RoleId", G, 1], ["Text", S(80)]]],
	["OrgName", [["OrgId", G, 1], ["Text", S(80)]]],
	["UserName", [["Uname", S(12), 1], ["Name", S(80)]]],
	["DocPick", [["DocId", G, 1], ["Title", S(120)], ["Doctype", S(20)], ["OrgId", G]]]
];
// Kompozisyon: QDoc/_Dist (dağıtım satırı oluşturma ebeveyn üzerinden, RAP create-by-association).
const NAV = {
	QDoc: `<NavigationProperty Name="_Dist" Type="Collection(${NS}.QDistType)" Partner="_QDoc"/>`,
	QDist: `<NavigationProperty Name="_QDoc" Type="${NS}.QDocType" Nullable="false" Partner="_Dist">` +
		'<ReferentialConstraint Property="QdocId" ReferencedProperty="QdocId"/></NavigationProperty>'
};
const COMPLEX = { QCount: [["ItemCount", I]] };
const P = (name, type) => `<Parameter Name="${name}" Type="${type}"/>`;
const act = (ent, name, params, ret) => {
	const self = `<ReturnType Type="${NS}.${ent}Type" Nullable="false"/>`;
	return `<Action Name="${name}" IsBound="true"${ret ? "" : ' EntitySetPath="_it"'}>` +
		`<Parameter Name="_it" Type="${NS}.${ent}Type" Nullable="false"/>${params}${ret || self}</Action>`;
};
const COUNT = `<ReturnType Type="${NS}.QCount" Nullable="false"/>`;
const OPS = [
	act("QDoc", "release", P("EffDate", DT) + P("Summary", S(255)), COUNT),
	act("QDoc", "startRevision", ""),
	act("QDoc", "reviewed", ""),
	act("QDoc", "withdraw", P("Note", S(255))),
	act("QDoc", "remind", "", COUNT),
	act("QCr", "accept", P("Note", S(255))),
	act("QCr", "reject", P("Note", S(255))),
	act("QAck", "acknowledge", "")
];
let types = "", sets = "";
for (const [name, props] of SETS) {
	const keys = props.filter((p) => p[2]).map((p) => `<PropertyRef Name="${p[0]}"/>`).join("");
	const body = props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"${p[2] ? ' Nullable="false"' : ""}/>`).join("");
	types += `<EntityType Name="${name}Type"><Key>${keys}</Key>${body}${NAV[name] || ""}</EntityType>\n`;
	sets += `<EntitySet Name="${name}" EntityType="${NS}.${name}Type"` +
		(name === "QDoc" ? '><NavigationPropertyBinding Path="_Dist" Target="QDist"/></EntitySet>\n' : "/>\n");
}
for (const [name, props] of Object.entries(COMPLEX)) {
	types += `<ComplexType Name="${name}">${props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"/>`).join("")}</ComplexType>\n`;
}
// ETag (C10): BDEF etag master ChangedAt → küme Core.OptimisticConcurrency taşır. Sahte sunucu ETag doğrulamaz
// (validateETag kapalı); ekran ETag yoksa If-Match "*" gönderir.
const ETAG = '<Annotations Target="SAP__self.Container/QDoc"><Annotation Term="SAP__core.OptimisticConcurrency">' +
	'<Collection><PropertyPath>ChangedAt</PropertyPath></Collection></Annotation></Annotations>\n';
const metadata = '<?xml version="1.0" encoding="utf-8"?>\n' +
	"<!-- Üretildi: ui/scripts/qm-mock.mjs. Yalnız yerel test. -->\n" +
	'<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx">\n' +
	'<edmx:Reference Uri="https://oasis-tcs.github.io/odata-vocabularies/vocabularies/Org.OData.Core.V1.xml">' +
	'<edmx:Include Namespace="Org.OData.Core.V1" Alias="SAP__core"/></edmx:Reference>\n' +
	`<edmx:DataServices><Schema Namespace="${NS}" Alias="SAP__self" xmlns="http://docs.oasis-open.org/odata/ns/edm">\n` +
	types + OPS.join("\n") + '\n<EntityContainer Name="Container">\n' + sets + "</EntityContainer>\n" +
	ETAG + "</Schema></edmx:DataServices></edmx:Edmx>\n";

// ---------------------------------------------------------------- veri (prototip screens5.js)
const guid = (n) => `00000000-0000-0000-0000-${n.toString(16).padStart(12, "0")}`;
// RAW16 kimliğin ABAP CHAR yazımı: tiresiz, büyük harf (ZDH_QDIST.WHO).
const hex = (g) => g.replace(/-/g, "").toUpperCase();
const USERS = { DKARIMOV: "Dilshod Karimov", ARAKHIMOVA: "Aziza Rakhimova", MAYDIN: "Murat Aydın", EPETROVA: "Elena Petrova",
	BTURSUNOV: "Bekzod Tursunov", NSAIDOVA: "Nilufar Saidova", SIVANOV: "Sergey Ivanov", ZKOC: "Zeynep Koç",
	JERGASHEV: "Jasur Ergashev", OSMIRNOVA: "Olga Smirnova", SALIYEV: "Sardor Aliyev", MYUSUPOVA: "Malika Yusupova",
	[ME]: "Test Kullanıcısı" };
const U = { U01: "DKARIMOV", U02: "ARAKHIMOVA", U03: "MAYDIN", U04: "EPETROVA", U05: "BTURSUNOV", U06: "NSAIDOVA",
	U07: "SIVANOV", U08: "ZKOC", U09: "JERGASHEV", U10: "OSMIRNOVA", U11: "SALIYEV", U12: "MYUSUPOVA" };
const SECTOR = { HQ: "Merkez", EN: "Enerji", IN: "İnşaat", LG: "Lojistik", TX: "Tekstil" };
const UNITS = [["HQ-KAL", "Kalite yönetimi", "MYUSUPOVA"], ["EN-SA", "Satınalma", "EPETROVA"], ["IN-PR", "Proje ve teknik", "BTURSUNOV"],
	["LG-SA", "Satınalma", "JERGASHEV"], ["TX-UR", "Üretim", "SIVANOV"]]
	.map(([code, name, mgr], k) => ({ code, OrgId: guid(0x8a0 + k), Text: SECTOR[code.slice(0, 2)] + " / " + name, mgr }));
const unitBy = (code) => UNITS.find((u) => u.code === code);
const ROLES = [["R03", "Birim yöneticisi"], ["R04", "Belge sorumlusu"], ["R05", "Okuyucu"]]
	.map(([code, text], k) => ({ code, RoleId: guid(0x8b0 + k), Text: `${text} (${code})` }));
const CATS = { "Prosedür": "PR", "Talimat": "TL", "Form": "FR", "Politika": "PL", "Plan": "PN", "El kitabı": "EK",
	"Şartname": "SP", "Dış kaynaklı doküman": "DK" };
const STATUS = { "Yürürlükte": "E", "Revizyonda": "R", "Taslak": "T", "Yürürlükten kalktı": "W" };
const d = (s) => (s && s !== "—" ? `${s.slice(6, 10)}-${s.slice(3, 5)}-${s.slice(0, 2)}` : null);
const ts = (date, hm) => `${date}T${hm || "09:00"}:00.0000000Z`;
// [kod, başlık, kategori, süreç, birim, rev, durum, yürürlük, sonraki, ay, sahip, belge, onay, gecikmiş onay, talep]
const QDOCS = [
	["PR-KYS-001", "Doküman ve kayıtların kontrolü prosedürü", "Prosedür", "Kalite yönetimi", "HQ-KAL", 4, "Yürürlükte",
		"12.03.2026", "12.03.2027", 12, "U12", 4701, [118, 124], 6, null],
	["PR-SAT-003", "Satın alma ve tedarikçi değerlendirme prosedürü", "Prosedür", "Satın alma", "EN-SA", 6, "Yürürlükte",
		"02.12.2025", "02.12.2026", 12, "U04", 4688, [41, 52], 0, null],
	["TL-URT-014", "Beton blok üretim hattı çalışma talimatı", "Talimat", "Üretim", "IN-PR", 2, "Revizyonda", "05.06.2026",
		"05.06.2027", 12, "U05", 4720, [36, 36], 0, "DDT-2026-0007"],
	["FR-KAL-021", "Uygunsuzluk ve düzeltici faaliyet formu", "Form", "Kalite yönetimi", "HQ-KAL", 3, "Yürürlükte",
		"20.01.2026", "20.12.2026", 12, "U12", 4693, [0, 0], 0, null],
	["PL-KAL-001", "Kalite politikası", "Politika", "Yönetim", "HQ-KAL", 5, "Yürürlükte", "01.01.2026", "01.01.2027", 12, "U01",
		4650, [287, 312], 25, null],
	["TL-LOJ-008", "Depo kabul ve sevkiyat talimatı", "Talimat", "Lojistik", "LG-SA", 1, "Taslak", "—", "—", 24, "U09", 4741,
		[0, 0], 0, null],
	["PL-ISG-002", "İş sağlığı ve güvenliği politikası (2024)", "Politika", "İSG", "HQ-KAL", 3, "Yürürlükten kalktı",
		"01.02.2024", "—", 12, "U01", 4402, [0, 0], 0, null],
	["SP-TKS-011", "Pamuk iplik kalite şartnamesi", "Şartname", "Üretim", "TX-UR", 7, "Yürürlükte", "15.09.2026", "15.09.2027",
		12, "U07", 4733, [22, 29], 7, null]
];
// [no, doküman, gerekçe, öncelik, durum, oluşturan, tarih, açıklama, karar (kim, tarih, not)]
const QCRS = [
	["DDT-2026-0009", "PR-SAT-003", "M", "H", "N", "U04", "03.12.2026",
		"Yeni kamu alımları yönetmeliğine göre teklif değerlendirme eşikleri güncellenmeli."],
	["DDT-2026-0008", "FR-KAL-021", "I", "N", "N", "U10", "01.12.2026", "Forma kök neden analizi (5 neden) alanı eklensin."],
	["DDT-2026-0007", "TL-URT-014", "A", "H", "A", "U05", "24.11.2026",
		"İç denetim bulgusu İD-26/14: kalıp temizliği adımı talimatta yok.", ["U12", "25.11.2026", "Revizyon başlatıldı"]],
	["DDT-2026-0006", "PL-KAL-001", "D", "N", "R", "U11", "10.11.2026", "Politikada şirket unvanı eski yazılmış.",
		["U01", "11.11.2026", "Unvan zaten güncel, yanlış sürüm incelenmiş"]],
	["DDT-2026-0002", "PR-KYS-001", "I", "N", "C", "U12", "10.02.2026",
		"Elektronik onay ve süreli paylaşım kuralları prosedüre eklensin.", ["U12", "12.03.2026", "Rev.4 ile yürürlüğe girdi"]]
];
const crGuid = (no) => guid(0x8d00 + Number(no.slice(-4)));
const QDoc = QDOCS.map(([Code, title, cat, Proc, unit, Rev, st, eff, next, ReviewMonths, owner, doc, ack, late, cr], k) => {
	const Status = STATUS[st];
	const NextReview = d(next);
	return { QdocId: guid(0x8c00 + k), Code, DocId: guid(doc), DocTitle: title, Cat: CATS[cat], ProcCode: Proc, OrgId: unitBy(unit).OrgId,
		OrgPath: unitBy(unit).Text, Rev, Status, EffDate: d(eff), ReviewMonths, NextReview,
		ReviewLate: Status === "E" && !!NextReview && NextReview < TODAY,
		ReviewSoon: Status === "E" && !!NextReview && NextReview >= TODAY && (Date.parse(NextReview) - Date.parse(TODAY)) / 864e5 <= 30,
		AckReq: ack[1] > 0 || Status === "T", CrId: cr ? crGuid(cr) : null, CrNo: cr || "",
		WdReason: Status === "W" ? "Yeni İSG politikası yürürlüğe girdi" : "", Owner: U[owner], OwnerName: USERS[U[owner]],
		AckDone: ack[0], AckTotal: ack[1], AckLate: late, CanEdit: true, CreatedAt: ts("2023-06-15"), ChangedAt: ts(TODAY) };
});
const qBy = (code) => QDoc.find((q) => q.Code === code);
const QRev = [];
for (const q of QDoc) {
	if (q.Code === "PR-KYS-001") {
		[[4, "12.03.2026", "—", "Elektronik onay ve süreli paylaşım kuralları eklendi (DDT-2026-0002)", "MYUSUPOVA"],
			[3, "10.04.2025", "12.03.2026", "Saklama süreleri mevzuata göre güncellendi", "MYUSUPOVA"],
			[2, "02.02.2024", "10.04.2025", "Kayıt listesi tablosu yeniden düzenlendi", "DKARIMOV"],
			[1, "15.06.2023", "02.02.2024", "İlk yayın", "DKARIMOV"]].forEach(([Rev, from, to, Summary, by]) => {
			QRev.push({ QdocId: q.QdocId, Rev, EffFrom: d(from), EffTo: d(to), Summary, RelBy: by, RelByName: USERS[by],
				RelAt: ts(d(from)) });
		});
	} else if (q.EffDate) {
		// Prototip geri dönüşü: tek satır "Bu revizyon", yürürlüğe alan sahip.
		QRev.push({ QdocId: q.QdocId, Rev: q.Rev, EffFrom: q.EffDate, EffTo: q.Status === "W" ? "2026-06-01" : null,
			Summary: "Bu revizyon", RelBy: q.Owner, RelByName: q.OwnerName, RelAt: ts(q.EffDate) });
	}
}
const role = (code) => ROLES.find((r) => r.code === code);
const QDist = [];
for (const q of QDoc) {
	const rows = q.Code === "PR-KYS-001"
		? [["R", hex(role("R04").RoleId), role("R04").Text, true], ["U", hex(unitBy("HQ-KAL").OrgId), unitBy("HQ-KAL").Text, true],
			["R", hex(role("R03").RoleId), role("R03").Text, true], ["K", "SIVANOV", USERS.SIVANOV, false]]
		: [["U", hex(q.OrgId), q.OrgPath, true]];
	rows.forEach(([Kind, Who, WhoText, AckReq]) => {
		QDist.push({ QdocId: q.QdocId, DistId: guid(0x8e000 + QDist.length), Kind, Who, WhoText, AckReq });
	});
}
const QCr = QCRS.map(([CrNo, code, Reason, Prio, Status, by, at, Text, dec]) => {
	const q = qBy(code);
	return { CrId: crGuid(CrNo), CrNo, QdocId: q.QdocId, QdocCode: code, QdocTitle: q.DocTitle, Reason, Prio, Status, Text,
		CreatedBy: U[by], CreatedByName: USERS[U[by]], CreatedAt: ts(d(at)), DecBy: dec ? U[dec[0]] : "",
		DecByName: dec ? USERS[U[dec[0]]] : "", DecAt: dec ? ts(d(dec[1]), "10:00") : null, DecNote: dec ? dec[2] : "",
		CanDecide: Status === "N" };
});
// [doküman, rev, kullanıcı, son tarih, durum, onay zamanı] + geçerli kullanıcının iki satırı (prototip MY)
const QACKS = [["PR-SAT-003", 6, "OSMIRNOVA", "09.12.2026", "P"], ["PR-SAT-003", 6, "SALIYEV", "09.12.2026", "P"],
	["PR-KYS-001", 4, "BTURSUNOV", "19.03.2026", "P"], ["SP-TKS-011", 7, "SIVANOV", "22.09.2026", "P"],
	["PL-KAL-001", 5, "NSAIDOVA", "08.01.2026", "D", "2026-01-06T10:42"], ["PL-KAL-001", 5, "JERGASHEV", "08.01.2026", "D", "2026-01-07T09:15"],
	["PR-KYS-001", 4, "ARAKHIMOVA", "19.03.2026", "D", "2026-03-13T16:03"], ["SP-TKS-011", 7, "EPETROVA", "22.09.2026", "D", "2026-09-16T11:30"],
	["PR-SAT-003", 6, ME, "09.12.2026", "P"], ["PL-KAL-001", 5, ME, "08.01.2026", "D", "2026-01-05T14:20"]];
const QAck = QACKS.map(([code, Rev, Uname, due, Status, at]) => {
	const q = qBy(code);
	const DueDate = d(due);
	return { QdocId: q.QdocId, Rev, Uname, UserName: USERS[Uname], QdocCode: code, QdocTitle: q.DocTitle, DocId: q.DocId,
		DueDate, Status, StatusShown: Status === "P" && DueDate < TODAY ? "L" : Status, AckAt: at ? at + ":00.0000000Z" : null,
		IsMine: Uname === ME };
});
const RoleName = ROLES.map((r) => ({ RoleId: r.RoleId, Text: r.Text }));
const OrgName = UNITS.map((u) => ({ OrgId: u.OrgId, Text: u.Text }));
const UserName = Object.entries(USERS).map(([Uname, Name]) => ({ Uname, Name }));
// Bağlanacak belgeler: prototipte ilk 8 belge; bağlı olmayan iki örnek yeni kayıt için.
const DocPick = QDoc.map((q) => ({ DocId: q.DocId, Title: q.DocTitle, Doctype: "QM", OrgId: q.OrgId }))
	.concat([[4760, "Ölçüm cihazları kalibrasyon talimatı"], [4761, "İç denetim prosedürü"]]
		.map(([n, Title]) => ({ DocId: guid(n), Title, Doctype: "QM", OrgId: unitBy("HQ-KAL").OrgId })));
const DATA = { QDoc, QDist, QRev, QCr, QAck, RoleName, OrgName, UserName, DocPick };

rmSync(OUT, { recursive: true, force: true });
mkdirSync(join(OUT, "data"), { recursive: true });
writeFileSync(join(OUT, "metadata.xml"), metadata);
for (const [name, rows] of Object.entries(DATA)) {
	writeFileSync(join(OUT, "data", `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
}

// ---------------------------------------------------------------- eylemler (Ruling 2–5; ZCL_DH_QDM özeti)
const HEAD = "// Üretildi: ui/scripts/qm-mock.mjs. Yalnız yerel test.\n\"use strict\";\n";
const COMMON = HEAD + `const USERS = ${JSON.stringify(USERS)};
const UNITS = ${JSON.stringify(UNITS)};
const ME = "${ME}";
const iso = (ms) => new Date(ms).toISOString().replace(/\\.(\\d{3})Z$/, ".$10000Z");
const today = () => new Date().toISOString().slice(0, 10);
// Kiracı (sap-client) başına: o kiracının bu yılki en büyük numarası + 1 (ZDH_NUM yıl sayacı gibi).
function nextCr(all) {
	const pre = "DDT-" + today().slice(0, 4) + "-";
	const max = all.filter((x) => (x.CrNo || "").startsWith(pre)).reduce((m, x) => Math.max(m, Number(x.CrNo.slice(pre.length)) || 0), 0);
	return pre + String(max + 1).padStart(4, "0");
}
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
// Ay ekle; gün hedef ayın son gününe kırpılır (ZCL_DH_QDM=>next_review).
function addMonths(from, months) {
	const y = Number(from.slice(0, 4)), m = Number(from.slice(5, 7)) - 1 + months, day = Number(from.slice(8, 10));
	const last = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
	return new Date(Date.UTC(y, m, Math.min(day, last))).toISOString().slice(0, 10);
}
const MATRIX = { release: "TR", startRevision: "E", reviewed: "E", withdraw: "ER", remind: "E" };
function check(base, row, action) {
	if (MATRIX[action].indexOf(row.Status) < 0) { fail(base, "140", "Bu durumda yapılamaz: " + row.Status + " → " + action); }
}
// Varlık arayüzünün updateEntry'si satırı değiştirir (birleştirmez): önce okunur, sonra birleştirilir.
async function merge(iface, keys, changes) {
	const [row] = await iface.fetchEntries(keys);
	if (row) { await iface.updateEntry(keys, Object.assign({}, row, changes)); }
}
// Dokümanın verilen durumlardaki talepleri tek değişiklikle kapatılır (yayın: A→C, geri çekme: N/A→R).
async function closeCrs(self, qdocId, statuses, changes) {
	const oCr = await self.base.getEntityInterface("QCr");
	for (const r of (await oCr.getAllEntries()).filter((x) => x.QdocId === qdocId && statuses.indexOf(x.Status) >= 0)) {
		await merge(oCr, { CrId: r.CrId }, changes);
	}
}
// Dokümanın bekleyen (P) onaylarından süzgece uyanlar silinir; onaylananlar kalır.
async function dropAcks(self, qdocId, fnWhich) {
	const oAck = await self.base.getEntityInterface("QAck");
	for (const a of (await oAck.getAllEntries()).filter((x) => x.QdocId === qdocId && x.Status === "P" && fnWhich(x))) {
		await oAck.removeEntry({ QdocId: a.QdocId, Rev: a.Rev, Uname: a.Uname });
	}
}
// Kullanıcının düzenlediği alanlar: yalnız T/R iken (RAP özelliği update). Durum ve sayılar eylemlerle değişir.
const EDITABLE = ["Code", "Cat", "ProcCode", "ReviewMonths", "AckReq", "Owner"];
module.exports = { USERS, UNITS, ME, iso, today, nextCr, fail, addMonths, check, merge, closeCrs, dropAcks, EDITABLE };
`;
writeFileSync(join(OUT, "data", "_common.js"), COMMON);

const files = {
	"QDoc.js": `const c = require("./_common");
const rows = require("./QDoc.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const miss = ["Code", "DocId", "Cat"].find((f) => !entry[f]);
		if (miss) { c.fail(this, "137", "Zorunlu alan boş: " + miss); }
		const all = await this.base.getAllEntries();
		if (all.some((q) => q.Code === entry.Code)) { c.fail(this, "146", "Doküman kodu zaten kullanılıyor: " + entry.Code); }
		if (all.some((q) => q.DocId === entry.DocId)) { c.fail(this, "150", "Belge kontrollü dokümana bağlanamaz: " + entry.Code); }
		const oPick = await this.base.getEntityInterface("DocPick");
		const doc = (await oPick.getAllEntries()).find((x) => x.DocId === entry.DocId) || {};
		const unit = c.UNITS.find((u) => u.OrgId === doc.OrgId) || {};
		const now = c.iso(Date.now());
		return this.base.addEntry(Object.assign({ ProcCode: "", ReviewMonths: 12, AckReq: true }, entry, {
			DocTitle: doc.Title || "", OrgId: doc.OrgId || null, OrgPath: unit.Text || "", Rev: 1, Status: "T", EffDate: null,
			NextReview: null, ReviewLate: false, ReviewSoon: false, CrId: null, CrNo: "", WdReason: "", Owner: c.ME,
			OwnerName: c.USERS[c.ME], AckDone: 0, AckTotal: 0, AckLate: 0, CanEdit: true, CreatedAt: now, ChangedAt: now }));
	},
	async updateEntry(keys, patch) {
		const [row] = await this.base.fetchEntries(keys);
		if ("TR".indexOf(row.Status) < 0 && c.EDITABLE.some((f) => f in patch && patch[f] !== row[f])) {
			c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → update");
		}
		return this.base.updateEntry(keys, Object.assign({}, row, patch, { ChangedAt: c.iso(Date.now()) }));
	},
	async removeEntry(keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status !== "T") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → delete"); }
		return this.base.removeEntry(keys);
	},
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row) { c.fail(this, "145", "Kontrollü doküman bulunamadı"); }
		c.check(this, row, action.name);
		const now = c.iso(Date.now());
		const save = async (patch) => {
			const next = Object.assign({}, row, patch, { ChangedAt: now });
			await this.base.updateEntry(keys, next);
			return next;
		};
		switch (action.name) {
			case "release": {
				if (!data.EffDate) { c.fail(this, "137", "Zorunlu alan boş: EFF_DATE"); }
				if (!(data.Summary || "").trim()) { c.fail(this, "147", "Açıklama zorunlu"); }
				const rev = row.EffDate ? row.Rev + 1 : row.Rev;
				const oRev = await this.base.getEntityInterface("QRev");
				for (const r of (await oRev.getAllEntries()).filter((x) => x.QdocId === row.QdocId && !x.EffTo)) {
					await c.merge(oRev, { QdocId: r.QdocId, Rev: r.Rev }, { EffTo: data.EffDate });
				}
				await oRev.addEntry({ QdocId: row.QdocId, Rev: rev, EffFrom: data.EffDate, EffTo: null, Summary: data.Summary || "",
					RelBy: c.ME, RelByName: c.USERS[c.ME], RelAt: now });
				// Kabul edilmiş tüm talepler tamamlanır; eski revizyonların bekleyen onayları düşer.
				await c.closeCrs(this, row.QdocId, ["A"], { Status: "C", CanDecide: false });
				await c.dropAcks(this, row.QdocId, (a) => a.Rev < rev);
				// Prototip: "Rev.<n> · 36 kişiye okuma onayı gönderildi".
				const count = row.AckReq ? 36 : 0;
				await save({ Rev: rev, Status: "E", EffDate: data.EffDate, NextReview: c.addMonths(data.EffDate, row.ReviewMonths || 12),
					ReviewLate: false, ReviewSoon: false, CrId: null, CrNo: "", AckDone: 0, AckTotal: count, AckLate: 0 });
				return { ItemCount: count };
			}
			case "startRevision":
				return save({ Status: "R" });
			case "reviewed":
				return save({ NextReview: c.addMonths(c.today(), row.ReviewMonths || 12), ReviewLate: false, ReviewSoon: false });
			case "withdraw":
				if (!(data.Note || "").trim()) { c.fail(this, "147", "Açıklama zorunlu"); }
				// Geri çekilen doküman okunmaz; açık talepler gerekçeyle reddedilir.
				await c.dropAcks(this, row.QdocId, () => true);
				await c.closeCrs(this, row.QdocId, ["N", "A"], { Status: "R", CanDecide: false, DecBy: c.ME,
					DecByName: c.USERS[c.ME], DecAt: now, DecNote: data.Note });
				return save({ Status: "W", WdReason: data.Note, ReviewLate: false, ReviewSoon: false, AckDone: 0, AckTotal: 0, AckLate: 0 });
			case "remind":
				return { ItemCount: row.AckTotal - row.AckDone };
			default:
				return row;
		}
	}
};
`,
	"QDist.js": `const c = require("./_common");
const rows = require("./QDist.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		if ("RUK".indexOf(entry.Kind || "-") < 0) { c.fail(this, "137", "Zorunlu alan boş: KIND"); }
		if (!entry.Who) { c.fail(this, "137", "Zorunlu alan boş: WHO"); }
		let text = entry.Who;
		if (entry.Kind === "K") { text = c.USERS[entry.Who] || entry.Who; }
		else {
			const set = entry.Kind === "R" ? "RoleName" : "OrgName";
			const all = await (await this.base.getEntityInterface(set)).getAllEntries();
			const hit = all.find((x) => (x.RoleId || x.OrgId).replace(/-/g, "").toUpperCase() === entry.Who);
			text = hit ? hit.Text : entry.Who;
		}
		const n = (await this.base.getAllEntries()).length;
		return this.base.addEntry(Object.assign({ AckReq: true }, entry, {
			DistId: entry.DistId || "00000000-0000-0000-0000-" + (0x8f000 + n).toString(16).padStart(12, "0"), WhoText: text }));
	}
};
`,
	"QCr.js": `const c = require("./_common");
const rows = require("./QCr.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const miss = ["QdocId", "Reason", "Text"].find((f) => !(entry[f] || "").trim());
		if (miss) { c.fail(this, "137", "Zorunlu alan boş: " + miss); }
		const oDoc = await this.base.getEntityInterface("QDoc");
		const [q] = await oDoc.fetchEntries({ QdocId: entry.QdocId });
		if (!q) { c.fail(this, "145", "Kontrollü doküman bulunamadı"); }
		if (q.Status === "W") { c.fail(this, "140", "Bu durumda yapılamaz: W → changeRequest"); }
		const all = await this.base.getAllEntries();
		const n = all.length;
		return this.base.addEntry(Object.assign({ Prio: "N" }, entry, {
			CrId: entry.CrId || "00000000-0000-0000-0000-" + (0x8d80 + n).toString(16).padStart(12, "0"), CrNo: c.nextCr(all),
			QdocCode: q.Code, QdocTitle: q.DocTitle, Status: "N", CreatedBy: c.ME, CreatedByName: c.USERS[c.ME],
			CreatedAt: c.iso(Date.now()), DecBy: "", DecByName: "", DecAt: null, DecNote: "", CanDecide: true }));
	},
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row) { c.fail(this, "149", "Değişiklik talebi bulunamadı"); }
		if (row.Status !== "N") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → " + action.name); }
		const note = (data.Note || "").trim();
		if (action.name === "reject" && !note) { c.fail(this, "147", "Açıklama zorunlu"); }
		const next = Object.assign({}, row, { Status: action.name === "accept" ? "A" : "R", DecBy: c.ME, DecByName: c.USERS[c.ME],
			DecAt: c.iso(Date.now()), DecNote: note, CanDecide: false });
		await this.base.updateEntry(keys, next);
		if (action.name === "accept") {
			const oDoc = await this.base.getEntityInterface("QDoc");
			const [q] = await oDoc.fetchEntries({ QdocId: row.QdocId });
			if (q && q.Status === "E") {
				await c.merge(oDoc, { QdocId: q.QdocId }, { Status: "R", CrId: row.CrId, CrNo: row.CrNo });
			} else if (q && q.Status === "R" && !q.CrId) {
				await c.merge(oDoc, { QdocId: q.QdocId }, { CrId: row.CrId, CrNo: row.CrNo });
			}
		}
		return next;
	}
};
`,
	"QAck.js": `const c = require("./_common");
const rows = require("./QAck.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row || row.Uname !== c.ME) { c.fail(this, "148", "Okuma onayı yalnız kendi adınıza verilebilir"); }
		if (row.Status !== "P") { c.fail(this, "140", "Bu durumda yapılamaz: " + row.Status + " → acknowledge"); }
		const next = Object.assign({}, row, { Status: "D", StatusShown: "D", AckAt: c.iso(Date.now()) });
		await this.base.updateEntry(keys, next);
		const oDoc = await this.base.getEntityInterface("QDoc");
		const [q] = await oDoc.fetchEntries({ QdocId: row.QdocId });
		if (q && q.Rev === row.Rev) {
			await c.merge(oDoc, { QdocId: q.QdocId }, { AckDone: q.AckDone + 1,
				AckLate: row.StatusShown === "L" ? Math.max(0, q.AckLate - 1) : q.AckLate });
		}
		return next;
	}
};
`
};
for (const [name, body] of Object.entries(files)) {
	writeFileSync(join(OUT, "data", name), HEAD + body);
}
console.log(`${OUT} yazıldı (${Object.keys(DATA).length} küme)`);
