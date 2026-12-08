sap.ui.define([
	"sap/ui/core/Control",
	"sap/ui/core/Core",
	"sap/ui/core/ResizeHandler",
	"./echartsTheme",
	"./i18n",
	"./thirdparty/echarts/echarts.min",
	"./thirdparty/echarts/locale/TR",
	"./thirdparty/echarts/locale/RU"
], function (Control, Core, ResizeHandler, echartsTheme, i18n, echarts, oLocaleTR, oLocaleRU) {
	"use strict";

	echartsTheme.register(echarts, { TR: oLocaleTR, RU: oLocaleRU });

	/**
	 * Apache ECharts sarmalayıcısı; zdh-maki teması, erişilebilirlik (aria + desen) açık.
	 * @class
	 * @extends sap.ui.core.Control
	 * @alias zdh.lib.EChart
	 * @public
	 */
	var EChart = Control.extend("zdh.lib.EChart", {
		metadata: {
			library: "zdh.lib",
			properties: {
				/** ECharts seçenek nesnesi */
				option: { type: "object" },
				height: { type: "sap.ui.core.CSSSize", defaultValue: "300px" },
				width: { type: "sap.ui.core.CSSSize", defaultValue: "100%" },
				/** "canvas" | "svg" */
				renderer: { type: "string", defaultValue: "canvas" }
			},
			events: {
				chartClick: {
					parameters: {
						name: { type: "string" },
						value: { type: "any" },
						data: { type: "any" }
					}
				}
			}
		},

		renderer: {
			apiVersion: 2,
			render: function (oRm, oControl) {
				oRm.openStart("div", oControl);
				oRm.class("zdhEChart");
				oRm.style("height", oControl.getHeight());
				oRm.style("width", oControl.getWidth());
				oRm.attr("role", "img");
				oRm.openEnd();
				oRm.close("div");
			}
		}
	});

	EChart.prototype.onBeforeRendering = function () {
		this._dispose();
	};

	EChart.prototype.onAfterRendering = function () {
		var oDom = this.getDomRef();
		// ui5lint-disable-next-line no-deprecated-api -- hedef sürüm 1.108: Theming 1.118'de geldi
		var sTheme = echartsTheme.themeFor(Core.getConfiguration().getTheme());
		this._oChart = echarts.init(oDom, sTheme, {
			renderer: this.getRenderer() === "svg" ? "svg" : "canvas",
			locale: echartsTheme.localeFor(i18n.language())
		});
		this._oChart.on("click", this._onChartClick.bind(this));
		this._applyOption();
		this._sResizeId = ResizeHandler.register(this, this._onResize.bind(this));
	};

	EChart.prototype.setOption = function (oOption) {
		this.setProperty("option", oOption, true);
		this._applyOption();
		return this;
	};

	EChart.prototype._applyOption = function () {
		if (!this._oChart) {
			return;
		}
		var oOption = Object.assign({}, this.getOption() || {});
		oOption.aria = Object.assign({ enabled: true, decal: { show: true } }, oOption.aria);
		this._oChart.setOption(oOption, true);
	};

	EChart.prototype._onChartClick = function (oParams) {
		this.fireChartClick({ name: oParams.name, value: oParams.value, data: oParams.data });
	};

	EChart.prototype._onResize = function () {
		if (this._oChart) {
			this._oChart.resize();
		}
	};

	/**
	 * Grafiği PNG olarak dışa aktarır.
	 * @returns {string} data URL; grafik çizilmemişse boş metin
	 * @public
	 */
	EChart.prototype.exportPng = function () {
		return this._oChart ? this._oChart.getDataURL({ type: "png", pixelRatio: 2, backgroundColor: "#FFFFFF" }) : "";
	};

	/**
	 * Alttaki ECharts örneği (uygulama ve test kancası).
	 * @returns {object|null} ECharts örneği
	 * @public
	 */
	EChart.prototype.getChartInstance = function () {
		return this._oChart || null;
	};

	EChart.prototype._dispose = function () {
		if (this._sResizeId) {
			ResizeHandler.deregister(this._sResizeId);
			this._sResizeId = null;
		}
		if (this._oChart) {
			this._oChart.dispose();
			this._oChart = null;
		}
	};

	EChart.prototype.exit = function () {
		this._dispose();
	};

	return EChart;
});
