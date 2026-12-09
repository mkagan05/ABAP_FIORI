/* global QUnit */
sap.ui.define(["zdh/main/model/AppPaths"], function (AppPaths) {
	"use strict";

	var BASE = "/sap/public/bc/ui5_ui5/resources/";

	function toUrl(mKnown) {
		return function (sName) {
			return mKnown[sName] || BASE + sName;
		};
	}

	QUnit.module("AppPaths");

	QUnit.test("uygulama dizini yolu bildirmediyse BSP yolları kaydedilir", function (assert) {
		var mPaths = AppPaths.missing(toUrl({}));
		assert.deepEqual(mPaths, {
			"zdh/explorer": "/sap/bc/ui5_ui5/sap/zdh_explorer",
			"zdh/cabinet": "/sap/bc/ui5_ui5/sap/zdh_cabinet",
			"zdh/upload": "/sap/bc/ui5_ui5/sap/zdh_upload",
			"zdh/admin": "/sap/bc/ui5_ui5/sap/zdh_admin"
		});
	});

	QUnit.test("bilinen yollara dokunulmaz (Launchpad uygulama dizini ya da yerel sandbox)", function (assert) {
		var mPaths = AppPaths.missing(toUrl({
			"zdh/explorer": "../apps/zdh.explorer",
			"zdh/cabinet": "/sap/bc/ui5_ui5/sap/zdh_cabinet",
			"zdh/upload": "../apps/zdh.upload",
			"zdh/admin": "../apps/zdh.admin"
		}));
		assert.deepEqual(mPaths, {});
	});
});
