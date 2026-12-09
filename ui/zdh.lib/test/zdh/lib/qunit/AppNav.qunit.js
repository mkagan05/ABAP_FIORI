/* global QUnit */
sap.ui.define(["zdh/lib/AppNav", "sap/m/library"], function (AppNav, mobileLibrary) {
	"use strict";

	QUnit.module("AppNav", {
		afterEach: function () {
			AppNav.clearShell();
			AppNav.setListStatus("");
			AppNav.takeListSearch();
		}
	});

	QUnit.test("kabuk yokken belge bağlantısı eski FLP niyetine gider", function (assert) {
		assert.strictEqual(AppNav.documentHref("D1"), "#DocHubDocument-display?DocId=D1");
	});

	QUnit.test("kabuk kayıtlıyken bağlantı kabuğun içindeki belge sayfasıdır", function (assert) {
		AppNav.setShell({ documentHash: function (sId) { return "#DocHub-manage&/docs&/Document(DocId=" + sId + ")"; } });
		assert.strictEqual(AppNav.documentHref("D1"), "#DocHub-manage&/docs&/Document(DocId=D1)");
	});

	QUnit.test("toDocument kabukta kabuğa devreder, sayfadan çıkmaz", function (assert) {
		var aCalls = [];
		var fnRedirect = mobileLibrary.URLHelper.redirect;
		mobileLibrary.URLHelper.redirect = function (sUrl) { aCalls.push("redirect " + sUrl); };
		AppNav.setShell({ documentHash: function () { return ""; }, toDocument: function (sId) { aCalls.push("shell " + sId); } });
		AppNav.toDocument("D2");
		AppNav.clearShell();
		AppNav.toDocument("D3");
		mobileLibrary.URLHelper.redirect = fnRedirect;
		assert.deepEqual(aCalls, ["shell D2", "redirect #DocHubDocument-display?DocId=D3"]);
	});

	QUnit.test("belge kimliği URL için kodlanır", function (assert) {
		assert.strictEqual(AppNav.documentHref("a b&c"), "#DocHubDocument-display?DocId=a%20b%26c");
	});

	QUnit.test("liste durumu: abone değişikliği alır, aynı değer tekrar bildirilmez", function (assert) {
		var aSeen = [];
		var fnListener = function (sStatus) { aSeen.push(sStatus); };
		AppNav.onListStatus(fnListener);
		AppNav.setListStatus("T");
		AppNav.setListStatus("T");
		AppNav.setListStatus("");
		AppNav.offListStatus(fnListener);
		AppNav.setListStatus("T");
		assert.deepEqual(aSeen, ["T", ""]);
		assert.strictEqual(AppNav.listStatus(), "T", "son değer okunabilir (geç açılan liste için)");
	});

	QUnit.test("genel arama: abone metni alır, liste açılınca bekleyen metin bir kez alınır", function (assert) {
		var aSeen = [];
		var fnListener = function (sText) { aSeen.push(sText); };
		AppNav.onListSearch(fnListener);
		AppNav.setListSearch("F-26050");
		AppNav.offListSearch(fnListener);
		assert.deepEqual(aSeen, ["F-26050"]);
		assert.strictEqual(AppNav.takeListSearch(), "F-26050", "geç açılan liste bekleyen aramayı alır");
		assert.strictEqual(AppNav.takeListSearch(), "", "ikinci kez alınmaz");
	});
});
