/* global QUnit */
sap.ui.define(["zdh/lib/ODataHttp"], function (ODataHttp) {
	"use strict";
	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var FOLDER = "00000000-0000-0000-0000-0000000000f4";

	function http(sClient) {
		return new ODataHttp(MAIN, function (sUrl, oInit) {
			return window.fetch(sUrl + (sUrl.indexOf("?") < 0 ? "?" : "&") + "sap-client=" + sClient, oInit);
		});
	}
	function rows(oHttp, sSet, sDocId) {
		return oHttp.get(sSet + "?$filter=" + encodeURIComponent("DocId eq " + sDocId)).then(function (o) { return o.value; });
	}

	QUnit.module("Belge sahte servisi");

	QUnit.test("createWithFile: belge, ilk sürüm, indeks, klasör ve nesne bağı tek eylemde oluşur", function (assert) {
		var oHttp = http("941");
		return oHttp.post("Document/" + NS + "createWithFile", {
			Doctype: "INVOICE", Title: "Yeni fatura", FileName: "yeni.pdf", Mime: "application/pdf", Content: "YWJj", DupReason: "",
			IndexJson: '[{"field":"VENDOR","value":"V9"}]', FolderId: FOLDER, BoType: "BKPF", BoKey: "2000 1 2026"
		}).then(function (oDoc) {
			assert.ok(oDoc.DocId, "belge kimliği döner");
			assert.strictEqual(oDoc.Status, "A");
			assert.strictEqual(oDoc.CurVer, 1);
			assert.strictEqual(oDoc.Title, "Yeni fatura");
			return Promise.all(["DocVersion", "DocIndex", "DocFolder", "DocObject"].map(function (s) {
				return rows(oHttp, s, oDoc.DocId);
			}));
		}).then(function (a) {
			assert.strictEqual(a[0].length, 1, "ilk sürüm");
			assert.strictEqual(a[0][0].VerNo, 1);
			assert.strictEqual(a[0][0].FileName, "yeni.pdf");
			assert.deepEqual(a[1].map(function (i) { return i.Fieldname + "=" + i.ValueC; }), ["VENDOR=V9"]);
			assert.deepEqual(a[2].map(function (f) { return f.FolderId; }), [FOLDER]);
			assert.deepEqual(a[3].map(function (o) { return o.BoType + ":" + o.BoKey; }), ["BKPF:2000 1 2026"]);
		});
	});

	QUnit.test("createWithFile: taslak durumu ve boş klasör; dosya adı yoksa 168", function (assert) {
		var oHttp = http("942");
		return oHttp.post("Document/" + NS + "createWithFile", {
			Doctype: "INVOICE", Title: "Taslak", FileName: "t.pdf", Content: "YWJj", IndexJson: "[]", Status: "D"
		}).then(function (oDoc) {
			assert.strictEqual(oDoc.Status, "D");
			return rows(oHttp, "DocFolder", oDoc.DocId);
		}).then(function (aFolders) {
			assert.strictEqual(aFolders.length, 0);
			return oHttp.post("Document/" + NS + "createWithFile", { Doctype: "INVOICE", Title: "x", FileName: "", IndexJson: "[]" });
		}).then(function () {
			assert.ok(false, "reddedilmeliydi");
		}, function (oError) {
			assert.strictEqual(oError.code, "ZDH_MSG/168");
		});
	});

	QUnit.test("çöpe atılan taslak geri yüklenince taslak kalır; etkin belge etkin döner", function (assert) {
		var oHttp = http("943");
		function roundTrip(sStatus) {
			var sKey;
			return oHttp.post("Document/" + NS + "createWithFile", {
				Doctype: "INVOICE", Title: "Durum " + sStatus, FileName: "d.pdf", Content: "YWJj", IndexJson: "[]", Status: sStatus
			}).then(function (oDoc) {
				sKey = "Document(" + oDoc.DocId + ")/" + NS;
				return oHttp.post(sKey + "moveToTrash", {}, "*");
			}).then(function (oDoc) {
				assert.strictEqual(oDoc.Status, "T", sStatus + " → çöp");
				return oHttp.post(sKey + "restore", {}, "*");
			}).then(function (oDoc) {
				return oDoc.Status;
			});
		}
		return roundTrip("D").then(function (sStatus) {
			assert.strictEqual(sStatus, "D", "taslak arşivlenmeden etkin olmaz");
			return roundTrip("A");
		}).then(function (sStatus) {
			assert.strictEqual(sStatus, "A");
		});
	});
});
