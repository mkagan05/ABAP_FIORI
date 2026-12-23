/* global QUnit */
sap.ui.define(["zdh/lib/markupGeom", "sap/base/i18n/ResourceBundle"], function (markupGeom, ResourceBundle) {
	"use strict";

	QUnit.module("markupGeom");

	QUnit.test("toRatio/fromRatio: 1.25 ve 2 yakınlaştırmada aynı oran", function (assert) {
		var oBox1 = { width: 595 * 1.25, height: 842 * 1.25 }, oBox2 = { width: 595 * 2, height: 842 * 2 };
		var oR1 = markupGeom.toRatio({ x: 297.5 * 1.25, y: 210.5 * 1.25 }, oBox1);
		var oR2 = markupGeom.toRatio({ x: 297.5 * 2, y: 210.5 * 2 }, oBox2);
		assert.deepEqual(oR1, { x: 0.5, y: 0.25 });
		assert.deepEqual(oR2, oR1);
		assert.deepEqual(markupGeom.fromRatio(oR1, oBox2), { x: 595, y: 421 });
	});

	QUnit.test("rect: ters sürükleme düzeltilir, 0–1'e kırpılır", function (assert) {
		assert.deepEqual(markupGeom.rect({ x: 0.6, y: 0.5 }, { x: 0.2, y: 0.3 }), { x: 0.2, y: 0.3, w: 0.4, h: 0.2 });
		assert.deepEqual(markupGeom.rect({ x: -0.2, y: 0.9 }, { x: 0.3, y: 1.4 }), { x: 0, y: 0.9, w: 0.3, h: 0.1 });
	});

	QUnit.test("simplify: 1000 nokta en çok 500'e iner, uçlar korunur", function (assert) {
		var aPts = [];
		for (var i = 0; i < 1000; i++) {
			aPts.push([i / 999, 0.5 + 0.3 * Math.sin(i / 20)]);
		}
		var aOut = markupGeom.simplify(aPts, 0.0001);
		assert.ok(aOut.length <= 500 && aOut.length >= 2, aOut.length + " nokta");
		assert.deepEqual(aOut[0], aPts[0]);
		assert.deepEqual(aOut[aOut.length - 1], aPts[999]);
		assert.deepEqual(markupGeom.simplify([[0, 0], [0.5, 0], [1, 0]], 0.01), [[0, 0], [1, 0]], "doğru çizgi iki noktaya iner");
	});

	QUnit.test("stampText dört dilde", function (assert) {
		var mExp = { tr: "ONAYLANDI", en: "APPROVED", ru: "УТВЕРЖДЕНО", uz: "TASDIQLANDI" };
		return Promise.all(Object.keys(mExp).map(function (sLang) {
			return ResourceBundle.create({ url: sap.ui.require.toUrl("zdh/lib/messagebundle.properties"), locale: sLang, async: true })
				.then(function (oBundle) {
					var s = markupGeom.stampText("APPROVED", "09.12.2026", "Zeynep Koç", oBundle.getText.bind(oBundle));
					assert.strictEqual(s, mExp[sLang] + " · 09.12.2026 · Zeynep Koç", sLang);
				});
		}));
	});
});
