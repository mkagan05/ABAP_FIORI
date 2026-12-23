/* global QUnit */
sap.ui.define(["zdh/main/model/LanguagePref"], function (LanguagePref) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";

	/** mGet: yol → yanıt (yoksa 404); mFail: "POST <yol>" → hata. */
	function fakeHttp(mGet, mFail) {
		function done(sCall) {
			var oError = (mFail || {})[sCall.split(" {")[0]];
			return oError ? Promise.reject(oError) : Promise.resolve({});
		}
		var o = {
			calls: [],
			get: function (sPath) {
				o.calls.push("GET " + sPath);
				var v = sPath in mGet ? mGet[sPath] : notFound();
				return v instanceof Error ? Promise.reject(v) : Promise.resolve(v);
			},
			post: function (sPath, oBody) {
				o.calls.push("POST " + sPath + " " + JSON.stringify(oBody));
				return done("POST " + sPath);
			},
			patch: function (sPath, oBody) {
				o.calls.push("PATCH " + sPath + " " + JSON.stringify(oBody));
				return done("PATCH " + sPath);
			},
			del: function (sPath) {
				o.calls.push("DELETE " + sPath);
				return done("DELETE " + sPath);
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
				"GET UserPref(Uname='KAGAN',IsActiveEntity=false)",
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
				"GET UserPref(Uname='KAGAN',IsActiveEntity=false)",
				"GET UserPref(Uname='KAGAN',IsActiveEntity=true)",
				"POST UserPref {\"Uname\":\"KAGAN\",\"Lang\":\"en\"}",
				"POST UserPref(Uname='KAGAN',IsActiveEntity=false)/" + NS + "Activate {}"
			]);
		});
	});

	QUnit.test("kullanıcı adı URL için kodlanır, tırnak ikilenir", function (assert) {
		var oHttp = fakeHttp({ "UserPref(Uname='O''NEIL',IsActiveEntity=true)": notFound() });
		return LanguagePref.save(oHttp, "O'NEIL", "en").then(function () {
			assert.strictEqual(oHttp.calls[0], "GET UserPref(Uname='O''NEIL',IsActiveEntity=false)");
			assert.strictEqual(oHttp.calls[1], "GET UserPref(Uname='O''NEIL',IsActiveEntity=true)");
		});
	});

	QUnit.test("kendi taslağı varsa: Edit çağrılmaz, dil taslağa yazılır ve etkinleştirilir", function (assert) {
		var oHttp = fakeHttp({ "UserPref(Uname='KAGAN',IsActiveEntity=false)": { Uname: "KAGAN", Lang: "tr" },
			"UserPref(Uname='KAGAN',IsActiveEntity=true)": { Uname: "KAGAN", Lang: "tr" } });
		return LanguagePref.save(oHttp, "KAGAN", "ru").then(function () {
			assert.deepEqual(oHttp.calls, [
				"GET UserPref(Uname='KAGAN',IsActiveEntity=false)",
				"PATCH UserPref(Uname='KAGAN',IsActiveEntity=false) {\"Lang\":\"ru\"}",
				"POST UserPref(Uname='KAGAN',IsActiveEntity=false)/" + NS + "Activate {}"
			]);
		});
	});

	QUnit.test("etkinleştirme reddedilirse taslak atılır, hata döner (sonraki deneme temiz başlar)", function (assert) {
		var oError = new Error("reddedildi");
		var mFail = {};
		mFail["POST UserPref(Uname='KAGAN',IsActiveEntity=false)/" + NS + "Activate"] = oError;
		var oHttp = fakeHttp({ "UserPref(Uname='KAGAN',IsActiveEntity=true)": { Uname: "KAGAN", Lang: "tr" } }, mFail);
		return LanguagePref.save(oHttp, "KAGAN", "ru").then(function () { assert.ok(false, "hata bekleniyordu"); }, function (e) {
			assert.strictEqual(e, oError);
			assert.strictEqual(oHttp.calls[oHttp.calls.length - 1], "DELETE UserPref(Uname='KAGAN',IsActiveEntity=false)");
		});
	});

	QUnit.test("taslak açılamazsa silinecek taslak yoktur: silme isteği gitmez", function (assert) {
		var oError = new Error("kilitli");
		var mFail = {};
		mFail["POST UserPref(Uname='KAGAN',IsActiveEntity=true)/" + NS + "Edit"] = oError;
		var oHttp = fakeHttp({ "UserPref(Uname='KAGAN',IsActiveEntity=true)": { Uname: "KAGAN", Lang: "tr" } }, mFail);
		return LanguagePref.save(oHttp, "KAGAN", "ru").then(function () { assert.ok(false, "hata bekleniyordu"); }, function (e) {
			assert.strictEqual(e, oError);
			assert.notOk(oHttp.calls.some(function (c) { return c.indexOf("DELETE") === 0; }));
		});
	});

	QUnit.test("kullanıcı bilinmiyorsa istek gitmez, reddedilir", function (assert) {
		var oHttp = fakeHttp({});
		return LanguagePref.save(oHttp, "", "ru").then(function () { assert.ok(false, "hata bekleniyordu"); }, function (e) {
			assert.ok(e instanceof Error);
			assert.strictEqual(e.code, "NO_USER");
			assert.strictEqual(oHttp.calls.length, 0);
		});
	});

	QUnit.test("yalnız desteklenen diller", function (assert) {
		assert.deepEqual(LanguagePref.LANGS, ["tr", "en", "ru", "uz"]);
		assert.strictEqual(LanguagePref.normalize("ru-RU"), "ru");
		assert.strictEqual(LanguagePref.normalize("de"), "en");
	});
});
