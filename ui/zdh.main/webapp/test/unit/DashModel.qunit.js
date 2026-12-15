/* global QUnit */
sap.ui.define(["zdh/main/screens/dash/DashModel"], function (DashModel) {
	"use strict";
	var TB = Math.pow(1024, 4), GB = Math.pow(1024, 3);

	function text(sKey, aArgs) {
		return sKey + (aArgs ? ":" + aArgs.join("|") : "");
	}
	function snap(sDate, sKpi, nValue) {
		return { SnapDate: sDate, Kpi: sKpi, Value: nValue };
	}

	QUnit.module("DashModel");

	QUnit.test("kpiTiles without snapshot", function (assert) {
		var aTiles = DashModel.kpiTiles([], text);
		assert.deepEqual(aTiles.map(function (o) { return o.key; }), ["DOCS", "BYTES", "UPLM", "PEND", "SLA", "MISS"]);
		assert.deepEqual(aTiles.map(function (o) { return o.target; }), ["explorer", "repos", "reports", "tasks", "flows", "doctypes"]);
		assert.ok(aTiles.every(function (o) { return o.value === "" && o.note === "" && o.spark === null; }));
	});

	QUnit.test("kpiTiles formats bytes as TB", function (assert) {
		assert.equal(DashModel.kpiTiles([snap("2026-12-08", "BYTES", 2.41 * TB)], text)[1].value, "2.41 TB");
		assert.equal(DashModel.kpiTiles([snap("2026-12-08", "BYTES", 512 * GB)], text)[1].value, "512 GB");
	});

	QUnit.test("miss tone error", function (assert) {
		var aTiles = DashModel.kpiTiles([snap("2026-12-08", "DOCS", 1284530), snap("2026-12-08", "MISS", 1203)], text);
		assert.equal(aTiles[5].value, "1,203");
		assert.equal(aTiles[5].tone, "Error");
		assert.equal(aTiles[5].note, "dashNoteMiss:0.09");
		aTiles = DashModel.kpiTiles([snap("2026-12-08", "DOCS", 10), snap("2026-12-08", "MISS", 0)], text);
		assert.equal(aTiles[5].tone, "Success");
	});

	QUnit.test("kpiTiles with PEND and SLA", function (assert) {
		var aSnap = [snap("2026-11-30", "PEND", 151), snap("2026-12-08", "PEND", 146), snap("2026-12-08", "SLA", 92.4)];
		var a = DashModel.kpiTiles(aSnap, text);
		assert.equal(a[3].value, "146", "gece görüntüsü");
		assert.equal(a[3].note, "");
		assert.deepEqual(a[3].spark, [151, 146]);
		assert.equal(a[4].value, "flPct:92.4");
		assert.equal(a[4].note, "flTarget:95");
		assert.equal(a[4].tone, "Warning", "hedefin altı");
		a = DashModel.kpiTiles(aSnap, text, { pend: 150, late: 23, sla: 96 });
		assert.equal(a[3].value, "150", "canlı değer");
		assert.equal(a[3].note, "dashNotePend:23");
		assert.equal(a[3].tone, "Warning");
		assert.equal(a[4].value, "flPct:96.0");
		assert.equal(a[4].tone, "Good");
		a = DashModel.kpiTiles([], text, { pend: 0, late: 0 });
		assert.equal(a[3].value, "0", "görüntü yokken canlı");
		assert.equal(a[3].tone, "None");
	});

	QUnit.test("flowStatus option", function (assert) {
		var o = DashModel.flowStatus([
			{ FlowName: "Fatura", SlaState: "O", Status: "R" }, { FlowName: "Fatura", SlaState: "L", Status: "R" },
			{ FlowName: "Sözleşme", SlaState: "R", Status: "R" }, { FlowName: "Sözleşme", SlaState: "O", Status: "C" }
		], text);
		assert.deepEqual(o.xAxis.data, ["Fatura", "Sözleşme"]);
		assert.equal(o.xAxis.axisLabel.interval, 0, "uzun akış adlarının hepsi görünür (satır kırılır)");
		assert.deepEqual(o.series.map(function (x) { return x.name; }), ["flOnTime", "flRisk", "flLate"]);
		assert.deepEqual(o.series.map(function (x) { return x.data; }), [[1, 0], [0, 1], [1, 0]], "tamamlanan sayılmaz");
		assert.equal(DashModel.flowStatus([], text), null, "veri yok");
	});

	QUnit.test("latest value, spark of last 12 snapshots, previous month for uploads", function (assert) {
		var aRows = [snap("2026-12-08", "UPLM", 9840), snap("2026-11-30", "UPLM", 38900)];
		for (var m = 1; m <= 11; m++) {
			aRows.push(snap("2025-" + String(m).padStart(2, "0") + "-28", "UPLM", m));
		}
		var oTile = DashModel.kpiTiles(aRows, text)[2];
		assert.equal(oTile.value, "9,840");
		assert.equal(oTile.note, "dashNoteUplm:38,900");
		assert.equal(oTile.spark.length, 12);
		assert.equal(oTile.spark[11], 9840);
		assert.equal(oTile.spark[10], 38900);
	});

	QUnit.test("docs note adds this month's uploads", function (assert) {
		var oTile = DashModel.kpiTiles([snap("2026-12-08", "DOCS", 1284530), snap("2026-12-08", "UPLM", 9840)], text)[0];
		assert.equal(oTile.value, "1,284,530");
		assert.equal(oTile.note, "dashNoteDocs:9,840");
	});

	QUnit.test("months12 ends with current month", function (assert) {
		var aMonths = DashModel.months("2026-12-09");
		assert.equal(aMonths.length, 12);
		assert.equal(aMonths[0].key, "202601");
		assert.equal(aMonths[11].key, "202612");
		assert.equal(aMonths[11].label, "Dec");
		assert.equal(DashModel.months("2026-03-01")[0].key, "202504");
	});

	QUnit.test("monthly stacks repos", function (assert) {
		var aMonths = DashModel.months("2026-12-09");
		var o = DashModel.monthly([
			{ YearMonth: "202612", RepoId: "Z1", Doctype: "A", DocCount: 1200 },
			{ YearMonth: "202612", RepoId: "Z1", Doctype: "B", DocCount: 300 },
			{ YearMonth: "202611", RepoId: "Z2", Doctype: "C", DocCount: 100 }
		], aMonths);
		assert.equal(o.categories.length, 12);
		assert.deepEqual(o.series.map(function (s) { return s.name; }), ["Z1", "Z2"], "toplama göre azalan");
		assert.equal(o.series[0].data[11], 1.5, "bin belge");
		assert.equal(o.series[0].data[0], 0);
		assert.equal(o.series[1].data[10], 0.1);
	});

	QUnit.test("repoDonut in GB with names and total TB", function (assert) {
		var o = DashModel.repoDonut([{ RepoId: "Z1", Bytes: 812 * GB }, { RepoId: "DM", Bytes: 1236 * GB }], { Z1: "Finans belgeleri" });
		assert.deepEqual(o.items[0], { name: "Z1 · Finans belgeleri", value: 812 });
		assert.equal(o.items[1].name, "DM");
		assert.equal(o.totalTb, "2.00");
	});

	QUnit.test("sectorMatrix: sectors × types in thousands", function (assert) {
		var o = DashModel.sectorMatrix([
			{ SectorId: "s1", SectorText: "Enerji", Doctype: "INV", DocCount: 10000 },
			{ SectorId: "s2", SectorText: "Merkez", Doctype: "CTR", DocCount: 61000 },
			{ SectorId: "s2", SectorText: "Merkez", Doctype: "INV", DocCount: 30000 }
		], { INV: "Gelen fatura" });
		assert.deepEqual(o.categories, ["Enerji", "Merkez"]);
		assert.deepEqual(o.series.map(function (s) { return s.name; }), ["CTR", "Gelen fatura"], "toplama göre azalan");
		assert.deepEqual(o.series[0].data, [0, 61]);
		assert.deepEqual(o.series[1].data, [10, 30]);
	});

	QUnit.test("activity: newest six with icon and time", function (assert) {
		var aRows = [];
		for (var i = 0; i < 8; i++) {
			aRows.push({ LogId: String(i), Ts: "2026-12-08T0" + i + ":05:00Z", Actor: "U" + i, ActorName: i ? "User " + i : "",
				Action: i % 2 ? "CREATE" : "TRASH", Title: "Doc " + i, Doctype: "INV" });
		}
		var aItems = DashModel.activity(aRows, text);
		assert.equal(aItems.length, 6);
		assert.equal(aItems[0].title, "User 7 · act_CREATE");
		assert.equal(aItems[0].sub, "Doc 7");
		assert.equal(aItems[0].icon, "sap-icon://upload");
		assert.equal(aItems[1].icon, "sap-icon://delete");
		assert.ok(/^\d\d:\d\d$/.test(aItems[0].time));
		assert.deepEqual(DashModel.activity([], text), []);
	});

	QUnit.test("activity falls back to user id when name is empty", function (assert) {
		var aItems = DashModel.activity([{ LogId: "1", Ts: "2026-12-08T09:00:00Z", Actor: "U0", ActorName: "", Action: "X", Title: "T" }], text);
		assert.equal(aItems[0].title, "U0 · X");
		assert.equal(aItems[0].icon, "sap-icon://show");
	});

	QUnit.test("serverMs: gün × sunucu ortalama yanıt süresi çizgisi; veri yoksa null", function (assert) {
		var o = DashModel.serverMs([
			{ StatDate: "2026-12-08", ServerId: "CS-A", AvgMs: 42, Calls: 5 },
			{ StatDate: "2026-12-07", ServerId: "CS-B", AvgMs: 58, Calls: 3 },
			{ StatDate: "2026-12-07", ServerId: "CS-A", AvgMs: 40, Calls: 9 }
		]);
		assert.deepEqual(o.xAxis.data, ["07.12", "08.12"], "günler sıralı");
		assert.deepEqual(o.series.map(function (s) { return s.name; }), ["CS-A", "CS-B"]);
		assert.deepEqual(o.series[0].data, [40, 42]);
		assert.deepEqual(o.series[1].data, [58, null], "o gün ölçüm yok: boşluk");
		assert.strictEqual(o.yAxis.name, "ms");
		assert.strictEqual(DashModel.serverMs([]), null);
	});
});
