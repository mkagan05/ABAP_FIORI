/* global QUnit */
sap.ui.define(["zdh/main/screens/tasks/TaskModel"], function (TaskModel) {
	"use strict";

	// Yerel saatle: 9 Aralık 2026 10:00
	var NOW = new Date(2026, 11, 9, 10, 0);
	function at(d, h, m) { return new Date(2026, 11, d, h, m || 0); }
	function text(sKey, aArgs) { return sKey + (aArgs ? "(" + aArgs.join(",") + ")" : ""); }
	function time(o) { return ("0" + o.getHours()).slice(-2) + ":" + ("0" + o.getMinutes()).slice(-2); }
	function date(o) { return o.getDate() + "." + (o.getMonth() + 1) + "." + o.getFullYear(); }
	var FMT = { text: text, time: time, date: date };

	QUnit.module("TaskModel");

	QUnit.test("slaState: geçti L, %75 R, değilse O", function (assert) {
		assert.equal(TaskModel.slaState(at(9, 2), at(9, 9), NOW), "L");
		assert.equal(TaskModel.slaState(at(9, 2), at(9, 12), NOW), "R", "8/10 sa geçti");
		assert.equal(TaskModel.slaState(at(9, 4), at(9, 12), NOW), "R", "tam %75");
		assert.equal(TaskModel.slaState(at(9, 8), at(9, 18), NOW), "O");
		assert.equal(TaskModel.slaState(at(9, 8), null, NOW), "O", "son tarih yok");
	});

	QUnit.test("dueText: bugün saat, yarın, tarih, gecikti", function (assert) {
		assert.equal(TaskModel.dueText(at(9, 17), NOW, FMT), "tkDueToday(17:00)");
		assert.equal(TaskModel.dueText(at(9, 23, 59), NOW, FMT), "tkDueToday(23:59)");
		assert.equal(TaskModel.dueText(at(10, 0, 0), NOW, FMT), "tkDueTomorrow", "23:59 geçince yarın");
		assert.equal(TaskModel.dueText(at(10, 23, 59), NOW, FMT), "tkDueTomorrow");
		assert.equal(TaskModel.dueText(at(12, 9), NOW, FMT), "12.12.2026");
		assert.equal(TaskModel.dueText(at(9, 9, 59), NOW, FMT), "tkOverdue");
		assert.equal(TaskModel.dueText(null, NOW, FMT), "");
	});

	QUnit.test("needsNote: red ve iade açıklama ister", function (assert) {
		assert.ok(TaskModel.needsNote("R"));
		assert.ok(TaskModel.needsNote("B"));
		assert.notOk(TaskModel.needsNote("A"));
	});

	QUnit.test("ageText: dakika, saat, gün", function (assert) {
		assert.equal(TaskModel.ageText(at(9, 9, 30), NOW, FMT), "tkAgeMin(30)");
		assert.equal(TaskModel.ageText(at(9, 9, 59, 30), NOW, FMT), "tkAgeMin(1)", "en az 1 dk");
		assert.equal(TaskModel.ageText(at(9, 8), NOW, FMT), "tkAgeHour(2)");
		assert.equal(TaskModel.ageText(at(8, 10, 1), NOW, FMT), "tkAgeHour(23)");
		assert.equal(TaskModel.ageText(at(8, 10), NOW, FMT), "tkAgeDay(1)");
		assert.equal(TaskModel.ageText(at(7, 9), NOW, FMT), "tkAgeDay(2)");
	});

	QUnit.test("listItem: gecikmiş görev kırmızı, yüksek öncelik turuncu", function (assert) {
		var oLate = TaskModel.listItem({ TaskId: "1", StepName: "S", DocTitle: "D", Prio: "N", OpenedAt: at(8, 9), DueAt: at(9, 9) }, NOW, FMT);
		assert.equal(oLate.pill, "tkOverdue");
		assert.equal(oLate.pillState, "Error");
		var oHigh = TaskModel.listItem({ TaskId: "2", Prio: "H", OpenedAt: at(9, 9), DueAt: at(9, 17) }, NOW, FMT);
		assert.equal(oHigh.pill, "tkPrioH");
		assert.equal(oHigh.pillState, "Warning");
		assert.equal(oHigh.due, "tkDueToday(17:00)");
		var oNorm = TaskModel.listItem({ TaskId: "3", Prio: "N", OpenedAt: at(9, 9), DueAt: at(12, 9) }, NOW, FMT);
		assert.equal(oNorm.pillState, "None");
	});

	var GRAPH = {
		steps: [{ id: "n1", kind: "start", name: "Belge yüklendi", sub: "" }, { id: "n2", kind: "task", name: "İndeks kontrolü", sub: "" },
			{ id: "n3", kind: "gateway", name: "Tutar?", sub: "" }, { id: "n4", kind: "task", name: "Müdür onayı", sub: "" },
			{ id: "n5", kind: "esign", name: "E-imza", sub: "Planlandı" }, { id: "n6", kind: "end", name: "Arşivlendi", sub: "" }],
		edges: [{ src: "n1", tgt: "n2" }, { src: "n2", tgt: "n3" }, { src: "n3", tgt: "n4" }, { src: "n4", tgt: "n5" },
			{ src: "n4", tgt: "n2", ret: true }, { src: "n5", tgt: "n6" }]
	};
	var LOG = [
		{ LogNo: 1, Event: "START", StepId: "n1", UserName: "Aziza", LoggedAt: at(9, 8, 14) },
		{ LogNo: 2, Event: "ASSIGN", StepId: "n2", UserName: "Aziza", LoggedAt: at(9, 8, 15) },
		{ LogNo: 3, Event: "DECIDE", StepId: "n2", UserName: "Aziza", Detail: "A", LoggedAt: at(9, 9, 35) },
		{ LogNo: 4, Event: "SKIP", StepId: "n3", UserName: "", Detail: "Hayır", LoggedAt: at(9, 9, 35) },
		{ LogNo: 5, Event: "ASSIGN", StepId: "n4", UserName: "Murat", LoggedAt: at(9, 9, 36) }
	];

	QUnit.test("timeline: geçmiş done, bekleyen current, kalan todo", function (assert) {
		var a = TaskModel.timeline(LOG, GRAPH, "n4", FMT);
		assert.deepEqual(a.map(function (o) { return o.title + ":" + o.state; }),
			["Belge yüklendi:done", "İndeks kontrolü:done", "Tutar?:done", "Müdür onayı:current", "E-imza:todo", "Arşivlendi:todo"]);
		assert.equal(a[0].text, "Aziza · 9.12.2026 08:14");
		assert.equal(a[1].text, "Aziza · tkDecA");
		assert.equal(a[2].text, "tkCond(Hayır)");
		assert.equal(a[3].text, "tkWaiting(Murat)");
		assert.equal(a[4].text, "Planlandı");
	});

	QUnit.test("timeline: red kötü, iade sonrası tekrar eden adım, bitmiş örnek", function (assert) {
		var aLog = LOG.concat([
			{ LogNo: 6, Event: "DECIDE", StepId: "n4", UserName: "Murat", Detail: "B Satıcı eksik", LoggedAt: at(9, 9, 50) },
			{ LogNo: 7, Event: "ASSIGN", StepId: "n2", UserName: "Aziza", LoggedAt: at(9, 9, 50) },
			{ LogNo: 8, Event: "DECIDE", StepId: "n2", UserName: "Aziza", Detail: "R Tutar hatalı", LoggedAt: at(9, 9, 55) },
			{ LogNo: 9, Event: "END", StepId: "", UserName: "", Detail: "J", LoggedAt: at(9, 9, 55) }
		]);
		var a = TaskModel.timeline(aLog, GRAPH, "", FMT);
		assert.deepEqual(a.map(function (o) { return o.state; }), ["done", "done", "done", "done", "bad", "bad"]);
		assert.equal(a[3].text, "Murat · tkDecB · Satıcı eksik", "arka uç ayrıntısı: <karar> <not>");
		assert.equal(a[4].text, "Aziza · tkDecR · Tutar hatalı");
		assert.equal(a[5].title, "tkEnded_J");
	});

	QUnit.test("timeline: devir, gecikme ve SLA onayı arka uç biçiminde", function (assert) {
		var aLog = LOG.concat([
			{ LogNo: 6, Event: "FORWARD", StepId: "n4", UserName: "Murat", Detail: "MURAT>FINDIR", LoggedAt: at(9, 9, 50) },
			{ LogNo: 7, Event: "ESCALATE", StepId: "n4", UserName: "", Detail: "d SECMGR", LoggedAt: at(9, 10) },
			{ LogNo: 8, Event: "ESCALATE", StepId: "n4", UserName: "", Detail: "n SECMGR", LoggedAt: at(9, 10) },
			{ LogNo: 9, Event: "DECIDE", StepId: "n4", UserName: "BATCH", Detail: "A SLA", LoggedAt: at(9, 11) }
		]);
		var a = TaskModel.timeline(aLog, GRAPH, "", FMT);
		assert.equal(a[3].text, "Murat · tkForwardedTo(FINDIR)");
		assert.equal(a[4].text, "tkEsc_d(SECMGR)");
		assert.equal(a[4].state, "bad");
		assert.equal(a[5].text, "tkEsc_n(SECMGR)");
		assert.equal(a[6].text, "BATCH · tkDecA · SLA");
		assert.equal(a[6].state, "done");
	});

	QUnit.test("timeline: grafik yoksa yalnız geçmiş", function (assert) {
		var a = TaskModel.timeline(LOG, null, "n4", FMT);
		assert.equal(a.length, 4);
		assert.equal(a[2].title, "n3", "ad bilinmezse kimlik");
	});
});
