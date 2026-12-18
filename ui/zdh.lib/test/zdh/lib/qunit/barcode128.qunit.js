/* global QUnit */
sap.ui.define(["zdh/lib/barcode128"], function (barcode128) {
	"use strict";

	QUnit.module("barcode128");

	QUnit.test("encode: başlangıç B, veri değerleri, mod-103 sağlama, bitiş", function (assert) {
		var sText = "GLN-2026-004531";
		var aCodes = barcode128.encode(sText);
		assert.strictEqual(aCodes.length, sText.length + 3, "başlangıç + veri + sağlama + bitiş");
		assert.strictEqual(aCodes[0], 104, "başlangıç B");
		assert.strictEqual(aCodes[aCodes.length - 1], 106, "bitiş");
		var iSum = 104;
		for (var i = 0; i < sText.length; i++) {
			assert.strictEqual(aCodes[i + 1], sText.charCodeAt(i) - 32, "veri " + sText[i]);
			iSum += (sText.charCodeAt(i) - 32) * (i + 1);
		}
		assert.strictEqual(aCodes[aCodes.length - 2], iSum % 103, "sağlama");
	});

	QUnit.test("svg: her sembolde 3, bitişte 4 koyu çubuk", function (assert) {
		var sText = "GDN-2026-000001";
		var sSvg = barcode128.svg(sText, { height: 40, moduleWidth: 2 });
		var iRects = (sSvg.match(/<rect/g) || []).length;
		assert.strictEqual(iRects, 3 * (sText.length + 2) + 4);
		assert.ok(sSvg.indexOf("<svg") === 0, "SVG kökü");
		assert.ok(/height="40"/.test(sSvg), "yükseklik");
		// 11 modül × (başlangıç + veri + sağlama) + 13 bitiş + 2×10 sessiz bölge
		assert.ok(new RegExp('width="' + (11 * (sText.length + 2) + 13 + 20) * 2 + '"').test(sSvg), "genişlik");
	});

	QUnit.test("ASCII 32–126 dışı karakter hata verir", function (assert) {
		assert.throws(function () { barcode128.encode("şirket"); }, /Code 128/);
		assert.throws(function () { barcode128.svg("a\tb"); }, /Code 128/);
	});
});
