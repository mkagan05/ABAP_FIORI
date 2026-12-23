/* global QUnit */
sap.ui.define(["zdh/main/screens/reports/ReportModel"], function (ReportModel) {
	"use strict";
	var GB = Math.pow(1024, 3);

	function text(sKey, aArgs) {
		return sKey + (aArgs ? ":" + aArgs.join("|") : "");
	}
	function filters(a) {
		return a.map(function (f) { return f.getPath() + " " + f.getOperator() + " " + f.getValue1(); });
	}
	var CTX = { today: "2026-12-09", typeNames: { INV: "Gelen fatura" }, repoNames: { Z1: "Finans belgeleri" }, capGb: 3500 };
	var DATA = {
		RptVolume: [{ YearMonth: "202612", RepoId: "Z1", Doctype: "INV", DocCount: 1500 }],
		RptRepo: [{ RepoId: "Z1", DocCount: 482300, Bytes: 812 * GB, GrowthPct: 3.1 }],
		KpiSnap: [{ SnapDate: "2026-11-30", Kpi: "BYTES", Value: 2000 * GB }, { SnapDate: "2026-12-08", Kpi: "BYTES", Value: 2100 * GB },
			{ SnapDate: "2026-12-08", Kpi: "DOCS", Value: 5 }],
		RptUnit: [{ SectorId: "s1", OrgId: "u1", SectorText: "Enerji", OrgText: "Muhasebe", DocCount: 42000, MonthCount: 900 }],
		RptActivity: [{ Weekday: 1, HourOfDay: 10, Views: 300, Downloads: 20 }],
		RptActivityUser: [{ Uname: "U1", Name: "Murat Aydın", Views: 120, Downloads: 20, Uploads: 3 }],
		RptQuality: [{ Doctype: "INV", DocCount: 402100, Missing: 512, Ratio: 0.13 }],
		RptRetention: [{ CalYear: "2028", Doctype: "INV", Destroy: 10, Review: 0 }, { CalYear: "2027", Doctype: "INV", Destroy: 5, Review: 2 }],
		RptSecurity: [{ YearMonth: "202611", Denied: 35 }],
		RptSla: [{ StepName: "İndeks kontrolü", AvgHours: 3.2, SlaHours: 8, LatePct: 4, Done: 50 },
			{ StepName: "Hukuk incelemesi", AvgHours: 29.6, SlaHours: 24, LatePct: 38, Done: 12 }]
	};

	QUnit.module("ReportModel");

	QUnit.test("eight reports in prototype order", function (assert) {
		assert.deepEqual(ReportModel.REPORTS.map(function (r) { return r.key; }),
			["vol", "stor", "unit", "act", "sla", "qual", "ret", "sec"]);
	});

	QUnit.test("sec and act hidden for non-admin", function (assert) {
		assert.deepEqual(ReportModel.visible(false).map(function (r) { return r.key; }), ["vol", "stor", "unit", "sla", "qual", "ret"]);
		assert.equal(ReportModel.visible(true).length, 8);
	});

	QUnit.test("deep link accepts UI key or subscription code", function (assert) {
		assert.equal(ReportModel.keyFromParam("qual"), "qual");
		assert.equal(ReportModel.keyFromParam("RETENTION"), "ret");
		assert.equal(ReportModel.keyFromParam("nonsense"), "vol");
		assert.equal(ReportModel.keyFromParam(undefined), "vol");
	});

	QUnit.test("forecast compounds growth", function (assert) {
		assert.deepEqual(ReportModel.forecast([0, 100, 110, 121], 2), [133, 146]);
	});

	QUnit.test("forecast needs two positive points", function (assert) {
		assert.deepEqual(ReportModel.forecast([0, 5], 6), []);
		assert.deepEqual(ReportModel.forecast([], 6), []);
	});

	QUnit.test("period 6 builds six-month range", function (assert) {
		assert.deepEqual(filters(ReportModel.filterFor({ period: "6" }, "2026-12-09")),
			["FromMonth EQ 202607", "ToMonth EQ 202612"]);
		assert.deepEqual(filters(ReportModel.filterFor({ period: "y" }, "2026-03-01")),
			["FromMonth EQ 202601", "ToMonth EQ 202603"]);
		assert.deepEqual(filters(ReportModel.filterFor({ period: "12", sector: "s1", repo: "", doctype: "INV" }, "2026-12-09")),
			["SectorId EQ s1", "Doctype EQ INV"], "12 ay arka ucun varsayılanı");
	});

	QUnit.test("quality ratio column formatted %", function (assert) {
		var aCols = ReportModel.columns("qual", DATA, text, CTX);
		assert.deepEqual(aCols.map(function (c) { return c.type; }), ["string", "number", "number", "percent"]);
		var aRows = ReportModel.rows("qual", DATA, CTX);
		assert.equal(aRows[0][aCols[0].key], "Gelen fatura");
		assert.equal(ReportModel.format(aRows[0][aCols[3].key], "percent"), "0.13%");
	});

	QUnit.test("retention columns are the years in data", function (assert) {
		var aCols = ReportModel.columns("ret", DATA, text, CTX);
		assert.deepEqual(aCols.map(function (c) { return c.label; }), ["rptColType", "2027", "2028"]);
		assert.equal(ReportModel.rows("ret", DATA, CTX)[0].y2027, 7, "imha + gözden geçirme");
	});

	QUnit.test("option for each report has series", function (assert) {
		ReportModel.REPORTS.forEach(function (r) {
			var o = ReportModel.option(r.key, DATA, text, CTX);
			assert.ok(o && o.series && o.series.length > 0, r.key);
		});
	});

	QUnit.test("storage: actual, dashed forecast and capacity line", function (assert) {
		var o = ReportModel.option("stor", DATA, text, CTX);
		assert.equal(o.xAxis.data.length, 18, "12 ay + 6 ay tahmin");
		assert.deepEqual(o.series.map(function (s) { return s.name; }), ["rptActual", "rptForecast", "rptCapacity"]);
		assert.equal(o.series[0].data[11], 2100);
		assert.equal(o.series[1].lineStyle.type, "dashed");
		assert.equal(ReportModel.option("stor", DATA, text, { today: "2026-12-09" }).series.length, 2, "kapasite tanımsız");
	});

	QUnit.test("storage snapshots start 11 months before the current month", function (assert) {
		assert.equal(ReportModel.snapFrom("2026-12-09"), "2026-01-01");
		assert.equal(ReportModel.snapFrom("2026-03-31"), "2025-04-01", "yıl geçişi");
	});

	QUnit.test("each report knows its entity sets", function (assert) {
		assert.deepEqual(ReportModel.sets("vol"), ["RptVolume", "RptRepo"]);
		assert.deepEqual(ReportModel.sets("sla"), ["RptSla"]);
	});

	QUnit.test("sla report rows", function (assert) {
		var aCols = ReportModel.columns("sla", DATA, text, CTX);
		assert.deepEqual(aCols.map(function (c) { return c.label; }), ["rptColStep", "rptColAvgH", "rptColSlaH", "rptColLate"]);
		assert.deepEqual(ReportModel.rows("sla", DATA, CTX)[1], { step: "Hukuk incelemesi", avg: 29.6, sla: 24, late: 38 });
	});

	QUnit.test("sla chart: bars above SLA red, dashed SLA step line", function (assert) {
		var o = ReportModel.option("sla", DATA, text, CTX);
		assert.deepEqual(o.xAxis.data, ["İndeks kontrolü", "Hukuk incelemesi"]);
		assert.notOk(o.series[0].data[0].itemStyle, "SLA altında");
		assert.ok(o.series[0].data[1].itemStyle, "SLA üstünde kırmızı");
		assert.deepEqual(o.series[1].data, [8, 24]);
		assert.equal(o.series[1].lineStyle.type, "dashed");
	});
});
