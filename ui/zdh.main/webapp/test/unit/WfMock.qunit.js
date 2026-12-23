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
	QUnit.test("tasarımcı listeleri: etkin fonksiyonlar, kod sınıfları ve FuncName/ClassName süzgeçli parametreler", function (assert) {
		var oModel = model();
		return Promise.all([
			oModel.bindList("/WfFunc", null, null, null, { $filter: "Active eq true" }).requestContexts(0, 100),
			oModel.bindList("/WfAction", null, null, null, { $filter: "Active eq true" }).requestContexts(0, 100),
			oModel.bindList("/WfFuncParam", null, null, null, { $filter: "FuncName eq 'BAPI_ACC_DOCUMENT_POST'" }).requestContexts(0, 100),
			oModel.bindList("/WfFuncParam", null, null, null, { $filter: "ClassName eq 'ZCL_DH_WF_ACT_SAMPLE'" }).requestContexts(0, 100)
		]).then(function (r) {
			assert.ok(r[0].length >= 2, "fonksiyon");
			assert.equal(r[1][0].getProperty("ClassName"), "ZCL_DH_WF_ACT_SAMPLE");
			var oHead = r[2].filter(function (c) { return c.getProperty("Param") === "DOCUMENTHEADER"; })[0];
			assert.ok(JSON.parse(oHead.getProperty("Fields")).indexOf("COMP_CODE") >= 0, "yapı alanları");
			assert.deepEqual(r[3].map(function (c) { return c.getProperty("Param") + c.getProperty("Kind"); }), ["AI", "BI", "SUMO"]);
		});
	});

	QUnit.test("saveGraph: kod adımı NeedsAdmin yapar; vars, cond.expr, err ve atama korunur", function (assert) {
		var oModel = model(), sNs = "com.sap.gateway.srvd.zui_dh_wf.v0001.";
		var oCtx = oModel.bindContext("/Flow(FlowId='WF04',Ver=1)").getBoundContext();
		var oSave = oModel.bindContext(sNs + "saveGraph(...)", oCtx);
		var oGraph = { steps: [{ id: "n1", kind: "start" }, { id: "n2", kind: "assign", settings: "{\"lines\":[\"A = 1\"]}" },
			{ id: "n3", kind: "code", settings: "{\"class\":\"ZCL_DH_WF_ACT_SAMPLE\"}" }, { id: "n4", kind: "end" }],
		edges: [{ src: "n1", tgt: "n2" }, { src: "n2", tgt: "n3", cond: { expr: "A > 0" } }, { src: "n3", tgt: "n4" },
			{ src: "n3", tgt: "n4", err: true }],
		vars: [{ name: "A", type: "N", init: "0", descr: "" }] };
		oSave.setParameter("Graph", JSON.stringify(oGraph));
		return run(oSave).then(function () {
			var oRow = oSave.getBoundContext().getObject();
			assert.strictEqual(oRow.NeedsAdmin, true, "NeedsAdmin");
			var oGet = oModel.bindContext("/Flow(FlowId='WF04',Ver=" + oRow.Ver + ")/" + sNs + "getGraph(...)");
			return run(oGet).then(function () {
				var g = JSON.parse(oGet.getBoundContext().getProperty("Graph"));
				assert.deepEqual(g.vars, oGraph.vars);
				assert.equal(g.edges[1].cond.expr, "A > 0");
				assert.strictEqual(g.edges[3].err, true);
				assert.equal(g.steps[1].kind, "assign");
			});
		});
	});

	QUnit.test("WfTry: kaydedilmiş kod adımının sonucu (çıktı, değişken); sistem adımı olmayan adım E", function (assert) {
		var oModel = model(), sNs = "com.sap.gateway.srvd.zui_dh_wf.v0001.";
		var oSave = oModel.bindContext(sNs + "saveGraph(...)", oModel.bindContext("/Flow(FlowId='WF06',Ver=1)").getBoundContext());
		oSave.setParameter("Graph", JSON.stringify({ steps: [{ id: "n1", kind: "start" },
			{ id: "n2", kind: "code", settings: JSON.stringify({ "class": "ZCL_DH_WF_ACT_SAMPLE",
				"in": [{ param: "A", expr: "X" }, { param: "B", expr: "3" }], out: [{ param: "SUM", "var": "S" }] }) },
			{ id: "n3", kind: "end" }], edges: [{ src: "n1", tgt: "n2" }, { src: "n2", tgt: "n3" }],
		vars: [{ name: "X", type: "N", init: "1", descr: "" }, { name: "S", type: "N", init: "", descr: "" }] }));
		var read = function (iVer, sStep, sVars) {
			var aF = "Flow eq 'WF06' and Ver eq " + iVer + " and Step eq '" + sStep + "'" + (sVars ? " and Vars eq '" + sVars + "'" : "");
			return oModel.bindList("/WfTry", null, null, null, { $filter: aF, $orderby: "Seq" }).requestContexts(0, 100)
				.then(function (a) { return a.map(function (c) { return c.getObject(); }); });
		};
		return run(oSave).then(function () {
			var iVer = oSave.getBoundContext().getProperty("Ver");
			return Promise.all([read(iVer, "n2", "{\"X\":\"2\"}"), read(iVer, "n1")]).then(function (a) {
				var m = {};
				a[0].forEach(function (r) { m[r.Kind + ":" + r.Name] = r.Value; });
				assert.equal(a[0][0].Kind, "S");
				assert.equal(a[0][0].MsgType, "S");
				assert.equal(m["O:SUM"], "5", "A (X = 2) + B (3)");
				assert.equal(m["V:S"], "5", "çıktı değişkene yazıldı");
				assert.equal(m["V:X"], "2", "verilen başlangıç değeri");
				assert.equal(a[1].length, 1);
				assert.equal(a[1][0].Kind, "E");
			});
		});
	});

	QUnit.test("retrySystemStep: E satırı W olur, satırın diğer alanları korunur; ikinci deneme 190", function (assert) {
		var oModel = model(), sNs = "com.sap.gateway.srvd.zui_dh_wf.v0001.", sInst = "00000000-0000-0000-0000-000000001a00";
		var oCtx = oModel.bindContext("/FlowInstance(" + sInst + ")").getBoundContext();
		return run(oModel.bindContext(sNs + "retrySystemStep(...)", oCtx)).then(function () {
			return oModel.bindList("/WfQueue", null, null, null, { $filter: "InstId eq " + sInst }).requestContexts(0, 10);
		}).then(function (a) {
			var oRow = a.map(function (c) { return c.getObject(); }).filter(function (q) { return q.StepId === "s1"; })[0];
			assert.ok(oRow, "satır örneğe bağlı kaldı");
			assert.equal(oRow.Status, "W");
			assert.equal(oRow.Attempts, 0);
			assert.equal(oRow.Kind, "sap", "diğer alanlar korunur");
			return run(oModel.bindContext(sNs + "retrySystemStep(...)", oCtx)).then(function () {
				assert.ok(false, "W satırı yeniden denenmemeli");
			}, function (oError) {
				assert.ok(/hata ya da bekleme/.test(oError.message), oError.message);
			});
		});
	});
});
