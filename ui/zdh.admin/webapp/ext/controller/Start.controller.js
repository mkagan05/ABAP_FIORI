sap.ui.define(["sap/fe/core/PageController"], function (PageController) {
	"use strict";

	/**
	 * Yönetim açılış sayfası: her kart bir varlığın Liste Raporu rotasına gider.
	 * DocHubUserPref-manage (page=UserPref) ile açılınca doğrudan dil tercihi listesine geçer.
	 */
	return PageController.extend("zdh.admin.ext.controller.Start", {
		onAfterRendering: function () {
			var mParams = (this.getAppComponent().getComponentData() || {}).startupParameters || {};
			if (!this._bRedirected && mParams.page && mParams.page[0] === "UserPref") {
				this._bRedirected = true;
				this.routing.navigateToRoute("UserPrefList");
			}
		},

		onCardPress: function (oEvent) {
			this.routing.navigateToRoute(oEvent.getSource().data("route"));
		}
	});
});
