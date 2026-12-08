sap.ui.define([
	"sap/ui/core/mvc/ControllerExtension",
	"./FacetPanel.controller"
], function (ControllerExtension, FacetPanel) {
	"use strict";

	/**
	 * Liste raporu uzantısı:
	 * - SearchResult satırı Document nesne sayfasını açar (farklı varlık kümesi olduğu için yönlendirme elle yapılır),
	 * - DocId başlangıç parametresiyle (DocHubDocument-display) doğrudan belgeyi açar,
	 * - filtre çubuğunun altına faset panelini ekler.
	 */
	return ControllerExtension.extend("zdh.explorer.ext.controller.ListReportExt", {
		override: {
			onInit: function () {
				this._oFacets = new FacetPanel(this.base);
			},

			onAfterRendering: function () {
				if (!this._bFacetsPlaced) {
					this._bFacetsPlaced = true;
					this._oFacets.place();
				}
				if (!this._bStartupHandled) {
					this._bStartupHandled = true;
					var oData = this.base.getAppComponent().getComponentData() || {};
					var aDocId = oData.startupParameters && oData.startupParameters.DocId;
					if (aDocId && aDocId[0]) {
						this.openDocument(aDocId[0]);
					}
				}
			},

			onExit: function () {
				this._oFacets.destroy();
			},

			routing: {
				onBeforeNavigation: function (mParams) {
					var oCtx = mParams && mParams.bindingContext;
					if (oCtx && oCtx.getPath().indexOf("/SearchResult") === 0) {
						this.openDocument(oCtx.getProperty("DocId"));
						return true;
					}
					return false;
				}
			}
		},

		/**
		 * Belge nesne sayfasını açar.
		 * @param {string} sDocId belge kimliği (GUID)
		 */
		openDocument: function (sDocId) {
			this.base.getExtensionAPI().routing.navigateToRoute("DocumentObjectPage", { key: "DocId=" + sDocId });
		}
	});
});
