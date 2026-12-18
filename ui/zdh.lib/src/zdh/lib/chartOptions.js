sap.ui.define(["./echartsTheme"], function (echartsTheme) {
	"use strict";

	var C = echartsTheme.colors;

	function bar(oSeries) {
		return { name: oSeries.name, type: "bar", stack: "a", data: oSeries.data, barMaxWidth: 28,
			itemStyle: oSeries.color ? { color: oSeries.color } : undefined };
	}

	/**
	 * ECharts seçenek üreticileri (saf fonksiyonlar). Renkler zdh-maki temasından gelir.
	 * @namespace zdh.lib.chartOptions
	 * @public
	 */
	return {
		/** Kıvılcım: eksensiz alanlı çizgi, son nokta işaretli. */
		spark: function (aValues, sColor) {
			var sCol = sColor || C.accent;
			var iLast = aValues.length - 1;
			return {
				grid: { left: 2, right: 6, top: 6, bottom: 2 },
				xAxis: { type: "category", show: false, boundaryGap: false, data: aValues.map(function (v, i) { return i; }) },
				yAxis: { type: "value", show: false, scale: true },
				tooltip: { show: false },
				series: [{
					type: "line", data: aValues, symbol: "none", smooth: true,
					lineStyle: { color: sCol, width: 1.5 }, areaStyle: { color: sCol, opacity: 0.12 },
					markPoint: { symbol: "circle", symbolSize: 6, itemStyle: { color: sCol }, label: { show: false },
						data: [{ coord: [iLast, aValues[iLast]] }] }
				}]
			};
		},

		/** Yığılmış çubuk; horizontal: true ile yatay. */
		stackedBar: function (aCategories, aSeries, oOpts) {
			var o = oOpts || {};
			var oCat = { type: "category", data: aCategories };
			var oVal = { type: "value", name: o.unit };
			return {
				tooltip: { trigger: "axis", axisPointer: { type: "shadow" } },
				legend: { top: 0, type: "scroll" },
				grid: { left: 8, right: 16, top: 36, bottom: 8, containLabel: true },
				xAxis: o.horizontal ? oVal : oCat,
				yAxis: o.horizontal ? oCat : oVal,
				series: aSeries.map(bar)
			};
		},

		/** Halka grafik; öğede color verilirse dilim o renkte. */
		donut: function (aItems, oOpts) {
			var sUnit = (oOpts && oOpts.unit) ? " " + oOpts.unit : "";
			return {
				tooltip: { trigger: "item", formatter: "{b} {c}" + sUnit + " · %{d}" },
				series: [{
					type: "pie", radius: ["48%", "72%"], avoidLabelOverlap: true,
					// Dar kartta yalnız kod (" · " öncesi) etikette; tam ad ipucunda.
					label: { formatter: function (p) { return String(p.name).split(" · ")[0] + "\n" + p.value + sUnit; } },
					data: aItems.map(function (x) { return { name: x.name, value: x.value, itemStyle: x.color ? { color: x.color } : undefined }; })
				}]
			};
		},

		/** Çizgi; seri başına dashed, area, color. */
		line: function (aCategories, aSeries, oOpts) {
			var o = oOpts || {};
			return {
				tooltip: { trigger: "axis" },
				legend: { top: 0, type: "scroll" },
				grid: { left: 8, right: 16, top: 36, bottom: 8, containLabel: true },
				xAxis: { type: "category", boundaryGap: false, data: aCategories },
				yAxis: { type: "value", name: o.unit, min: o.min },
				series: aSeries.map(function (s) {
					return {
						name: s.name, type: "line", data: s.data, smooth: s.smooth !== false, symbol: "none",
						connectNulls: false,
						lineStyle: { type: s.dashed ? "dashed" : (s.dotted ? "dotted" : "solid"), color: s.color },
						itemStyle: s.color ? { color: s.color } : undefined,
						areaStyle: s.area ? { opacity: 0.12 } : undefined
					};
				})
			};
		},

		/** Ağaç haritası: [{name, value, children}]. */
		treemap: function (aNodes) {
			return {
				tooltip: { formatter: "{b}: {c}" },
				series: [{ type: "treemap", roam: false, nodeClick: false, breadcrumb: { show: false },
					leafDepth: 2, data: aNodes, levels: [{ itemStyle: { gapWidth: 3 } }, { itemStyle: { gapWidth: 1 } }] }]
			};
		},

		/** Isı haritası: aTriples [[x, y, değer]]. */
		heatmap: function (aX, aY, aTriples, nMax) {
			return {
				tooltip: { position: "top" },
				grid: { left: 8, right: 16, top: 8, bottom: 48, containLabel: true },
				xAxis: { type: "category", data: aX, splitArea: { show: true } },
				yAxis: { type: "category", data: aY, splitArea: { show: true } },
				visualMap: { min: 0, max: nMax, calculable: true, orient: "horizontal", left: "center", bottom: 0,
					inRange: { color: ["#EBF5FE", C.accent] } },
				series: [{ type: "heatmap", data: aTriples }]
			};
		},

		/** Çubuk + basamaklı eşik çizgisi (ör. ortalama süre ve SLA); highlight indeksleri kırmızı. */
		barWithStepLine: function (aCategories, oBar, oLine, oOpts) {
			var aHi = oBar.highlight || [];
			return {
				tooltip: { trigger: "axis" },
				legend: { top: 0 },
				grid: { left: 8, right: 16, top: 36, bottom: 8, containLabel: true },
				xAxis: { type: "category", data: aCategories, axisLabel: { interval: 0 } },
				yAxis: { type: "value", name: oOpts && oOpts.unit },
				series: [
					{ name: oBar.name, type: "bar", barMaxWidth: 36, data: oBar.data.map(function (v, i) {
						return aHi.indexOf(i) >= 0 ? { value: v, itemStyle: { color: C.bad } } : { value: v };
					}) },
					{ name: oLine.name, type: "line", step: "middle", data: oLine.data, symbol: "none",
						lineStyle: { type: "dashed", color: C.warn }, itemStyle: { color: C.warn } }
				]
			};
		}
	};
});
