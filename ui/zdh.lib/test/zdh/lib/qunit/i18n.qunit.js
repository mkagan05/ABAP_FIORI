/* global QUnit */
sap.ui.define(["sap/base/util/Properties"], function (Properties) {
	"use strict";

	var aFiles = ["i18n", "i18n_en", "i18n_tr", "i18n_ru", "i18n_uz"];
	var aPrefixes = ["common.", "doc.", "cab.", "upload.", "admin.", "msg."];

	function load(sName) {
		return Properties.create({
			url: sap.ui.require.toUrl("zdh/lib/i18n/" + sName + ".properties"),
			async: true,
			returnNullIfMissing: true
		});
	}

	QUnit.module("i18n");

	QUnit.test("en/tr/ru/uz dosyalarında aynı anahtar kümesi, boş değer yok", function (assert) {
		return Promise.all(aFiles.map(load)).then(function (aProps) {
			aProps.forEach(function (oProps, i) {
				assert.ok(oProps, aFiles[i] + " yüklendi");
			});
			var aBase = aProps[0].getKeys().sort();
			assert.ok(aBase.length > 50, "yeterli anahtar var: " + aBase.length);
			aProps.forEach(function (oProps, i) {
				assert.deepEqual(oProps.getKeys().sort(), aBase, aFiles[i] + " anahtarları aynı");
				var aEmpty = oProps.getKeys().filter(function (k) {
					return !String(oProps.getProperty(k)).trim();
				});
				assert.deepEqual(aEmpty, [], aFiles[i] + " boş değer yok");
			});
			var aBadPrefix = aBase.filter(function (k) {
				return !aPrefixes.some(function (p) { return k.indexOf(p) === 0; });
			});
			assert.deepEqual(aBadPrefix, [], "tüm anahtarlar izinli öneklerle başlar");
		});
	});

	QUnit.test("Türkçe ve Kiril karakterler doğru çözülür", function (assert) {
		return Promise.all([load("i18n_tr"), load("i18n_ru"), load("i18n")]).then(function (a) {
			assert.strictEqual(a[0].getProperty("common.navTrash"), "Çöp kutusu");
			assert.strictEqual(a[1].getProperty("common.save"), "Сохранить");
			assert.strictEqual(a[2].getProperty("common.save"), "Save", "varsayılan dosya İngilizce");
		});
	});
});
