/* global QUnit */
sap.ui.define([
	"zdh/lib/EChart",
	"zdh/lib/echartsTheme",
	"zdh/lib/thirdparty/echarts/echarts.min"
], function (EChart, echartsTheme, echarts) {
	"use strict";

	function barOption(aData) {
		return {
			xAxis: { type: "category", data: ["A", "B", "C"] },
			yAxis: { type: "value" },
			series: [{ type: "bar", data: aData }]
		};
	}

	function render(oControl, assert) {
		var done = assert.async();
		oControl.placeAt("qunit-fixture");
		oControl.addEventDelegate({
			onAfterRendering: function () {
				setTimeout(done, 0);
			}
		});
	}

	QUnit.module("EChart", {
		afterEach: function () {
			if (this.oChart) {
				this.oChart.destroy();
			}
		}
	});

	QUnit.test("zdh-maki teması uygulanır", function (assert) {
		this.oChart = new EChart({ option: barOption([1, 2, 3]), height: "200px" });
		render(this.oChart, assert);
		var that = this;
		assert.ok(echartsTheme.colors.accent === "#0064D9", "tema rengi prototipten");
		return new Promise(function (resolve) { setTimeout(resolve, 50); }).then(function () {
			var oInst = that.oChart.getChartInstance();
			assert.ok(oInst, "ECharts örneği oluştu");
			var oOpt = oInst.getOption();
			assert.strictEqual(oOpt.color[0].toUpperCase(), "#0064D9", "ilk seri rengi --accent");
			var oAria = Array.isArray(oOpt.aria) ? oOpt.aria[0] : oOpt.aria;
			assert.strictEqual(oAria.enabled, true, "aria açık");
			assert.strictEqual(oAria.decal.show, true, "desen (decal) açık");
			assert.strictEqual(that.oChart.getDomRef().style.height, "200px");
		});
	});

	QUnit.test("setOption yeniden çizer", function (assert) {
		this.oChart = new EChart({ option: barOption([1, 2, 3]) });
		render(this.oChart, assert);
		var that = this;
		return new Promise(function (resolve) { setTimeout(resolve, 50); }).then(function () {
			var oInst = that.oChart.getChartInstance();
			that.oChart.setOption(barOption([7, 8, 9]));
			assert.strictEqual(that.oChart.getChartInstance(), oInst, "örnek korunur (DOM yeniden kurulmaz)");
			assert.deepEqual(oInst.getOption().series[0].data, [7, 8, 9], "yeni veri çizildi");
		});
	});

	QUnit.test("chartClick veriyle tetiklenir", function (assert) {
		this.oChart = new EChart({ option: barOption([1, 2, 3]) });
		render(this.oChart, assert);
		var that = this;
		var oFired = null;
		this.oChart.attachChartClick(function (oEvent) {
			oFired = oEvent.getParameters();
		});
		return new Promise(function (resolve) { setTimeout(resolve, 50); }).then(function () {
			that.oChart.getChartInstance().trigger("click", { name: "B", value: 2, data: { id: "x" } });
			assert.ok(oFired, "olay tetiklendi");
			assert.strictEqual(oFired.name, "B");
			assert.strictEqual(oFired.value, 2);
			assert.deepEqual(oFired.data, { id: "x" });
		});
	});

	QUnit.test("exportPng dataURL döner", function (assert) {
		this.oChart = new EChart({ option: barOption([1, 2, 3]) });
		assert.strictEqual(this.oChart.exportPng(), "", "çizilmeden önce boş");
		render(this.oChart, assert);
		var that = this;
		return new Promise(function (resolve) { setTimeout(resolve, 50); }).then(function () {
			assert.ok(that.oChart.exportPng().indexOf("data:image/png") === 0);
		});
	});

	QUnit.test("ECharts yerel ayarı UI5 diline göre", function (assert) {
		assert.strictEqual(echartsTheme.localeFor("tr"), "TR");
		assert.strictEqual(echartsTheme.localeFor("ru-RU"), "RU");
		assert.strictEqual(echartsTheme.localeFor("en"), "EN");
		assert.strictEqual(echartsTheme.localeFor("uz"), "EN", "uz → EN biçimleri");
		assert.ok(echarts.version.indexOf("6.") === 0, "ECharts 6");
	});

	QUnit.test("koyu temada koyu tema adı", function (assert) {
		assert.strictEqual(echartsTheme.themeFor("sap_horizon"), "zdh-maki");
		assert.strictEqual(echartsTheme.themeFor("sap_horizon_dark"), "zdh-maki-dark");
		assert.strictEqual(echartsTheme.themeFor("sap_horizon_hcb"), "zdh-maki-dark");
	});
});
