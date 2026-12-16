/* global QUnit */
sap.ui.define(["zdh/lib/flowTimeline"], function (flowTimeline) {
	"use strict";
	var FMT = {
		text: function (sKey, aArgs) { return sKey + (aArgs ? "(" + aArgs.join(",") + ")" : ""); },
		date: function () { return "D"; },
		time: function () { return "T"; }
	};

	QUnit.module("flowTimeline");

	QUnit.test("grafik yoksa adım adı günlükten (StepName)", function (assert) {
		var a = flowTimeline.build([
			{ LogNo: 1, Event: "START", StepId: "n1", StepName: "Belge yüklendi", UserName: "Aziza", LoggedAt: "2026-12-01T10:00:00Z" },
			{ LogNo: 2, Event: "DECIDE", StepId: "n2", StepName: "İndeks kontrolü", UserName: "Murat", Detail: "A", LoggedAt: "2026-12-01T11:00:00Z" },
			{ LogNo: 3, Event: "ASSIGN", StepId: "n4", StepName: "Birim müdürü onayı", UserName: "Sergey", Detail: "SIVANOV" }
		], null, "n4", FMT);
		assert.deepEqual(a.map(function (r) { return r.title; }), ["Belge yüklendi", "İndeks kontrolü", "Birim müdürü onayı"]);
		assert.deepEqual(a.map(function (r) { return r.state; }), ["done", "done", "current"]);
		assert.equal(a[2].text, "tkWaiting(Sergey)");
	});

	QUnit.test("nihai adım: iş beklenirken güncel, sürünce tamam", function (assert) {
		var aLog = [
			{ LogNo: 1, Event: "START", StepId: "s1", StepName: "Taslak", UserName: "Aziza", LoggedAt: "2026-12-01T10:00:00Z" },
			{ LogNo: 2, Event: "WAIT", StepId: "s7", StepName: "Nihai sürüm", Detail: "final", LoggedAt: "2026-12-01T11:00:00Z" }
		];
		var a = flowTimeline.build(aLog, null, "", FMT);
		assert.deepEqual(a.map(function (r) { return r.state; }), ["done", "current"]);
		assert.equal(a[1].title, "Nihai sürüm");
		assert.equal(a[1].text, "tkFinalWait");
		aLog.push({ LogNo: 3, Event: "RESUME", StepId: "s7", StepName: "Nihai sürüm", Detail: "final", LoggedAt: "2026-12-01T11:05:00Z" },
			{ LogNo: 4, Event: "END", StepId: "", Detail: "C", LoggedAt: "2026-12-01T11:05:00Z" });
		a = flowTimeline.build(aLog, null, "", FMT);
		assert.deepEqual(a.map(function (r) { return r.state; }), ["done", "done", "done"]);
		assert.equal(a[1].text, "tkFinalDone");
	});
	QUnit.test("başlangıç adımının adı yoksa başlık 'Akış başladı' (tkStarted)", function (assert) {
		var a = flowTimeline.build([{ LogNo: 1, Event: "START", StepId: "", StepName: "", UserName: "Elif", LoggedAt: "2026-12-16T11:11:13Z" }],
			null, "", FMT);
		assert.equal(a[0].title, "tkStarted");
		assert.equal(a[0].text, "Elif · D T");
	});
});
