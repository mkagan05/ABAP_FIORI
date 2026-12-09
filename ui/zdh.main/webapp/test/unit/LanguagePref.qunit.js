/* global QUnit */
sap.ui.define(["zdh/main/model/LanguagePref"], function (LanguagePref) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";

	function fakeHttp(mGet) {
		var o = {
			calls: [],
			get: function (sPath) {
				o.calls.push("GET " + sPath);
				var v = mGet[sPath];
				return v instanceof Error ? Promise.reject(v) : Promise.resolve(v);
			},
			post: function (sPath, oBody) {
				o.calls.push("POST " + sPath + " " + JSON.stringify(oBody));
				return Promise.resolve({});
			},
			patch: function (sPath, oBody) {
				o.calls.push("PATCH " + sPath + " " + JSON.stringify(oBody));
				return Promise.resolve({});
			}
		};
		return o;
	}

	function notFound() {
		var e = new Error("not found");
		e.status = 404;
		return e;
	}

	QUnit.module("LanguagePref");

	QUnit.test("geçerli dil ve kullanıcı UserLang'den okunur", function (assert) {
		var oHttp = fakeHttp({ "UserLang?$top=1": { value: [{ Uname: "KAGAN", Lang: "ru" }] } });
		return LanguagePref.current(oHttp).then(function (o) {
			assert.deepEqual(o, { uname: "KAGAN", lang: "ru" });
		});
	});

	QUnit.test("UserLang okunamazsa boş döner", function (assert) {
		var oHttp = fakeHttp({ "UserLang?$top=1": notFound() });
		return LanguagePref.current(oHttp).then(function (o) {
			assert.deepEqual(o, { uname: "", lang: "" });
		});
	});

	QUnit.test("tercih varsa: düzenle, dili yaz, etkinleştir", function (assert) {
		var oHttp = fakeHttp({ "UserPref(Uname='KAGAN',IsActiveEntity=true)": { Uname: "KAGAN", Lang: "tr" } });
		return LanguagePref.save(oHttp, "KAGAN", "uz").then(function () {
			assert.deepEqual(oHttp.calls, [
				"GET UserPref(Uname='KAGAN',IsActiveEntity=true)",
				"POST UserPref(Uname='KAGAN',IsActiveEntity=true)/" + NS + "Edit {\"PreserveChanges\":true}",
				"PATCH UserPref(Uname='KAGAN',IsActiveEntity=false) {\"Lang\":\"uz\"}",
				"POST UserPref(Uname='KAGAN',IsActiveEntity=false)/" + NS + "Activate {}"
			]);
		});
	});

	QUnit.test("tercih yoksa: taslak oluştur, etkinleştir", function (assert) {
		var oHttp = fakeHttp({ "UserPref(Uname='KAGAN',IsActiveEntity=true)": notFound() });
		return LanguagePref.save(oHttp, "KAGAN", "en").then(function () {
			assert.deepEqual(oHttp.calls, [
				"GET UserPref(Uname='KAGAN',IsActiveEntity=true)",
				"POST UserPref {\"Uname\":\"KAGAN\",\"Lang\":\"en\"}",
				"POST UserPref(Uname='KAGAN',IsActiveEntity=false)/" + NS + "Activate {}"
			]);
		});
	});

	QUnit.test("kullanıcı adı URL için kodlanır, tırnak ikilenir", function (assert) {
		var oHttp = fakeHttp({ "UserPref(Uname='O''NEIL',IsActiveEntity=true)": notFound() });
		return LanguagePref.save(oHttp, "O'NEIL", "en").then(function () {
			assert.strictEqual(oHttp.calls[0], "GET UserPref(Uname='O''NEIL',IsActiveEntity=true)");
		});
	});

	QUnit.test("yalnız desteklenen diller", function (assert) {
		assert.deepEqual(LanguagePref.LANGS, ["tr", "en", "ru", "uz"]);
		assert.strictEqual(LanguagePref.normalize("ru-RU"), "ru");
		assert.strictEqual(LanguagePref.normalize("de"), "en");
	});
});
