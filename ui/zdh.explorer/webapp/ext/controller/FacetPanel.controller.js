sap.ui.define([
	"sap/ui/base/Object",
	"sap/ui/core/Fragment",
	"sap/ui/model/json/JSONModel",
	"sap/m/Token",
	"zdh/lib/EChart",
	"zdh/lib/echartsTheme",
	"zdh/explorer/ext/controller/FacetFilters"
], function (BaseObject, Fragment, JSONModel, Token, EChart, echartsTheme, FacetFilters) {
	"use strict";

	var MAX_FIELDS = 4;

	/**
	 * Faset paneli: FacetCount'u liste ile aynı filtrelerle okur, her alan için yatay çubuk grafik çizer.
	 * Çubuğa tıklama filtre ekler: DOCTYPE → DocType; dizin alanı → IndexFilter JSON koşulu.
	 * ORG fasetinde tıklama yok (arama sorgusu Aşama 1'de OrgId süzmez).
	 */
	return BaseObject.extend("zdh.explorer.ext.controller.FacetPanel", {
		constructor: function (oBase) {
			BaseObject.call(this);
			this._oBase = oBase;
			this._oModel = new JSONModel({ fields: [], conditions: [] });
		},

		place: function () {
			var oView = this._oBase.getView();
			var that = this;
			return Fragment.load({
				id: oView.getId() + "--facets",
				name: "zdh.explorer.ext.fragment.FacetPanel",
				controller: this
			}).then(function (oPanel) {
				that._oPanel = oPanel;
				oPanel.setModel(that._oModel, "facets");
				oView.addDependent(oPanel);
				var oPage = oView.byId("fe::ListReport");
				oPage.getHeader().addContent(oPanel);
				var oFilterBar = that._filterBar();
				oFilterBar.attachSearch(that.refresh, that);
				return that.refresh();
			});
		},

		_filterBar: function () {
			return this._oBase.getView().byId("fe::FilterBar::SearchResult");
		},

		_api: function () {
			return this._oBase.getExtensionAPI();
		},

		/**
		 * Mevcut filtrelerle sayıları yeniden okur.
		 * @returns {Promise} okuma bitince
		 */
		refresh: function () {
			var mFilters = this._api().getFilters() || {};
			var mParams = { $orderby: "Field,Cnt desc", $$groupId: "$auto" };
			if (mFilters.search) {
				mParams.$search = mFilters.search;
			}
			this._syncConditions();
			var oBinding = this._oBase.getView().getModel().bindList("/FacetCount", null, null, FacetFilters.keep(mFilters.filters), mParams);
			var that = this;
			this.iRequests = (this.iRequests || 0) + 1;
			return oBinding.requestContexts(0, 500).then(function (aCtx) {
				that._render(aCtx.map(function (oCtx) {
					return oCtx.getObject();
				}));
			}, function () {
				// Sayılar okunamadıysa eski sayılar yeni listeyle yan yana durmasın.
				that._render([]);
			});
		},

		_currentIndexConditions: function () {
			var mConditions = this._filterBar().getConditions() || {};
			var aCond = mConditions.IndexFilter || [];
			var sJson = aCond.length ? aCond[aCond.length - 1].values[0] : "";
			try {
				var a = JSON.parse(sJson || "[]");
				return Array.isArray(a) ? a : [];
			} catch (e) {
				return [];
			}
		},

		_syncConditions: function () {
			this._oModel.setProperty("/conditions", this._currentIndexConditions().map(function (c) {
				return { field: c.field, low: c.low, text: c.field + " = " + c.low };
			}));
		},

		_render: function (aRows) {
			var mByField = {};
			aRows.forEach(function (r) {
				(mByField[r.Field] = mByField[r.Field] || []).push(r);
			});
			var oBox = this._oPanel.getContent()[1];
			oBox.destroyItems();
			var oI18n = this._oBase.getView().getModel("i18n").getResourceBundle();
			var that = this;
			var aFields = Object.keys(mByField).slice(0, MAX_FIELDS);
			this._oModel.setProperty("/fields", aFields);
			aFields.forEach(function (sField) {
				var aRowsOfField = mByField[sField].slice(0, 10).reverse();
				var sTitle = oI18n.hasText("facet" + sField) ? oI18n.getText("facet" + sField) : sField;
				var oChart = new EChart({
					height: Math.max(120, 40 + aRowsOfField.length * 26) + "px",
					width: "280px",
					option: {
						title: { text: sTitle, textStyle: { fontSize: 13 } },
						grid: { left: 110, right: 24, top: 30, bottom: 10 },
						xAxis: { type: "value", minInterval: 1 },
						yAxis: { type: "category", data: aRowsOfField.map(function (r) { return r.ValueText || r.Value; }) },
						series: [{
							type: "bar",
							barMaxWidth: 18,
							itemStyle: { color: echartsTheme.colors.accent },
							data: aRowsOfField.map(function (r) {
								return { value: r.Cnt, field: r.Field, key: r.Value };
							})
						}]
					}
				});
				oChart.data("facetField", sField);
				oChart.attachChartClick(that.onFacetClick, that);
				oBox.addItem(oChart);
			});
		},

		/**
		 * Çubuk tıklaması: filtre ekler ve aramayı yeniler.
		 * @param {sap.ui.base.Event} oEvent chartClick olayı
		 * @returns {Promise} filtre uygulanınca
		 */
		onFacetClick: function (oEvent) {
			var oData = oEvent.getParameter("data") || {};
			if (!oData.field || oData.field === "ORG") {
				return Promise.resolve();
			}
			var oApi = this._api();
			var oFilterBar = this._filterBar();
			if (oData.field === "DOCTYPE") {
				return oApi.setFilterValues("DocType", []).then(function () {
					return oApi.setFilterValues("DocType", "EQ", oData.key);
				}).then(function () {
					return oFilterBar.triggerSearch();
				});
			}
			var aCond = this._currentIndexConditions().filter(function (c) {
				return c.field !== oData.field;
			});
			aCond.push({ field: oData.field, op: "EQ", low: oData.key });
			return this._setIndexConditions(aCond);
		},

		onRemoveCondition: function (oEvent) {
			var sField = oEvent.getSource().data("field");
			return this._setIndexConditions(this._currentIndexConditions().filter(function (c) {
				return c.field !== sField;
			}));
		},

		_setIndexConditions: function (aCond) {
			var oApi = this._api();
			var oFilterBar = this._filterBar();
			return oApi.setFilterValues("IndexFilter", []).then(function () {
				return aCond.length ? oApi.setFilterValues("IndexFilter", "EQ", JSON.stringify(aCond)) : null;
			}).then(function () {
				return oFilterBar.triggerSearch();
			});
		},

		destroy: function () {
			if (this._oPanel) {
				this._oPanel.destroy();
			}
			this._oModel.destroy();
			BaseObject.prototype.destroy.apply(this, arguments);
		}
	});
});
