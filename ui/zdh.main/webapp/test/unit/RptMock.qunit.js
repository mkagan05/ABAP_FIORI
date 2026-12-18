/* global QUnit */
sap.ui.define(["sap/ui/model/odata/v4/ODataModel"], function (ODataModel) {
	"use strict";
	var RPT = "/sap/opu/odata4/sap/zui_dh_rpt_o4/srvd/sap/zui_dh_rpt/0001/";

	function model() {
		// UI5 1.108'de synchronizationMode "None" zorunlu (sonraki sürümlerde kaldırıldı).
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: RPT, synchronizationMode: "None", operationMode: "Server" });
	}

	QUnit.module("Rapor servisi");

	QUnit.test("manifest rpt modelini rptService'e bağlar", function (assert) {
		return fetch(sap.ui.require.toUrl("zdh/main/manifest.json")).then(function (r) { return r.json(); }).then(function (m) {
			assert.equal(m["sap.app"].dataSources.rptService.uri, RPT);
			assert.equal(m["sap.ui5"].models.rpt.dataSource, "rptService");
		});
	});

	QUnit.test("rpt model reads KpiSnap", function (assert) {
		var oModel = model();
		return oModel.bindList("/KpiSnap").requestContexts(0, 500).then(function (aCtx) {
			assert.ok(aCtx.length > 13, aCtx.length + " satır");
			assert.ok(aCtx[0].getProperty("Kpi"));
		});
	});

	QUnit.test("rapor kümeleri veri döndürür", function (assert) {
		var oModel = model();
		return Promise.all(["RptVolume", "RptRepo", "RptSector", "RptUnit", "RptActivity", "RptActivityUser",
			"RptQuality", "RptRetention", "RptSecurity", "RecentActivity"].map(function (sSet) {
			return oModel.bindList("/" + sSet).requestContexts(0, 1000).then(function (a) {
				assert.ok(a.length > 0, sSet + ": " + a.length);
			});
		}));
	});
});
