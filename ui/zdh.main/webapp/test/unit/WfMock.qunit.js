/* global QUnit */
sap.ui.define(["sap/ui/model/odata/v4/ODataModel"], function (ODataModel) {
	"use strict";
	var WF = "/sap/opu/odata4/sap/zui_dh_wf_o4/srvd/sap/zui_dh_wf/0001/";

	// Ayrı sahte kiracı (sap-client): eylemler OPA yolculuğunun verisini değiştirmesin.
	function model() {
		// UI5 1.108'de synchronizationMode "None" zorunlu (sonraki sürümlerde kaldırıldı).
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: WF + "?sap-client=901", synchronizationMode: "None", operationMode: "Server", groupId: "$direct" });
	}
	// UI5 1.108'de invoke( ) yok (1.123'te geldi); execute( ) tek yol.
	function run(oBinding) {
		// ui5lint-disable-next-line no-deprecated-api
		return oBinding.execute();
	}
	function openTask(oModel) {
		return oModel.bindList("/Task", null, null, null, { $filter: "Status eq 'O'" }).requestContexts(0, 100);
	}
	function decide(oModel, oCtx, sDecision, sNote) {
		var oAction = oModel.bindContext("com.sap.gateway.srvd.zui_dh_wf.v0001.decide(...)", oCtx);
		oAction.setParameter("Decision", sDecision).setParameter("Note", sNote || "");
		return run(oAction);
	}

	QUnit.module("Akış servisi");

	QUnit.test("manifest wf modelini wfService'e bağlar", function (assert) {
		return fetch(sap.ui.require.toUrl("zdh/main/manifest.json")).then(function (r) { return r.json(); }).then(function (m) {
			assert.equal(m["sap.app"].dataSources.wfService.uri, WF);
			assert.equal(m["sap.ui5"].models.wf.dataSource, "wfService");
		});
	});

	QUnit.test("Task 7 açık görev", function (assert) {
		return openTask(model()).then(function (a) {
			assert.equal(a.length, 7);
			assert.ok(a[0].getProperty("StepName"));
			assert.ok(["O", "R", "L"].indexOf(a[0].getProperty("SlaState")) >= 0);
		});
	});

	QUnit.test("Flow 6 akış (8 sürüm), WF01 grafiği 8 adım", function (assert) {
		var oModel = model();
		return oModel.bindList("/Flow").requestContexts(0, 100).then(function (a) {
			assert.equal(a.length, 8, "satır");
			var aIds = a.map(function (c) { return c.getProperty("FlowId"); });
			assert.equal(aIds.filter(function (s, i) { return aIds.indexOf(s) === i; }).length, 6, "akış");
			var oFn = oModel.bindContext("/Flow(FlowId='WF01',Ver=3)/com.sap.gateway.srvd.zui_dh_wf.v0001.getGraph(...)");
			return run(oFn).then(function () {
				var oGraph = JSON.parse(oFn.getBoundContext().getProperty("Graph"));
				assert.equal(oGraph.steps.length, 8);
				assert.equal(oGraph.edges.filter(function (e) { return e.ret; }).length, 1, "iade kenarı");
			});
		});
	});

	QUnit.test("FlowKpi Open 137, darboğaz ve günlük seriler", function (assert) {
		var oModel = model();
		return Promise.all([
			oModel.bindList("/FlowKpi").requestContexts(),
			oModel.bindList("/FlowBottleneck").requestContexts(0, 50),
			oModel.bindList("/FlowDaily").requestContexts(0, 50),
			oModel.bindList("/FlowInstance").requestContexts(0, 50)
		]).then(function (r) {
			assert.equal(r[0][0].getProperty("OpenCount"), 137);
			assert.equal(r[1].length, 5);
			assert.equal(r[2].length, 30);
			assert.equal(r[3].length, 18);
		});
	});

	QUnit.test("decide görevi kapatır; açıklamasız red reddedilir", function (assert) {
		var oModel = model();
		return openTask(oModel).then(function (a) {
			var oCtx = a[a.length - 1];
			return decide(oModel, oCtx, "R", "").then(function () {
				assert.ok(false, "açıklamasız red geçmemeli");
			}, function (oError) {
				assert.ok(/açıklama|comment/i.test(oError.message), oError.message);
			}).then(function () {
				return decide(oModel, oCtx, "A", "");
			}).then(function () {
				return openTask(model());
			}).then(function (aAfter) {
				assert.equal(aAfter.length, 6, "görev listeden düştü");
			});
		});
	});

	QUnit.test("saveGraph yayındaki akışta yeni taslak açar, publish eskisini O yapar", function (assert) {
		var oModel = model(), sNs = "com.sap.gateway.srvd.zui_dh_wf.v0001.";
		var oCtx = oModel.bindContext("/Flow(FlowId='WF03',Ver=1)").getBoundContext();
		var oSave = oModel.bindContext(sNs + "saveGraph(...)", oCtx);
		var oGraph = { steps: [{ id: "n1", kind: "start" }, { id: "n2", kind: "end" }], edges: [{ src: "n1", tgt: "n2" }] };
		oSave.setParameter("Graph", JSON.stringify(oGraph));
		return run(oSave).then(function () {
			assert.equal(oSave.getBoundContext().getProperty("Ver"), 2, "v2 taslak");
			var oPub = oModel.bindContext(sNs + "publish(...)", oModel.bindContext("/Flow(FlowId='WF03',Ver=2)").getBoundContext());
			return run(oPub);
		}).then(function () {
			return model().bindList("/Flow", null, null, null, { $filter: "FlowId eq 'WF03'" }).requestContexts();
		}).then(function (a) {
			assert.deepEqual(a.map(function (c) { return c.getProperty("Ver") + c.getProperty("Status"); }).sort(), ["1O", "2P"]);
		});
	});
});
