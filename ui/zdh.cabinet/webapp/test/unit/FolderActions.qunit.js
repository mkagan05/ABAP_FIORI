sap.ui.define([
	"zdh/cabinet/model/FolderActions",
	"zdh/lib/ODataHttp",
	"sap/base/i18n/ResourceBundle"
], function (FolderActions, ODataHttp, ResourceBundle) {
	"use strict";

	var URL = "/svc/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001";
	var oBundle = ResourceBundle.create({ bundleName: "zdh.lib.i18n.i18n", supportedLocales: ["en"], fallbackLocale: "en" });

	function fakeFetch(aResponses) {
		var aCalls = [];
		var fn = function (sUrl, oInit) {
			aCalls.push({ url: sUrl, init: oInit || {} });
			var o = aResponses.shift();
			return Promise.resolve({
				ok: o.status < 400,
				status: o.status,
				headers: { get: function (s) { return (o.headers || {})[s.toLowerCase()] || null; } },
				json: function () { return o.body === undefined ? Promise.reject(new Error("-")) : Promise.resolve(o.body); }
			});
		};
		fn.calls = aCalls;
		return fn;
	}
	var TOKEN = { status: 200, headers: { "x-csrf-token": "T" }, body: {} };

	QUnit.module("FolderActions");

	QUnit.test("delete non-empty shows 041 message", function (assert) {
		var fnFetch = fakeFetch([TOKEN, { status: 400, body: { error: { code: "ZDH/041", message: "Folder is not empty" } } }]);
		var oActions = new FolderActions(new ODataHttp(URL, fnFetch));
		return oActions.remove("A").then(function () {
			assert.ok(false, "reddedilmeliydi");
		}, function (oError) {
			assert.strictEqual(fnFetch.calls[1].url, URL + "Folder(A)");
			assert.strictEqual(fnFetch.calls[1].init.method, "DELETE");
			assert.strictEqual(FolderActions.errorText(oError, oBundle), oBundle.getText("msg.folderNotEmpty"));
			assert.strictEqual(FolderActions.errorText({ code: "ZDH/043", message: "srv" }, oBundle), "srv", "diğerleri sunucu iletisi");
		});
	});

	QUnit.test("create sends name text, move calls the action, rename falls back to create", function (assert) {
		var fnFetch = fakeFetch([
			TOKEN,
			{ status: 201, body: { FolderId: "N" } },
			{ status: 200, body: { FolderId: "N" } },
			{ status: 404, body: { error: { code: "/IWBEP/CM_V4_RUNTIME/021", message: "not found" } } },
			{ status: 201, body: {} }
		]);
		var oActions = new FolderActions(new ODataHttp(URL, fnFetch));
		return oActions.create("P", "INV", "Invoices", "tr").then(function (oFolder) {
			assert.strictEqual(oFolder.FolderId, "N");
			assert.deepEqual(JSON.parse(fnFetch.calls[1].init.body), { ParentId: "P", Code: "INV", _FolderTx: [{ Lang: "tr", Text: "Invoices" }] });
			return oActions.move("N", "Q");
		}).then(function () {
			assert.strictEqual(fnFetch.calls[2].url, URL + "Folder(N)/" + NS + ".move");
			assert.deepEqual(JSON.parse(fnFetch.calls[2].init.body), { NewParent: "Q" });
			return oActions.rename("N", "tr", "Faturalar");
		}).then(function () {
			assert.strictEqual(fnFetch.calls[3].url, URL + "FolderText(FolderId=N,Lang='tr')");
			assert.strictEqual(fnFetch.calls[3].init.method, "PATCH");
			assert.strictEqual(fnFetch.calls[4].url, URL + "Folder(N)/_FolderTx");
			assert.deepEqual(JSON.parse(fnFetch.calls[4].init.body), { Lang: "tr", Text: "Faturalar" });
		});
	});
});
