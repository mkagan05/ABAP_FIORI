/* global QUnit */
sap.ui.define(["zdh/main/screens/quality/QualityModel", "sap/ui/core/Locale"], function (QualityModel, Locale) {
	"use strict";

	function T(sKey, aArgs) {
		return sKey + (aArgs && aArgs.length ? "(" + aArgs.join("|") + ")" : "");
	}
	// Prototip D.qdocs (sahte servisle aynı): kod, durum, kategori, sonraki, gecikti, yaklaşıyor, onay, toplam, geciken
	function doc(a) {
		return { QdocId: a[0], Code: a[0], Status: a[1], Cat: a[2], NextReview: a[3], ReviewLate: a[4], ReviewSoon: a[5],
			AckDone: a[6], AckTotal: a[7], AckLate: a[8], Rev: 1, DocTitle: "t " + a[0], OrgPath: "u", EffDate: "2026-01-01" };
	}
	var DOCS = [
		["PR-KYS-001", "E", "PR", "2027-03-12", false, false, 118, 124, 6],
		["PR-SAT-003", "E", "PR", "2026-12-02", true, false, 41, 52, 0],
		["TL-URT-014", "R", "TL", "2027-06-05", false, false, 36, 36, 0],
		["FR-KAL-021", "E", "FR", "2026-12-20", false, true, 0, 0, 0],
		["PL-KAL-001", "E", "PL", "2027-01-01", false, false, 287, 312, 25],
		["TL-LOJ-008", "T", "TL", null, false, false, 0, 0, 0],
		["PL-ISG-002", "W", "PL", null, false, false, 0, 0, 0],
		["SP-TKS-011", "E", "SP", "2027-09-15", false, false, 22, 29, 7]
	].map(doc);
	var CRS = [
		{ CrNo: "DDT-2026-0009", Status: "N", CreatedAt: "2026-12-03T09:00:00Z" },
		{ CrNo: "DDT-2026-0008", Status: "N", CreatedAt: "2026-12-01T09:00:00Z" },
		{ CrNo: "DDT-2026-0007", Status: "A", CreatedAt: "2026-11-24T09:00:00Z", DecAt: "2026-11-25T10:00:00Z" },
		{ CrNo: "DDT-2026-0006", Status: "R", CreatedAt: "2026-11-10T09:00:00Z", DecAt: "2026-11-11T10:00:00Z" },
		{ CrNo: "DDT-2026-0002", Status: "C", CreatedAt: "2026-02-10T09:00:00Z", DecAt: "2026-03-12T10:00:00Z" },
		{ CrNo: "DDT-2025-0031", Status: "C", CreatedAt: "2025-05-10T09:00:00Z", DecAt: "2025-06-12T10:00:00Z" }
	];
	var TODAY = new Date(2026, 11, 4);
	function ack(sCode, sShown, bMine, sAt) {
		return { QdocCode: sCode, Status: sShown === "L" ? "P" : sShown, StatusShown: sShown, IsMine: !!bMine, AckAt: sAt || null,
			Rev: 1, DueDate: "2026-12-09" };
	}
	var ACKS = [ack("PR-SAT-003", "P"), ack("PR-SAT-003", "P"), ack("PR-KYS-001", "L"), ack("SP-TKS-011", "L"),
		ack("PL-KAL-001", "D", false, "2026-01-06T10:42:00Z"), ack("PL-KAL-001", "D", false, "2026-01-07T09:15:00Z"),
		ack("PR-KYS-001", "D", false, "2026-03-13T16:03:00Z"), ack("SP-TKS-011", "D", false, "2026-09-16T11:30:00Z"),
		ack("PR-SAT-003", "P", true), ack("PL-KAL-001", "D", true, "2026-01-05T14:20:00Z"), ack("OLD", "D", false, "2025-11-20T10:00:00Z")];

	QUnit.module("QualityModel");

	QUnit.test("panelKpis: prototip değerleri ve hedefler", function (assert) {
		var a = QualityModel.panelKpis(DOCS, CRS, T, new Locale("tr"));
		assert.deepEqual(a.map(function (k) { return k.value; }), ["5", "2", "1", "1", "%91", "3"]);
		assert.deepEqual(a.map(function (k) { return k.state; }), ["neutral", "warn", "bad", "warn", "neutral", "neutral"]);
		assert.equal(a[0].go, "qdocs");
		assert.equal(a[5].go, "qcr");
	});

	QUnit.test("yüzde biçimi en'de 91%; onay yoksa boş", function (assert) {
		assert.equal(QualityModel.panelKpis(DOCS, CRS, T, new Locale("en"))[4].value, "91%");
		assert.equal(QualityModel.panelKpis([], [], T, new Locale("en"))[4].value, "–");
	});

	QUnit.test("calendar: gecikmiş ve bu yıl içindekiler", function (assert) {
		var a = QualityModel.calendar(DOCS, TODAY, T);
		assert.deepEqual(a.map(function (r) { return r.code + ":" + r.pill; }),
			["PR-SAT-003:qpLate", "FR-KAL-021:qpRisk"]);
		assert.deepEqual(a.map(function (r) { return r.state; }), ["bad", "warn"]);
	});

	QUnit.test("ackStatus: ilerleme, ton ve gecikmiş", function (assert) {
		var a = QualityModel.ackStatus(DOCS);
		assert.deepEqual(a.map(function (r) { return r.code; }), ["PR-KYS-001", "PR-SAT-003", "TL-URT-014", "PL-KAL-001", "SP-TKS-011"]);
		var o = a[1];
		assert.equal(o.pct, 79);
		assert.equal(o.state, "warn");
		assert.equal(o.late, 0);
		assert.equal(o.text, "41 / 52");
		assert.equal(a[0].state, "bad");
		assert.equal(a[2].state, "good");
	});

	QUnit.test("myAcks: yalnız benim bekleyenlerim", function (assert) {
		var a = QualityModel.myAcks(ACKS);
		assert.equal(a.length, 1);
		assert.equal(a[0].QdocCode, "PR-SAT-003");
	});

	QUnit.test("byCategory, byStatus halka verisi", function (assert) {
		var c = QualityModel.byCategory(DOCS, T);
		assert.deepEqual(c.map(function (x) { return x.key + x.value; }), ["PR2", "TL2", "FR1", "PL2", "SP1"]);
		assert.equal(c[0].text, "qdCatPR");
		var s = QualityModel.byStatus(DOCS, T);
		assert.deepEqual(s.map(function (x) { return x.key + x.value; }), ["E5", "R1", "T1", "W1"]);
	});

	QUnit.test("docRows: sekme süzgeçleri", function (assert) {
		assert.equal(QualityModel.docRows(DOCS, "all", T).length, 8);
		assert.equal(QualityModel.docRows(DOCS, "eff", T).length, 5);
		assert.equal(QualityModel.docRows(DOCS, "wip", T).length, 2);
		assert.equal(QualityModel.docRows(DOCS, "old", T).length, 1);
		var o = QualityModel.docRows(DOCS, "all", T)[1];
		assert.equal(o.code, "PR-SAT-003");
		assert.equal(o.late, true);
		assert.equal(o.statusText, "qdStE");
		assert.equal(o.state, "good");
	});

	QUnit.test("crKpis: yeni, kabul, bu yıl tamamlanan ve reddedilen", function (assert) {
		assert.deepEqual(QualityModel.crKpis(CRS, TODAY, T).map(function (k) { return k.value; }), ["2", "1", "1", "1"]);
	});

	QUnit.test("ackCharts: durum, doküman ve 12 ay", function (assert) {
		var o = QualityModel.ackCharts(ACKS, TODAY, T);
		assert.deepEqual(o.byStatus.map(function (x) { return x.key + x.value; }), ["D6", "P3", "L2"]);
		assert.deepEqual(o.byDoc.map(function (x) { return x.key + x.value; }), ["PR-SAT-003:3", "PR-KYS-001:1", "SP-TKS-011:1"]
			.map(function (s) { return s.replace(":", ""); }));
		assert.equal(o.byMonth.length, 12);
		assert.equal(o.byMonth[11].value, 0, "Aralık 2026");
		assert.equal(o.byMonth[0].value, 3, "Ocak 2026: son 12 ay Ocak–Aralık");
		assert.equal(o.byMonth[0].key, "2026-01");
	});

	QUnit.test("statusState ve codeHint", function (assert) {
		assert.equal(QualityModel.statusState("E"), "good");
		assert.equal(QualityModel.statusState("W"), "bad");
		assert.equal(QualityModel.statusState("L", "ack"), "bad");
		assert.equal(QualityModel.statusState("R", "cr"), "bad");
		assert.equal(QualityModel.statusState("R"), "warn");
		assert.equal(QualityModel.statusState("N", "cr"), "info");
		assert.equal(QualityModel.codeHint("PR"), "PR-");
		assert.equal(QualityModel.codeHint(""), "");
	});

	QUnit.test("revSummary: boş özet nihai sürüm metnine düşer (on_final)", function (assert) {
		assert.equal(QualityModel.revSummary("Saklama süreleri güncellendi", T), "Saklama süreleri güncellendi");
		assert.equal(QualityModel.revSummary("", T), "qdRevFinal");
		assert.equal(QualityModel.revSummary(null, T), "qdRevFinal");
	});
	QUnit.test("localDay: zaman damgası yerel güne çevrilir, tarih alanı olduğu gibi kalır", function (assert) {
		var T0 = function (k) { return k; };
		// Yerel 00:30: UTC'nin doğusundaki saat dilimlerinde UTC günü bir önceki gündür.
		var sNewYear = new Date(2026, 0, 1, 0, 30).toISOString();
		assert.equal(QualityModel.localDay(sNewYear), "2026-01-01");
		assert.equal(QualityModel.localDay("2026-03-05"), "2026-03-05", "Edm.Date");
		assert.equal(QualityModel.localDay(""), "");
		assert.equal(QualityModel.localDay(null), "");
		var aCr = [{ Status: "C", DecAt: sNewYear, CreatedAt: sNewYear }];
		assert.equal(QualityModel.crKpis(aCr, new Date(2026, 5, 1), T0)[2].value, "1", "yılın ilk saatindeki karar bu yıla sayılır");
		var oCh = QualityModel.ackCharts([{ Status: "D", StatusShown: "D", QdocCode: "X", AckAt: sNewYear }], new Date(2026, 0, 15), T0);
		assert.equal(oCh.byMonth[11].value, 1, "ayın ilk saatindeki onay o aya sayılır");
	});
});
