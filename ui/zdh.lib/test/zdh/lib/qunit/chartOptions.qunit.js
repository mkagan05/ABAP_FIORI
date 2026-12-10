/* global QUnit */
sap.ui.define(["zdh/lib/chartOptions"], function (chartOptions) {
	"use strict";

	QUnit.module("chartOptions");

	QUnit.test("spark 12 noktayı tutar ve sonuncuyu işaretler", function (assert) {
		var o = chartOptions.spark([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], "#5D36FF");
		assert.deepEqual(o.series[0].data, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]);
		assert.strictEqual(o.series[0].markPoint.data[0].coord[0], 11);
		assert.strictEqual(o.series[0].markPoint.data[0].coord[1], 12);
		assert.notOk(o.xAxis.show);
	});

	QUnit.test("stackedBar her seriyi yığar", function (assert) {
		var o = chartOptions.stackedBar(["Ara", "Oca"], [{ name: "Z1", data: [1, 2] }, { name: "Z2", data: [3, 4] }]);
		assert.ok(o.series.every(function (s) { return s.stack === "a" && s.type === "bar"; }));
		assert.deepEqual(o.xAxis.data, ["Ara", "Oca"]);
		assert.strictEqual(o.yAxis.type, "value");
	});

	QUnit.test("stackedBar yatayda eksenleri değiştirir", function (assert) {
		var o = chartOptions.stackedBar(["Merkez"], [{ name: "Fatura", data: [30] }], { horizontal: true });
		assert.strictEqual(o.yAxis.type, "category");
		assert.deepEqual(o.yAxis.data, ["Merkez"]);
		assert.strictEqual(o.xAxis.type, "value");
	});

	QUnit.test("donut etiketi ' · ' öncesini (kodu) gösterir, ipucu tam adı", function (assert) {
		var o = chartOptions.donut([{ name: "Z1 · Finans belgeleri", value: 812 }], { unit: "GB" });
		assert.equal(o.series[0].label.formatter({ name: "Z1 · Finans belgeleri", value: 812 }), "Z1\n812 GB");
		assert.equal(o.tooltip.formatter, "{b} {c} GB · %{d}");
	});

	QUnit.test("donut toplam sıfırken de çizilir", function (assert) {
		var o = chartOptions.donut([{ name: "Z1", value: 0 }], { unit: "GB" });
		assert.deepEqual(o.series[0].radius, ["48%", "72%"]);
		assert.strictEqual(o.series[0].data[0].value, 0);
		assert.strictEqual(o.series[0].label.formatter({ name: "Z1", value: 0 }), "Z1\n0 GB");
	});

	QUnit.test("donut dilim rengi verilirse itemStyle olur", function (assert) {
		var o = chartOptions.donut([{ name: "Onaylandı", value: 5, color: "#256F3A" }, { name: "Bekliyor", value: 3 }]);
		assert.deepEqual(o.series[0].data[0].itemStyle, { color: "#256F3A" });
		assert.strictEqual(o.series[0].data[1].itemStyle, undefined);
	});

	QUnit.test("line kesikli ve alanlı seri", function (assert) {
		var o = chartOptions.line(["a", "b"], [{ name: "T", data: [null, 2], dashed: true }, { name: "G", data: [1, 2], area: true }], { min: 1800 });
		assert.strictEqual(o.series[0].lineStyle.type, "dashed");
		assert.ok(o.series[1].areaStyle);
		assert.strictEqual(o.yAxis.min, 1800);
	});

	QUnit.test("treemap düğümleri aktarır", function (assert) {
		var o = chartOptions.treemap([{ name: "Enerji", value: 3, children: [{ name: "Muhasebe", value: 3 }] }]);
		assert.strictEqual(o.series[0].type, "treemap");
		assert.strictEqual(o.series[0].data[0].children[0].name, "Muhasebe");
	});

	QUnit.test("heatmap visualMap üst sınırı", function (assert) {
		var o = chartOptions.heatmap(["0"], ["Pzt"], [[0, 0, 5]], 420);
		assert.strictEqual(o.visualMap.max, 420);
		assert.strictEqual(o.series[0].type, "heatmap");
	});

	QUnit.test("barWithStepLine SLA'yı aşan çubuğu vurgular", function (assert) {
		var o = chartOptions.barWithStepLine(["x", "y"], { name: "Ort", data: [3, 30], highlight: [1] }, { name: "SLA", data: [8, 24] });
		assert.ok(o.series[0].data[1].itemStyle.color);
		assert.notOk(o.series[0].data[0].itemStyle);
		assert.strictEqual(o.series[1].step, "middle");
	});
});
