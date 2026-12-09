/* global QUnit */
sap.ui.define(["sap/ui/model/odata/v4/ODataModel"], function (ODataModel) {
	"use strict";
	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var COLLAB = "/sap/opu/odata4/sap/zui_dh_collab_o4/srvd/sap/zui_dh_collab/0001/";

	function model(sUrl) {
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: sUrl + "?sap-client=903", synchronizationMode: "None", operationMode: "Server", groupId: "$direct" });
	}
	function run(oBinding) {
		// ui5lint-disable-next-line no-deprecated-api
		return oBinding.execute();
	}

	QUnit.module("Teslim al / teslim et (sahte servis)");

	QUnit.test("checkOut kilitler, ikinci checkOut 098; checkIn açar, ikinci checkIn 099", function (assert) {
		var oModel = model(MAIN);
		var oDoc = oModel.bindContext("/Document(DocId=00000000-0000-0000-0000-0000000000d2)");
		function act(sName) {
			return run(oModel.bindContext(NS + sName + "(...)", oDoc.getBoundContext()));
		}
		function code(oPromise, sMsgno) {
			return oPromise.then(function () { assert.ok(false, sMsgno + " bekleniyordu"); },
				function (oError) { assert.equal(oError.error && oError.error.code, "ZDH_MSG/" + sMsgno, oError.message); });
		}
		return oDoc.requestObject().then(function () {
			return act("checkOut");
		}).then(function () {
			return oDoc.getBoundContext().requestSideEffects(["CheckedOutBy", "CheckedOutByMe"]);
		}).then(function () {
			assert.ok(oDoc.getBoundContext().getProperty("CheckedOutBy"), "kilitli");
			assert.strictEqual(oDoc.getBoundContext().getProperty("CheckedOutByMe"), true);
			return code(act("checkOut"), "098");
		}).then(function () {
			return act("checkIn");
		}).then(function () {
			return code(act("checkIn"), "099");
		});
	});

	QUnit.test("gezgin işbirliği servisine ulaşır", function (assert) {
		return model(COLLAB).bindList("/Comment").requestContexts(0, 10).then(function (a) {
			assert.equal(a.length, 3);
		});
	});
});
