/* global QUnit */
sap.ui.define([
	"sap/base/i18n/ResourceBundle",
	"zdh/main/screens/designer/Designer.controller"
], function (ResourceBundle, Designer) {
	"use strict";

	function bundle(sLocale) {
		return ResourceBundle.create({ url: sap.ui.require.toUrl("zdh/main/i18n/i18n.properties"), locale: sLocale, async: true });
	}

	QUnit.module("Çeviri metinleri: yer tutucu biçimleme");

	// getText(key, args) metni MessageFormat kurallarıyla biçimler: tek kesme işareti alıntı başlatır ve {0} dolmaz.
	QUnit.test("Özbekçe: kesme işaretli metinde yer tutucu dolar ve kesme işareti kalır", function (assert) {
		return bundle("uz").then(function (oBundle) {
			assert.strictEqual(oBundle.getText("rvPending", [3]), "Kutilayotgan o'zgarishlar: 3");
			assert.strictEqual(oBundle.getText("dashNoteUplm", ["12"]), "O'tgan oy: 12");
			assert.strictEqual(oBundle.getText("rgSavedRouted", ["GLN-1", "Hukuk"]),
				"GLN-1 ro'yxatga olindi va Hukuk bo'limiga yo'naltirildi");
		});
	});

	QUnit.test("Türkçe ve İngilizce: kesme işaretli metinde ikinci yer tutucu da dolar", function (assert) {
		return Promise.all([bundle("tr"), bundle("en")]).then(function (a) {
			var sTr = a[0].getText("rpCertInfo", ["A", "B"]);
			assert.ok(sTr.indexOf("{") < 0, "doldurulmamış yer tutucu yok: " + sTr);
			assert.ok(sTr.indexOf("'") >= 0, "kesme işareti duruyor: " + sTr);
			var sEn = a[1].getText("shApproveFrom", ["X"]);
			assert.ok(sEn.indexOf("{") < 0, sEn);
		});
	});

	// İfade hatası argümansız (ör. 181 "Nolga bo'lish"): boş argüman dizisi verilirse getText biçimler ve kesme işaretini yutar.
	QUnit.test("tasarımcı ifade hatası: argümansız iletide kesme işareti kalır, argümanlıda yer tutucu dolar", function (assert) {
		return bundle("uz").then(function (oBundle) {
			var oCtl = { _text: oBundle.getText.bind(oBundle) };
			assert.strictEqual(Designer.prototype._exprMsg.call(oCtl, { msgno: "181", args: [] }), "Nolga bo'lish");
			assert.strictEqual(Designer.prototype._exprMsg.call(oCtl, { msgno: "181" }), "Nolga bo'lish");
			assert.strictEqual(Designer.prototype._exprMsg.call(oCtl, { msgno: "180", args: ["x"] }), "Noto'g'ri o'zgaruvchi nomi: x");
		});
	});
});
