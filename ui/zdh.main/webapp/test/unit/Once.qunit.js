/* global QUnit */
sap.ui.define(["zdh/main/model/Once"], function (Once) {
	"use strict";

	QUnit.module("Once");

	QUnit.test("süren işlem bitene kadar ikinci çağrı çalıştırılmaz", function (assert) {
		var oOwner = {}, iCalls = 0, fnDone;
		var fn = function () {
			iCalls++;
			return new Promise(function (resolve) { fnDone = resolve; });
		};
		var bSecond = false;
		var p1 = Once.run(oOwner, "remind", fn);
		Once.run(oOwner, "remind", fn).then(function () { bSecond = true; }, function () { bSecond = true; });
		assert.equal(iCalls, 1, "çift tıklama tek istek");
		fnDone("ok");
		return p1.then(function (s) {
			assert.equal(s, "ok");
			return new Promise(function (resolve) { setTimeout(resolve, 0); });
		}).then(function () {
			assert.strictEqual(bSecond, false, "yok sayılan çağrının devamı çalışmaz (ne başarı ne hata)");
			Once.run(oOwner, "remind", function () { iCalls++; return Promise.resolve(); });
			assert.equal(iCalls, 2, "bittikten sonra yeniden çalışır");
		});
	});

	QUnit.test("hata da kilidi açar; farklı anahtarlar birbirini engellemez", function (assert) {
		var oOwner = {}, iCalls = 0;
		var pFail = Once.run(oOwner, "a", function () { iCalls++; return Promise.reject(new Error("x")); });
		Once.run(oOwner, "b", function () { iCalls++; return Promise.resolve(); });
		assert.equal(iCalls, 2);
		return pFail.then(function () {
			assert.ok(false, "hata iletilmeli");
		}, function (oError) {
			assert.equal(oError.message, "x");
			Once.run(oOwner, "a", function () { iCalls++; return Promise.resolve(); });
			assert.equal(iCalls, 3);
		});
	});

	QUnit.test("eşzamanlı hata fırlatan işlev kilidi bırakır", function (assert) {
		var oOwner = {};
		return Once.run(oOwner, "a", function () { throw new Error("y"); }).then(null, function (oError) {
			assert.equal(oError.message, "y");
			return Once.run(oOwner, "a", function () { return "again"; });
		}).then(function (s) {
			assert.equal(s, "again");
		});
	});
});
