/* global QUnit */
sap.ui.define(["zdh/explorer/ext/controller/NewVersionFlow"], function (NewVersionFlow) {
	"use strict";

	var DOC = "00000000-0000-0000-0000-0000000000d1";
	var PATH = "Document(DocId=" + DOC + ")/com.sap.gateway.srvd.zui_dh_main.v0001.uploadNewVersion";

	function deps(aResults, vReason) {
		var oDeps = {
			calls: [],
			reasons: 0,
			http: {
				post: function (sPath, oBody) {
					oDeps.calls.push({ path: sPath, body: oBody });
					var v = aResults.shift();
					return v instanceof Error ? Promise.reject(v) : Promise.resolve(v || {});
				}
			},
			base64: function () {
				return Promise.resolve("QUJD");
			},
			askReason: function () {
				oDeps.reasons++;
				return Promise.resolve(vReason);
			}
		};
		return oDeps;
	}

	function error(sCode) {
		var o = new Error("server says " + sCode);
		o.code = sCode;
		return o;
	}

	var oFile = new File(["ABC"], "fatura-v2.pdf", { type: "application/pdf" });

	QUnit.module("NewVersionFlow");

	QUnit.test("posts file name, mime and base64 content to the bound action", function (assert) {
		var oDeps = deps([{}]);
		return NewVersionFlow.run(oFile, DOC, oDeps).then(function (oResult) {
			assert.strictEqual(oResult.status, "ok");
			assert.strictEqual(oDeps.calls.length, 1);
			assert.strictEqual(oDeps.calls[0].path, PATH);
			assert.deepEqual(oDeps.calls[0].body,
				{ FileName: "fatura-v2.pdf", Mime: "application/pdf", Content: "QUJD", DupReason: "" });
			assert.strictEqual(oDeps.reasons, 0);
		});
	});

	QUnit.test("empty mime becomes application/octet-stream", function (assert) {
		var oDeps = deps([{}]);
		return NewVersionFlow.run(new File(["x"], "plan.dwg"), DOC, oDeps).then(function () {
			assert.strictEqual(oDeps.calls[0].body.Mime, "application/octet-stream");
		});
	});

	QUnit.test("asks for a reason when the server requires one (ZDH/033) and retries with it", function (assert) {
		var oDeps = deps([error("ZDH/033"), {}], "imzalı kopya");
		return NewVersionFlow.run(oFile, DOC, oDeps).then(function (oResult) {
			assert.strictEqual(oResult.status, "ok");
			assert.strictEqual(oDeps.reasons, 1);
			assert.strictEqual(oDeps.calls.length, 2);
			assert.strictEqual(oDeps.calls[1].body.DupReason, "imzalı kopya");
		});
	});

	QUnit.test("stops when the user cancels the reason", function (assert) {
		var oDeps = deps([error("ZDH/033")], null);
		return NewVersionFlow.run(oFile, DOC, oDeps).then(function (oResult) {
			assert.strictEqual(oResult.status, "cancelled");
			assert.strictEqual(oDeps.calls.length, 1);
		});
	});

	QUnit.test("other errors are passed on", function (assert) {
		var oDeps = deps([error("ZDH/002")]);
		return NewVersionFlow.run(oFile, DOC, oDeps).then(function () {
			assert.ok(false, "should fail");
		}, function (oError) {
			assert.strictEqual(oError.code, "ZDH/002");
			assert.strictEqual(oDeps.reasons, 0);
		});
	});
});
