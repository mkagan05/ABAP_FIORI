sap.ui.define([
	"sap/ui/core/Control",
	"./EChart",
	"./chartOptions"
], function (Control, EChart, chartOptions) {
	"use strict";

	var TONE_CLASS = { Good: "zdhKpiGood", Warning: "zdhKpiWarn", Error: "zdhKpiBad" };

	/**
	 * KPI kutucuğu (prototip DH.kpi): etiket, büyük değer, not, ton rengi, isteğe bağlı kıvılcım grafik.
	 * @class
	 * @extends sap.ui.core.Control
	 * @alias zdh.lib.KpiTile
	 * @public
	 */
	var KpiTile = Control.extend("zdh.lib.KpiTile", {
		metadata: {
			library: "zdh.lib",
			properties: {
				label: { type: "string", defaultValue: "" },
				value: { type: "string", defaultValue: "" },
				note: { type: "string", defaultValue: "" },
				/** None | Good | Warning | Error */
				tone: { type: "string", defaultValue: "None" },
				/** Sayı dizisi; boşsa kıvılcım çizilmez */
				spark: { type: "object" },
				sparkColor: { type: "string", defaultValue: "" }
			},
			aggregations: {
				_spark: { type: "zdh.lib.EChart", multiple: false, visibility: "hidden" }
			},
			events: { press: {} }
		},

		renderer: {
			apiVersion: 2,
			render: function (oRm, oTile) {
				var bPress = oTile.hasListeners("press");
				var sValue = oTile.getValue();
				oRm.openStart("div", oTile);
				oRm.class("zdhKpi");
				if (bPress) {
					oRm.class("zdhKpiPress");
					oRm.attr("role", "button");
					oRm.attr("tabindex", "0");
				}
				oRm.openEnd();
				oRm.openStart("div").class("zdhKpiLabel").openEnd().text(oTile.getLabel()).close("div");
				oRm.openStart("div").class("zdhKpiValue");
				if (TONE_CLASS[oTile.getTone()]) {
					oRm.class(TONE_CLASS[oTile.getTone()]);
				}
				oRm.openEnd().text(sValue || "—").close("div");
				oRm.openStart("div").class("zdhKpiNote").openEnd().text(oTile.getNote()).close("div");
				var oSpark = oTile._sparkChart();
				if (oSpark) {
					oRm.openStart("div").class("zdhKpiSpark").openEnd();
					oRm.renderControl(oSpark);
					oRm.close("div");
				}
				oRm.close("div");
			}
		}
	});

	KpiTile.prototype._sparkChart = function () {
		var aData = this.getSpark();
		if (!this.getValue() || !Array.isArray(aData) || aData.length < 2) {
			return null;
		}
		var oChart = this.getAggregation("_spark");
		if (!oChart) {
			oChart = new EChart({ height: "36px", renderer: "svg" });
			this.setAggregation("_spark", oChart, true);
		}
		oChart.setProperty("option", chartOptions.spark(aData, this.getSparkColor() || undefined), true);
		return oChart;
	};

	KpiTile.prototype.onclick = function () {
		this.firePress();
	};

	KpiTile.prototype.onsapenter = function (oEvent) {
		oEvent.preventDefault();
		this.firePress();
	};

	KpiTile.prototype.onsapspace = KpiTile.prototype.onsapenter;

	return KpiTile;
});
