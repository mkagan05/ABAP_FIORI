/* global QUnit */
sap.ui.define(["zdh/main/model/DraftCreate", "sap/ui/model/odata/v4/ODataModel", "zdh/lib/ODataHttp"
], function (DraftCreate, ODataModel, ODataHttp) {
	"use strict";
	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";

	/** Çağrıları kaydeden sahte ODataHttp; mFail: "post:<yol>" ya da "activate" → hata. */
	function fakeHttp(mFail) {
		var aCalls = [];
		function step(sKind, sPath, vResult, oBody) {
			aCalls.push(oBody === undefined ? [sKind, sPath] : [sKind, sPath, oBody]);
			var oError = (mFail || {})[sKind + ":" + sPath] || (mFail || {})[sKind];
			return oError ? Promise.reject(oError) : Promise.resolve(vResult);
		}
		return {
			calls: aCalls,
			post: function (sPath, oBody) {
				return step("post", sPath, sPath === "Role" ? { RoleId: "11111111-2222-3333-4444-555555555555", Code: oBody.Code } : {}, oBody);
			},
			draftActivate: function (sPath) { return step("activate", sPath, { RoleId: "11111111-2222-3333-4444-555555555555" }); },
			draftDiscard: function (sPath) { return step("discard", sPath, null); }
		};
	}
	var DRAFT = "Role(RoleId=11111111-2222-3333-4444-555555555555,IsActiveEntity=false)";
	function roleKey(o) { return { RoleId: o.RoleId }; }

	QUnit.module("Taslaklı kayıt oluşturma (derin oluşturma yok)");

	QUnit.test("üst kayıt, alt satırlar ve etkinleştirme ayrı isteklerdir; üst gövdede alt satır yoktur", function (assert) {
		var oHttp = fakeHttp();
		return DraftCreate.create(oHttp, "Role", { Code: "R99" }, roleKey,
			{ _RoleTx: [{ Lang: "TR", Text: "Deneme" }, { Lang: "EN", Text: "Trial" }] }).then(function (oActive) {
			assert.deepEqual(oHttp.calls, [
				["post", "Role", { Code: "R99" }],
				["post", DRAFT + "/_RoleTx", { Lang: "TR", Text: "Deneme" }],
				["post", DRAFT + "/_RoleTx", { Lang: "EN", Text: "Trial" }],
				["activate", DRAFT]
			]);
			assert.strictEqual(oActive.RoleId, "11111111-2222-3333-4444-555555555555", "etkin kayıt döner");
		});
	});

	QUnit.test("alt satır yazılamazsa taslak atılır, etkinleştirilmez, ilk hata döner", function (assert) {
		var oError = new Error("metin reddedildi");
		var mFail = {};
		mFail["post:" + DRAFT + "/_RoleTx"] = oError;
		var oHttp = fakeHttp(mFail);
		return DraftCreate.create(oHttp, "Role", { Code: "R99" }, roleKey, { _RoleTx: [{ Lang: "TR", Text: "Deneme" }] })
			.then(function () { assert.ok(false, "hata bekleniyordu"); }, function (e) {
				assert.strictEqual(e, oError);
				assert.deepEqual(oHttp.calls.map(function (c) { return c[0]; }), ["post", "post", "discard"]);
				assert.strictEqual(oHttp.calls[2][1], DRAFT);
			});
	});

	QUnit.test("etkinleştirme reddedilirse taslak atılır, hata döner", function (assert) {
		var oError = new Error("kod kullanımda");
		var oHttp = fakeHttp({ activate: oError });
		return DraftCreate.create(oHttp, "Role", { Code: "R99" }, roleKey, { _RoleTx: [{ Lang: "TR", Text: "Deneme" }] })
			.then(function () { assert.ok(false, "hata bekleniyordu"); }, function (e) {
				assert.strictEqual(e, oError);
				assert.deepEqual(oHttp.calls.map(function (c) { return c[0]; }), ["post", "post", "activate", "discard"]);
			});
	});

	QUnit.test("üst kayıt oluşmazsa başka istek gitmez", function (assert) {
		var oError = new Error("yetki yok");
		var oHttp = fakeHttp({ "post:Role": oError });
		return DraftCreate.create(oHttp, "Role", { Code: "R99" }, roleKey, { _RoleTx: [{ Lang: "TR", Text: "Deneme" }] })
			.then(function () { assert.ok(false, "hata bekleniyordu"); }, function (e) {
				assert.strictEqual(e, oError);
				assert.strictEqual(oHttp.calls.length, 1);
			});
	});

	QUnit.test("sahte servis: yeni birim adıyla birlikte etkin kayıt olur", function (assert) {
		var sClient = "931";
		var oHttp = new ODataHttp(MAIN, function (sUrl, oInit) {
			return window.fetch(sUrl + (sUrl.indexOf("?") < 0 ? "?" : "&") + "sap-client=" + sClient, oInit);
		});
		// ui5lint-disable-next-line no-deprecated-api
		var oModel = new ODataModel({ serviceUrl: MAIN + "?sap-client=" + sClient, synchronizationMode: "None",
			operationMode: "Server", groupId: "$direct" });
		return DraftCreate.create(oHttp, "Org", { Code: "ZTEST", Kind: "S", ParentId: null, CompCode: "1000", CostCenter: "", Manager: "" },
			function (o) { return { OrgId: o.OrgId }; }, { _OrgTx: [{ Lang: "TR", Text: "Deneme birimi" }] }).then(function (oActive) {
			assert.ok(oActive.OrgId, "etkin kaydın anahtarı döner");
			return oModel.bindList("/Org", null, null, null, { $filter: "Code eq 'ZTEST' and IsActiveEntity eq true", $expand: "_OrgTx" })
				.requestContexts(0, 10);
		}).then(function (a) {
			assert.strictEqual(a.length, 1);
			var aTx = a[0].getObject()._OrgTx || [];
			assert.deepEqual(aTx.map(function (t) { return t.Lang + ":" + t.Text; }), ["TR:Deneme birimi"]);
		});
	});
});
