sap.ui.define([
	"sap/ui/core/mvc/ControllerExtension",
	"sap/ui/mdc/p13n/StateUtil",
	"zdh/lib/AppNav",
	"./FacetPanel.controller",
	"./StatusFilter"
], function (ControllerExtension, StateUtil, AppNav, FacetPanel, StatusFilter) {
	"use strict";

	/** SearchResult.Status için Common.FilterDefaultValue (ZC_DH_SearchResult meta verisi) */
	var DEFAULT_STATUS = "A";

	/**
	 * Liste raporu uzantısı:
	 * - SearchResult satırı Document nesne sayfasını açar (farklı varlık kümesi olduğu için yönlendirme elle yapılır),
	 * - DocId başlangıç parametresiyle (DocHubDocument-display) doğrudan belgeyi açar,
	 * - filtre çubuğunun altına faset panelini ekler,
	 * - DocHub kabuğunun "Çöp kutusu" menüsünden gelen durum süzgecini (AppNav liste durumu) uygular.
	 */
	return ControllerExtension.extend("zdh.explorer.ext.controller.ListReportExt", {
		override: {
			onInit: function () {
				this._oFacets = new FacetPanel(this.base);
				this._sStatus = "";
				this._fnStatus = this.applyStatus.bind(this);
				this._fnSearch = this.applySearch.bind(this);
				AppNav.onListStatus(this._fnStatus);
				AppNav.onListSearch(this._fnSearch);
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
					this.applyStatus(AppNav.listStatus()).then(function () {
						return this.applySearch(AppNav.takeListSearch());
					}.bind(this));
				}
			},

			onExit: function () {
				this._oFacets.destroy();
				AppNav.offListStatus(this._fnStatus);
				AppNav.offListSearch(this._fnSearch);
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
		 * Durum süzgecini filtre çubuğuna uygular.
		 * @param {string} sStatus istenen durum ("T" = çöp kutusu, "" = süzgeç yok)
		 * @returns {Promise} uygulandıktan sonra çözülür
		 */
		applyStatus: function (sStatus) {
			var sPrevious = this._sStatus;
			this._sStatus = sStatus || "";
			return this._withBar(function (oBar) {
				return StatusFilter.apply(oBar, sStatus, sPrevious, DEFAULT_STATUS);
			});
		},

		/**
		 * Kabuğun genel arama metnini uygular.
		 * @param {string} sText aranan metin
		 * @returns {Promise} uygulandıktan sonra çözülür
		 */
		applySearch: function (sText) {
			return this._withBar(function (oBar) {
				return StatusFilter.search(oBar, sText);
			});
		},

		_withBar: function (fn) {
			var oFilterBar = this.base.getView().byId("fe::FilterBar::SearchResult");
			if (!oFilterBar) {
				return Promise.resolve();
			}
			return oFilterBar.initialized().then(function () {
				return fn({
					setConditions: function (oFilter) {
						return StateUtil.applyExternalState(oFilterBar, { filter: oFilter });
					},
					search: function () {
						oFilterBar.triggerSearch();
					}
				});
			});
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
