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
			{ LogNo: 1, Event: "START", StepId: "n1", StepName: "Belge yüklendi", UserName: "Aziza", At: "2026-12-01T10:00:00Z" },
			{ LogNo: 2, Event: "DECIDE", StepId: "n2", StepName: "İndeks kontrolü", UserName: "Murat", Detail: "A", At: "2026-12-01T11:00:00Z" },
			{ LogNo: 3, Event: "ASSIGN", StepId: "n4", StepName: "Birim müdürü onayı", UserName: "Sergey", Detail: "SIVANOV" }
		], null, "n4", FMT);
		assert.deepEqual(a.map(function (r) { return r.title; }), ["Belge yüklendi", "İndeks kontrolü", "Birim müdürü onayı"]);
		assert.deepEqual(a.map(function (r) { return r.state; }), ["done", "done", "current"]);
		assert.equal(a[2].text, "tkWaiting(Sergey)");
	});
});
