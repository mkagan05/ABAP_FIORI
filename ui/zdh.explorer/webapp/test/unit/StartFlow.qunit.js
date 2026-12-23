/* global QUnit */
sap.ui.define(["zdh/explorer/ext/controller/StartFlow"], function (StartFlow) {
	"use strict";

	QUnit.module("StartFlow");

	QUnit.test("posts DocId and FlowId to the startFlow collection action", function (assert) {
		var aCalls = [];
		var oHttp = { post: function (sPath, oBody) {
			aCalls.push([sPath, oBody]);
			return Promise.resolve({});
		} };
		return StartFlow.run(oHttp, "00000000-0000-0000-0000-0000000000d1", "WF01").then(function () {
			assert.deepEqual(aCalls, [["FlowInstance/com.sap.gateway.srvd.zui_dh_wf.v0001.startFlow",
				{ DocId: "00000000-0000-0000-0000-0000000000d1", FlowId: "WF01" }]]);
		});
	});

	QUnit.test("no flow assigned: nothing is posted", function (assert) {
		var oHttp = { post: function () {
			assert.ok(false, "post");
		} };
		return StartFlow.run(oHttp, "00000000-0000-0000-0000-0000000000d1", "").then(function (v) {
			assert.strictEqual(v, null);
		});
	});
});
