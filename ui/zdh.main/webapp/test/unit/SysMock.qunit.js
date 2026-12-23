/* global QUnit */
sap.ui.define(["sap/ui/model/odata/v4/ODataModel", "zdh/lib/ODataHttp"], function (ODataModel, ODataHttp) {
	"use strict";
	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";

	function model(sClient) {
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: MAIN + "?sap-client=" + sClient, synchronizationMode: "None",
			operationMode: "Server", groupId: "$direct" });
	}
	function rows(oModel, sPath, sFilter) {
		return oModel.bindList(sPath, null, null, null, sFilter ? { $filter: sFilter } : undefined).requestContexts(0, 500)
			.then(function (a) {
				return a.map(function (c) { return c.getObject(); });
			});
	}
	function tenantFetch(sClient) {
		return function (sUrl, oInit) {
			return window.fetch(sUrl + (sUrl.indexOf("?") < 0 ? "?" : "&") + "sap-client=" + sClient, oInit);
		};
	}

	QUnit.module("Sistem sahte servisi");

	QUnit.test("3 sunucu, 9 entegrasyon, çöpte 6 belge, 26 denetim olayı", function (assert) {
		var oModel = model("921");
		return Promise.all([rows(oModel, "/Server"), rows(oModel, "/IntCfg"), rows(oModel, "/Trash"),
			rows(oModel, "/AuditEvent")]).then(function (a) {
			assert.equal(a[0].length, 3);
			assert.equal(a[1].length, 9);
			assert.equal(a[2].length, 6);
			assert.ok(a[3].length >= 26);
		});
	});

	QUnit.test("testAll: 2 başarılı 1 uyarı", function (assert) {
		var oHttp = new ODataHttp(MAIN, tenantFetch("922"));
		return oHttp.post("Server/" + NS + "testAll", {}).then(function (o) {
			assert.equal(o.Ok, 2);
			assert.equal(o.Warn, 1);
			assert.equal(o.Fail, 0);
		});
	});

	QUnit.test("entegrasyon testi: planlı P, bağlı S", function (assert) {
		var oHttp = new ODataHttp(MAIN, tenantFetch("923"));
		return oHttp.post("IntCfg(Code='ESIGN')/" + NS + "test", {}).then(function (o) {
			assert.equal(o.Outcome, "P");
			assert.equal(o.Message, "PROVIDER");
			return oHttp.post("IntCfg(Code='CS')/" + NS + "test", {});
		}).then(function (o) {
			assert.equal(o.Outcome, "S");
		});
	});

	QUnit.test("purge yönetici çöpten siler", function (assert) {
		var oHttp = new ODataHttp(MAIN, tenantFetch("924"));
		var oModel = model("924");
		var sDoc;
		return rows(oModel, "/Trash").then(function (a) {
			sDoc = a[0].DocId;
			return oHttp.post("Document(" + sDoc + ")/" + NS + "purge", {});
		}).then(function () {
			return Promise.all([rows(oModel, "/Trash"), rows(oModel, "/Document", "DocId eq " + sDoc)]);
		}).then(function (a) {
			assert.equal(a[0].length, 5);
			assert.equal(a[1].length, 0);
		});
	});
});
