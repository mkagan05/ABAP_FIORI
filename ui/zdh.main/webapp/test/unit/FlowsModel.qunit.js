/* global QUnit */
sap.ui.define(["zdh/main/screens/flows/FlowsModel"], function (FlowsModel) {
	"use strict";

	function text(sKey, aArgs) { return sKey + (aArgs ? "(" + aArgs.join(",") + ")" : ""); }

	QUnit.module("FlowsModel");

	QUnit.test("hoursText: 0 → tire, değilse bir ondalık", function (assert) {
		assert.equal(FlowsModel.hoursText(0, text), "—");
		assert.equal(FlowsModel.hoursText(null, text), "—");
		assert.equal(FlowsModel.hoursText(19.64, text), "flHours(19.6)");
		assert.equal(FlowsModel.hoursText("41.2", text), "flHours(41.2)", "IEEE754 metin");
		assert.equal(FlowsModel.pctText(0, text), "—");
		assert.equal(FlowsModel.pctText(92.4, text), "flPct(92.4)");
	});

	QUnit.test("kpiTiles: dört kutucuk, SLA hedef altı uyarı, gecikme kırmızı", function (assert) {
		var a = FlowsModel.kpiTiles({ OpenCount: 137, StartedToday: 41, AvgHours: "19.6", SlaPct: "92.4", LateSteps: 23,
			TopLateStep: "Hukuk incelemesi" }, text);
		assert.deepEqual(a.map(function (o) { return o.key; }), ["OPEN", "AVG", "SLA", "LATE"]);
		assert.equal(a[0].value, "137");
		assert.equal(a[0].note, "flStartedToday(41)");
		assert.equal(a[1].value, "flHours(19.6)");
		assert.equal(a[2].value, "flPct(92.4)");
		assert.equal(a[2].tone, "Warning");
		assert.equal(a[3].tone, "Error");
		assert.equal(a[3].note, "flTopLate(Hukuk incelemesi)");
		var b = FlowsModel.kpiTiles({ OpenCount: 0, StartedToday: 0, AvgHours: 0, SlaPct: 97, LateSteps: 0, TopLateStep: "" }, text);
		assert.equal(b[2].tone, "Good");
		assert.equal(b[3].tone, "None");
		assert.equal(b[3].note, "");
		assert.equal(FlowsModel.kpiTiles(null, text)[0].value, "", "veri yoksa boş");
	});

	QUnit.test("bottleneckOption: yatay yığılmış, en çok geciken üstte, SLA renkleri", function (assert) {
		var o = FlowsModel.bottleneckOption([
			{ StepName: "Hukuk", OnTime: 9, Risk: 4, Late: 9 }, { StepName: "Müdür", OnTime: 21, Risk: 6, Late: 7 },
			{ StepName: "İK", OnTime: 18, Risk: 2, Late: 0 }], text);
		assert.equal(o.yAxis.type, "category");
		assert.deepEqual(o.yAxis.data, ["İK", "Müdür", "Hukuk"], "en çok geciken üstte (ECharts alttan çizer)");
		assert.deepEqual(o.series.map(function (s) { return s.name; }), ["flOnTime", "flRisk", "flLate"]);
		assert.deepEqual(o.series[2].data, [0, 7, 9]);
		assert.deepEqual(o.series.map(function (s) { return s.itemStyle.color; }), ["#3BB27B", "#E9B10C", "#AA0808"]);
	});

	QUnit.test("dailyOption: gün sırası, başlatılan alanlı", function (assert) {
		var o = FlowsModel.dailyOption([{ StatDate: "2026-12-02", Started: 5, Completed: 4 }, { StatDate: "2026-12-01", Started: 38, Completed: 35 }],
			text, function (s) { return s.slice(8); });
		assert.deepEqual(o.xAxis.data, ["01", "02"]);
		assert.deepEqual(o.series[0].data, [38, 5]);
		assert.equal(o.series[0].name, "flStarted");
		assert.ok(o.series[0].areaStyle);
		assert.deepEqual(o.series[1].data, [35, 4]);
	});

	QUnit.test("flowRows: akış başına son sürüm, istatistik yayındakinden", function (assert) {
		var a = FlowsModel.flowRows([
			{ FlowId: "WF02", Ver: 1, Status: "O", Name: "S", Doctypes: "ZSD_CTR,ZLG_CTR", Running: 0, AvgHours: 0, SlaPct: 0 },
			{ FlowId: "WF01", Ver: 3, Status: "P", Name: "F", Doctypes: "ZFI_INV", Running: 84, AvgHours: 19.6, SlaPct: 92.4 },
			{ FlowId: "WF01", Ver: 4, Status: "D", Name: "F", Doctypes: "ZFI_INV", Running: 0, AvgHours: 0, SlaPct: 0 },
			{ FlowId: "WF02", Ver: 2, Status: "P", Name: "S", Doctypes: "ZSD_CTR,ZLG_CTR", Running: 31, AvgHours: 41.2, SlaPct: 86.1 }
		], text);
		assert.deepEqual(a.map(function (o) { return o.id + ":" + o.ver + ":" + o.status; }), ["WF01:v4:D", "WF02:v2:P"]);
		assert.equal(a[0].running, 84, "yayındaki sürümün sayısı");
		assert.equal(a[0].avg, "flHours(19.6)");
		assert.equal(a[0].sub, "WF01 · ZFI_INV");
		assert.equal(a[1].sub, "WF02 · ZSD_CTR, ZLG_CTR");
		assert.equal(a[0].statusText, "flStatusD");
		assert.equal(a[0].statusState, "Indication06");
		assert.equal(a[1].statusState, "Success");
	});

	QUnit.test("instanceRows: SLA hapı, tamamlanan, kısa kimlik", function (assert) {
		var a = FlowsModel.instanceRows([
			{ InstId: "00000000-0000-0000-0000-000000001a00", Status: "R", SlaState: "L", AgeHours: "46.1", FlowName: "F", DocTitle: "D" },
			{ InstId: "00000000-0000-0000-0000-000000001a01", Status: "R", SlaState: "R", AgeHours: 19 },
			{ InstId: "00000000-0000-0000-0000-000000001a02", Status: "R", SlaState: "O", AgeHours: 2 },
			{ InstId: "00000000-0000-0000-0000-000000001a03", Status: "C", SlaState: "", AgeHours: 1 }
		], text);
		assert.deepEqual(a.map(function (o) { return o.slaText + ":" + o.slaState; }),
			["flLate:Error", "flRisk:Warning", "flOnTime:Success", "flDone:Success"]);
		assert.equal(a[0].short, "00001A00");
		assert.equal(a[0].age, "flHours(46.1)");
		assert.ok(a[0].late && !a[3].late);
	});

	QUnit.test("instanceRows: en eski önce (AgeHours sanal alan; sunucuda sıralanamaz)", function (assert) {
		var a = FlowsModel.instanceRows([
			{ InstId: "a", Status: "R", SlaState: "O", AgeHours: 2 },
			{ InstId: "b", Status: "R", SlaState: "L", AgeHours: "46.1" },
			{ InstId: "c", Status: "R", SlaState: "R", AgeHours: 19 }
		], text);
		assert.deepEqual(a.map(function (o) { return o.InstId; }), ["b", "c", "a"]);
	});

	QUnit.test("queueRows: E satırı \"Hata\" ve canRetry; D satırı canRetry=false; güncel tur ve en yeni önce", function (assert) {
		var mTr = { flQStW: "Bekliyor", flQStR: "Çalışıyor", flQStD: "Tamamlandı", flQStE: "Hata", flQStS: "Atlandı" };
		function tr(sKey) { return mTr[sKey] || sKey; }
		var a = FlowsModel.queueRows([
			{ QueueId: "q1", StepId: "n5", StepName: "Tutarı hesapla", Kind: "code", Round: 1, Status: "D", Attempts: 1,
				CreatedAt: "2026-12-08T08:00:00Z", LastError: "" },
			{ QueueId: "q2", StepId: "n6", StepName: "", Kind: "sap", Round: 1, Status: "E", Attempts: 3,
				CreatedAt: "2026-12-08T09:00:00Z", LastError: "FI 001 Belge dengesiz", NextAt: "2026-12-08T09:30:00Z" },
			{ QueueId: "q3", StepId: "n7", StepName: "Eski tur", Kind: "sap", Round: 0, Status: "S", Attempts: 0,
				CreatedAt: "2026-12-08T10:00:00Z" }
		], tr, function (s) { return s ? "t:" + s.slice(11, 16) : ""; });
		assert.deepEqual(a.map(function (o) { return o.QueueId; }), ["q2", "q1", "q3"], "tur azalan, sonra en yeni önce");
		assert.equal(a[0].statusText, "Hata");
		assert.equal(a[0].statusState, "Error");
		assert.strictEqual(a[0].canRetry, true);
		assert.equal(a[0].step, "n6", "adı yoksa kimliği");
		assert.equal(a[0].error, "FI 001 Belge dengesiz");
		assert.equal(a[0].attempts, "3");
		assert.equal(a[0].nextAt, "t:09:30");
		assert.equal(a[1].statusText, "Tamamlandı");
		assert.equal(a[1].statusState, "Success");
		assert.strictEqual(a[1].canRetry, false);
		assert.equal(a[2].statusText, "Atlandı");
		assert.strictEqual(a[2].canRetry, false);
		assert.deepEqual(FlowsModel.queueRows(null, tr), []);
	});

	QUnit.test("varRows: ada göre sıralı; boş değer tire", function (assert) {
		assert.deepEqual(FlowsModel.varRows([{ Name: "TUTAR", Value: "1250" }, { Name: "ONAY", Value: "" }]), [
			{ Name: "ONAY", Value: "", value: "—" }, { Name: "TUTAR", Value: "1250", value: "1250" }]);
		assert.deepEqual(FlowsModel.varRows(undefined), []);
	});

	QUnit.test("allowName: izin listesi anahtarı büyük harf, boşluksuz", function (assert) {
		assert.equal(FlowsModel.allowName("  bapi_user_get_detail "), "BAPI_USER_GET_DETAIL");
		assert.equal(FlowsModel.allowName("zcl_dh x"), "ZCL_DHX");
		assert.equal(FlowsModel.allowName(null), "");
	});
});
