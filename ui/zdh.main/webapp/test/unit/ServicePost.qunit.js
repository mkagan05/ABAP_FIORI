/* global QUnit */
sap.ui.define(["zdh/main/model/ServicePost", "sap/ui/model/odata/v4/ODataModel"], function (ServicePost, ODataModel) {
	"use strict";
	var WF = "/sap/opu/odata4/sap/zui_dh_wf_o4/srvd/sap/zui_dh_wf/0001/";

	// Ayrı sahte kiracı: OPA yolculuğunun vekâlet verisi değişmesin.
	function tenantFetch(sUrl, oInit) {
		return window.fetch(sUrl + (sUrl.indexOf("?") < 0 ? "?" : "&") + "sap-client=932", oInit);
	}

	QUnit.module("Model hizmetine doğrudan oluşturma");

	QUnit.test("reddedilen oluşturma sunucu iletisiyle reddedilir; düzeltilmiş istek ardından kaydedilir", function (assert) {
		// ui5lint-disable-next-line no-deprecated-api
		var oModel = new ODataModel({ serviceUrl: WF, synchronizationMode: "None", operationMode: "Server" });
		var oRow = { Uname: "TESTUSER", DateFrom: "2027-01-10", Subst: "TESTUSER", DateTo: "2027-01-12" };
		return ServicePost.create(oModel, "Subst", oRow, tenantFetch).then(function () {
			assert.ok(false, "vekil kendisi: hata bekleniyordu");
		}, function (oError) {
			assert.ok(/Vekil kendisi olamaz/.test(oError.message), "sunucu iletisi: " + oError.message);
			return ServicePost.create(oModel, "Subst", Object.assign({}, oRow, { Subst: "MAYDIN" }), tenantFetch);
		}).then(function (oCreated) {
			assert.strictEqual(oCreated.Subst, "MAYDIN", "eski başarısız istek yeniden gönderilmedi");
		});
	});
});
