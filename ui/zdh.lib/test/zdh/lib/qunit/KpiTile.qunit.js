/* global QUnit */
sap.ui.define([
	"zdh/lib/KpiTile",
	"sap/ui/core/Core"
], function (KpiTile, Core) {
	"use strict";

	function place(oTile) {
		oTile.placeAt("qunit-fixture");
		// UI5 1.108'de nextUIUpdate yok; eşzamanlı çizim için tek yol.
		// ui5lint-disable-next-line no-deprecated-api
		Core.applyChanges();
		return oTile.getDomRef();
	}

	QUnit.module("KpiTile", {
		afterEach: function () { if (this.oTile) { this.oTile.destroy(); } }
	});

	QUnit.test("etiket, değer ve not görünür", function (assert) {
		this.oTile = new KpiTile({ label: "Toplam belge", value: "1.284.530", note: "+38.920 bu ay" });
		var oDom = place(this.oTile);
		assert.ok(oDom.textContent.indexOf("Toplam belge") >= 0);
		assert.strictEqual(oDom.querySelector(".zdhKpiValue").textContent, "1.284.530");
		assert.strictEqual(oDom.querySelector(".zdhKpiNote").textContent, "+38.920 bu ay");
	});

	QUnit.test("ton sınıfı eklenir", function (assert) {
		this.oTile = new KpiTile({ label: "SLA", value: "%92,4", tone: "Warning" });
		assert.ok(place(this.oTile).querySelector(".zdhKpiValue").classList.contains("zdhKpiWarn"));
	});

	QUnit.test("boş değer tire gösterir, kıvılcım çizilmez", function (assert) {
		this.oTile = new KpiTile({ label: "Depolama", spark: [1, 2, 3] });
		var oDom = place(this.oTile);
		assert.strictEqual(oDom.querySelector(".zdhKpiValue").textContent, "—");
		assert.notOk(oDom.querySelector(".zdhEChart"));
	});

	QUnit.test("kıvılcım verisi EChart'a gider", function (assert) {
		this.oTile = new KpiTile({ label: "Toplam", value: "5", spark: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12] });
		var oDom = place(this.oTile);
		assert.ok(oDom.querySelector(".zdhEChart"));
		assert.strictEqual(this.oTile.getAggregation("_spark").getOption().series[0].data.length, 12);
	});

	QUnit.test("press tıklama ve Enter ile tetiklenir, rol düğme", function (assert) {
		var iCount = 0;
		this.oTile = new KpiTile({ label: "Toplam", value: "5", press: function () { iCount++; } });
		var oDom = place(this.oTile);
		assert.strictEqual(oDom.getAttribute("role"), "button");
		oDom.click();
		this.oTile.onsapenter({ preventDefault: function () {} });
		assert.strictEqual(iCount, 2);
	});

	QUnit.test("press dinleyicisi yoksa düğme değil", function (assert) {
		this.oTile = new KpiTile({ label: "Toplam", value: "5" });
		assert.notStrictEqual(place(this.oTile).getAttribute("role"), "button");
	});
});
