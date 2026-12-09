sap.ui.define([], function () {
	"use strict";

	/** Kabuğun iç içe açtığı uygulamalar ve ABAP deposundaki BSP adları (ui5-deploy.yaml) */
	var APPS = {
		"zdh/explorer": "zdh_explorer",
		"zdh/cabinet": "zdh_cabinet",
		"zdh/upload": "zdh_upload",
		"zdh/admin": "zdh_admin"
	};

	/**
	 * İç içe uygulamaların modül yolları. Launchpad bunları normalde uygulama dizininden (manifest
	 * sap.ui5/dependencies/components) bildirir; bildirmediyse yol UI5 kaynak köküne düşer ve yükleme
	 * başarısız olur. Bu durumda ABAP deposundaki BSP yolu kullanılır.
	 * @namespace
	 */
	return {
		/**
		 * @param {function(string): string} fnToUrl sap.ui.require.toUrl
		 * @returns {Object<string, string>} kaydedilmesi gereken yollar (sap.ui.loader.config paths)
		 */
		missing: function (fnToUrl) {
			var sBase = fnToUrl("sap/ui/core").replace(/sap\/ui\/core$/, ""),
				mPaths = {};
			Object.keys(APPS).forEach(function (sName) {
				if (fnToUrl(sName) === sBase + sName) {
					mPaths[sName] = "/sap/bc/ui5_ui5/sap/" + APPS[sName];
				}
			});
			return mPaths;
		}
	};
});
