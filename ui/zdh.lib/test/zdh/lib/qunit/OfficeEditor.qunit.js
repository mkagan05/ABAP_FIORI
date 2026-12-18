/* global QUnit */
sap.ui.define(["zdh/lib/OfficeEditor", "sap/ui/core/Core"], function (OfficeEditor, Core) {
	"use strict";
	var sFixtures = sap.ui.require.toUrl("zdh/lib/test/fixtures/");
	var oConfig = {
		document: { fileType: "docx", key: "D5-4-abc", title: "SZL-2026-0219.docx", url: "https://sap.example.com/file?token=t" },
		documentType: "word",
		editorConfig: { mode: "edit", lang: "tr", callbackUrl: "https://sap.example.com/callback?token=t" },
		token: "eyJ.x.y"
	};
	function place(oEditor) {
		oEditor.placeAt("qunit-fixture");
		// ui5lint-disable-next-line no-deprecated-api -- UI5 1.108'de nextUIUpdate yok
		Core.applyChanges();
		return oEditor;
	}

	QUnit.module("OfficeEditor", {
		beforeEach: function () {
			delete window.DocsAPI;
		},
		afterEach: function () {
			(this.aEditors || []).forEach(function (o) { o.destroy(); });
		}
	});

	QUnit.test("open yapılandırmayı aynen geçirir, ready yayar; close destroyEditor çağırır", function (assert) {
		var oEditor = place(new OfficeEditor({ apiUrl: sFixtures + "fakeDocsApi.js", config: oConfig }));
		this.aEditors = [oEditor];
		var pReady = new Promise(function (resolve) { oEditor.attachEventOnce("ready", resolve); });
		return oEditor.open().then(function () {
			return pReady;
		}).then(function () {
			var oFake = window.__zdhDocsApiLast;
			assert.ok(oEditor.getDomRef().querySelector("#" + oFake.id), "düzenleyici kabı denetimin içinde");
			assert.deepEqual(oFake.config.document, oConfig.document);
			assert.deepEqual(oFake.config.editorConfig, oConfig.editorConfig);
			assert.strictEqual(oFake.config.token, "eyJ.x.y");
			assert.strictEqual(oFake.config.documentType, "word");
			oEditor.close();
			assert.ok(oFake.destroyed, "destroyEditor çağrıldı");
		});
	});

	QUnit.test("iki düzenleyici aynı betiği bir kez yükler; onRequestClose → requestClose", function (assert) {
		var sUrl = sFixtures + "fakeDocsApi.js?once";
		var o1 = place(new OfficeEditor({ apiUrl: sUrl, config: oConfig }));
		var o2 = place(new OfficeEditor({ apiUrl: sUrl, config: oConfig }));
		this.aEditors = [o1, o2];
		var iBefore = window.__zdhDocsApiLoads || 0;
		var bClose = false;
		o2.attachRequestClose(function () { bClose = true; });
		return Promise.all([o1.open(), o2.open()]).then(function () {
			assert.strictEqual(window.__zdhDocsApiLoads - iBefore, 1, "betik bir kez yüklendi");
			window.__zdhDocsApiLast.config.events.onRequestClose();
			assert.ok(bClose, "requestClose yayıldı");
		});
	});

	QUnit.test("betik 404 → error olayı ve ret", function (assert) {
		var oEditor = place(new OfficeEditor({ apiUrl: sFixtures + "yok.js", config: oConfig }));
		this.aEditors = [oEditor];
		var sMsg;
		oEditor.attachError(function (e) { sMsg = e.getParameter("message"); });
		return oEditor.open().then(function () {
			assert.ok(false, "başarmamalı");
		}, function () {
			assert.ok(sMsg, "error olayı: " + sMsg);
		});
	});

	QUnit.test("DocsAPI tanımlamayan betik → error", function (assert) {
		var oEditor = place(new OfficeEditor({ apiUrl: sFixtures + "noDocsApi.js", config: oConfig }));
		this.aEditors = [oEditor];
		var bError = false;
		oEditor.attachError(function () { bError = true; });
		return oEditor.open().then(function () {
			assert.ok(false, "başarmamalı");
		}, function () {
			assert.ok(bError);
		});
	});

	QUnit.test("OnlyOffice onError → error olayı", function (assert) {
		var oEditor = place(new OfficeEditor({ apiUrl: sFixtures + "fakeDocsApi.js", config: oConfig }));
		this.aEditors = [oEditor];
		var sMsg;
		oEditor.attachError(function (e) { sMsg = e.getParameter("message"); });
		return oEditor.open().then(function () {
			window.__zdhDocsApiLast.config.events.onError({ data: { errorCode: -4, errorDescription: "Download failed" } });
			assert.strictEqual(sMsg, "Download failed (-4)");
		});
	});
});
