/* global QUnit */
sap.ui.define(["zdh/lib/textDiff"], function (textDiff) {
	"use strict";

	QUnit.module("textDiff");

	QUnit.test("words: değişen sözcükler silinen + eklenen, ortak kısım eşit", function (assert) {
		assert.deepEqual(textDiff.words("30 (otuz) gün", "45 (kırk beş) gün"), [
			{ t: "-", s: "30 (otuz)" }, { t: "+", s: "45 (kırk beş)" }, { t: "=", s: "gün" }
		]);
		assert.deepEqual(textDiff.words("Ödeme 30 gün içinde yapılır.", "Ödeme 30 gün içinde yapılır."), [
			{ t: "=", s: "Ödeme 30 gün içinde yapılır." }
		]);
		assert.deepEqual(textDiff.words("a b c", "a x c"), [
			{ t: "=", s: "a" }, { t: "-", s: "b" }, { t: "+", s: "x" }, { t: "=", s: "c" }
		]);
	});

	QUnit.test("words: boş girdiler", function (assert) {
		assert.deepEqual(textDiff.words("", ""), []);
		assert.deepEqual(textDiff.words(null, "yeni metin"), [{ t: "+", s: "yeni metin" }]);
		assert.deepEqual(textDiff.words("eski  metin ", undefined), [{ t: "-", s: "eski metin" }]);
	});

	QUnit.test("paragraphs: eşleşen, değişen, eklenen ve silinen paragraflar", function (assert) {
		var aOut = textDiff.paragraphs(
			["Başlık", "Süre 30 gün.", "Silinecek madde."],
			["Başlık", "Süre 45 gün.", "Yeni madde."]);
		assert.deepEqual(aOut, [
			{ para: 1, parts: [{ t: "=", s: "Başlık" }] },
			{ para: 2, parts: [{ t: "=", s: "Süre" }, { t: "-", s: "30" }, { t: "+", s: "45" }, { t: "=", s: "gün." }] },
			{ para: 3, parts: [{ t: "-", s: "Silinecek" }, { t: "+", s: "Yeni" }, { t: "=", s: "madde." }] }
		]);
		assert.deepEqual(textDiff.paragraphs(["A"], ["A", "B"]), [
			{ para: 1, parts: [{ t: "=", s: "A" }] },
			{ para: 2, parts: [{ t: "+", s: "B" }] }
		]);
		assert.deepEqual(textDiff.paragraphs(["A", "B"], ["B"]), [
			{ para: 1, parts: [{ t: "-", s: "A" }] },
			{ para: 2, parts: [{ t: "=", s: "B" }] }
		]);
		assert.deepEqual(textDiff.paragraphs([], []), []);
	});

	QUnit.test("words: çok uzun girdide tüm metin değişti sayılır (sınır)", function (assert) {
		var sA = new Array(3001).join("a "), sB = new Array(3001).join("b ");
		var aOut = textDiff.words(sA, sB);
		assert.strictEqual(aOut.length, 2);
		assert.strictEqual(aOut[0].t, "-");
		assert.strictEqual(aOut[1].t, "+");
	});
});
