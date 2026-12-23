sap.ui.define(["sap/fe/core/AppComponent"], function (AppComponent) {
	"use strict";

	/**
	 * DocHub belge gezgini: Fiori Elements V4 liste raporu (SearchResult) + belge nesne sayfası (Document).
	 * "cfg" modeli (manifestte tanımlı; FE ExtensionAPI yalnız manifest modellerini verir): başlık eylemlerinin
	 * kullandığı ikincil servis adresleri (akış servisi).
	 */
	return AppComponent.extend("zdh.explorer.Component", {
		metadata: {
			manifest: "json"
		},

		init: function () {
			AppComponent.prototype.init.apply(this, arguments);
			this.getModel("cfg").setData({
				wfUrl: this.getManifestObject().resolveUri(this.getManifestEntry("/sap.app/dataSources/wfService/uri")),
				mainUrl: this.getManifestObject().resolveUri(this.getManifestEntry("/sap.app/dataSources/mainService/uri")),
				collabUrl: this.getManifestObject().resolveUri(this.getManifestEntry("/sap.app/dataSources/collabService/uri"))
			});
		}
	});
});
