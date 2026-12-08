sap.ui.define([], function () {
	"use strict";

	// Renkler tasarım prototipinin (index.html :root) MAKİ paletinden.
	var colors = {
		accent: "#0064D9",
		good: "#256F3A",
		warn: "#A93E00",
		bad: "#AA0808",
		violet: "#5D36FF",
		ink: "#1D2D3E",
		muted: "#556B82"
	};
	var palette = [colors.accent, colors.good, colors.warn, colors.violet, colors.bad, colors.muted];

	function build(bDark) {
		var sText = bDark ? "#EAECEE" : colors.ink;
		var sSub = bDark ? "#A9B4BE" : colors.muted;
		var sLine = bDark ? "#3A4A5C" : "#D9DFE5";
		var oAxis = {
			axisLine: { lineStyle: { color: sLine } },
			axisTick: { lineStyle: { color: sLine } },
			axisLabel: { color: sSub },
			splitLine: { lineStyle: { color: [sLine] } },
			nameTextStyle: { color: sSub }
		};
		return {
			color: palette,
			backgroundColor: "transparent",
			textStyle: { color: sText, fontFamily: "'72', '72full', Arial, Helvetica, sans-serif" },
			title: { textStyle: { color: sText }, subtextStyle: { color: sSub } },
			legend: { textStyle: { color: sText } },
			tooltip: { backgroundColor: bDark ? "#1D232A" : "#FFFFFF", borderColor: sLine, textStyle: { color: sText } },
			categoryAxis: oAxis,
			valueAxis: oAxis,
			logAxis: oAxis,
			timeAxis: oAxis
		};
	}

	/**
	 * ECharts "zdh-maki" teması ve yerel ayar eşlemesi.
	 * @namespace zdh.lib.echartsTheme
	 * @public
	 */
	return {
		colors: colors,
		light: build(false),
		dark: build(true),

		/**
		 * Temaları ve yerel ayarları ECharts'a bir kez kaydeder.
		 * @param {object} echarts ECharts ad alanı
		 * @param {object} mLocales { TR: {...}, RU: {...} }
		 */
		register: function (echarts, mLocales) {
			if (this._registered) {
				return;
			}
			echarts.registerTheme("zdh-maki", this.light);
			echarts.registerTheme("zdh-maki-dark", this.dark);
			Object.keys(mLocales || {}).forEach(function (sKey) {
				echarts.registerLocale(sKey, mLocales[sKey]);
			});
			this._registered = true;
		},

		/**
		 * UI5 temasına göre ECharts tema adı.
		 * @param {string} sUi5Theme ör. sap_horizon_dark
		 * @returns {string} zdh-maki | zdh-maki-dark
		 */
		themeFor: function (sUi5Theme) {
			return /dark|hcb/i.test(sUi5Theme || "") ? "zdh-maki-dark" : "zdh-maki";
		},

		/**
		 * UI5 diline göre ECharts yerel ayarı; uz ve bilinmeyenler EN.
		 * @param {string} sLang dil etiketi
		 * @returns {string} EN | TR | RU
		 */
		localeFor: function (sLang) {
			var s = (sLang || "").toLowerCase().slice(0, 2);
			return s === "tr" ? "TR" : s === "ru" ? "RU" : "EN";
		}
	};
});
