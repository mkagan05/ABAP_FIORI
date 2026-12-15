/* global QUnit */
// M4 sahte servisi: belge eylemleri (editOnline, decideChanges) işbirliği servisini (alias collab) günceller.
sap.ui.define(["sap/ui/model/odata/v4/ODataModel"], function (ODataModel) {
	"use strict";
	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var COLLAB = "/sap/opu/odata4/sap/zui_dh_collab_o4/srvd/sap/zui_dh_collab/0001/";
	var D1 = "00000000-0000-0000-0000-0000000000d1";
	var D5 = "00000000-0000-0000-0000-0000000000d5";

	function model(sUrl) {
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: sUrl + "?sap-client=903", synchronizationMode: "None", operationMode: "Server", groupId: "$direct" });
	}
	function act(oModel, sDoc, sName, mParams) {
		var oDoc = oModel.bindContext("/Document(DocId=" + sDoc + ")");
		return oDoc.requestObject().then(function () {
			var oAction = oModel.bindContext(NS + sName + "(...)", oDoc.getBoundContext());
			Object.keys(mParams || {}).forEach(function (k) { oAction.setParameter(k, mParams[k]); });
			// ui5lint-disable-next-line no-deprecated-api
			return oAction.execute().then(function () { return oAction.getBoundContext().getObject(); });
		});
	}
	function rows(sPath, sFilter) {
		return model(COLLAB).bindList(sPath, null, null, null, { $filter: sFilter }).requestContexts(0, 100)
			.then(function (a) { return a.map(function (c) { return c.getObject(); }); });
	}

	QUnit.module("Belge inceleme sahte servisi");

	QUnit.test("D1 PDF'inde üç işaret; editOnline PDF'te 125", function (assert) {
		return rows("/Markup", "DocId eq " + D1).then(function (a) {
			assert.deepEqual(a.map(function (m) { return m.Kind; }).sort(), ["H", "N", "S"]);
			return act(model(MAIN), D1, "editOnline", { EditMode: "T" });
		}).then(function () {
			assert.ok(false, "125 bekleniyordu");
		}, function (oError) {
			assert.equal(oError.error && oError.error.code, "ZDH_MSG/125");
		});
	});

	QUnit.test("decideChanges c1,c2 kabul: iki değişiklik kalkar, v0.5 olur; açık oturumda 128", function (assert) {
		var oMain = model(MAIN);
		return rows("/DocChange", "DocId eq " + D5).then(function (a) {
			assert.equal(a.length, 6, "c1–c6");
			return act(oMain, D5, "decideChanges", { Ids: "c1,c2", Accept: true, Note: "" });
		}).then(function (oDoc) {
			assert.equal(oDoc.CurVer, 5);
			return rows("/DocChange", "DocId eq " + D5 + " and VerNo eq 5");
		}).then(function (a) {
			assert.deepEqual(a.map(function (c) { return c.ChangeId; }).sort(), ["c3", "c4", "c5", "c6"]);
			return rows("/CollabVersion", "DocId eq " + D5 + " and IsCurrent eq true");
		}).then(function (a) {
			assert.equal(a[0].VerLabel, "v0.5");
			assert.equal(a[0].Note, "2 değişiklik kabul edildi");
			return act(oMain, D5, "editOnline", { EditMode: "T" });
		}).then(function (oCfg) {
			assert.equal(oCfg.ApiUrl, "test/fakeOnlyOffice/api.js");
			assert.equal(JSON.parse(oCfg.Config).documentType, "word");
			return act(oMain, D5, "decideChanges", { Ids: "c3", Accept: false, Note: "" });
		}).then(function () {
			assert.ok(false, "128 bekleniyordu");
		}, function (oError) {
			assert.equal(oError.error && oError.error.code, "ZDH_MSG/128");
		});
	});
});
