/* global QUnit */
sap.ui.define(["sap/ui/model/odata/v4/ODataModel", "zdh/lib/ODataHttp"], function (ODataModel, ODataHttp) {
	"use strict";
	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";

	// Ayrı sahte kiracı: taslak kaydı OPA yolculuğunun verisini değiştirmesin.
	function model(sClient) {
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: MAIN + "?sap-client=" + sClient, synchronizationMode: "None",
			operationMode: "Server", groupId: "$direct" });
	}
	function rows(oModel, sPath, sFilter) {
		return oModel.bindList(sPath, null, null, null, sFilter ? { $filter: sFilter } : undefined).requestContexts(0, 500)
			.then(function (a) {
				return a.map(function (c) { return c.getObject(); });
			});
	}
	// sap-client her isteğe eklenir (ODataHttp yolları hizmet köküne göredir).
	function tenantFetch(sClient) {
		return function (sUrl, oInit) {
			return window.fetch(sUrl + (sUrl.indexOf("?") < 0 ? "?" : "&") + "sap-client=" + sClient, oInit);
		};
	}

	QUnit.module("Yetki sahte servisi");

	QUnit.test("12 kişi, 9 rol, SALIYEV kilitli", function (assert) {
		var oModel = model("911");
		return Promise.all([rows(oModel, "/User", "IsActiveEntity eq true"), rows(oModel, "/Role", "IsActiveEntity eq true"),
			rows(oModel, "/UserLock", "IsActiveEntity eq true")]).then(function (a) {
			assert.equal(a[0].length, 12);
			assert.equal(a[1].length, 9);
			assert.deepEqual(a[2].map(function (r) { return r.Uname; }), ["SALIYEV"]);
			assert.ok(a[0].filter(function (u) { return u.Uname === "SALIYEV"; })[0].Locked);
		});
	});

	QUnit.test("EffAuth ARAKHIMOVA ZFI_INV RD izinli, 2 kaynak (R04 O + R05 S)", function (assert) {
		return rows(model("911"), "/EffAuth", "Uname eq 'ARAKHIMOVA'").then(function (a) {
			var o = a.filter(function (r) { return r.Doctype === "ZFI_INV" && r.Action === "RD"; })[0];
			assert.equal(a.length % 9, 0, "tür başına 9 eylem");
			assert.ok(o.Allowed);
			assert.equal(o.Sources.split(";").length, 2);
			assert.ok(/:O:/.test(o.Sources) && /:S:/.test(o.Sources));
			assert.notOk(a.filter(function (r) { return r.Doctype === "ZFI_INV" && r.Action === "DL"; })[0].Allowed);
		});
	});

	QUnit.test("AuthStep SALIYEV 1. adım F, karar F", function (assert) {
		return rows(model("911"), "/AuthStep", "Uname eq 'SALIYEV' and Doctype eq 'ZFI_INV' and Action eq 'RD'")
			.then(function (a) {
				assert.equal(a.length, 7);
				assert.equal(a[0].Outcome, "F");
				assert.equal(a[0].Detail, "LOCKED");
				assert.equal(a[0].Verdict, "F");
			});
	});

	QUnit.test("AuthStep belge kapsam dışı → 4. adım F; bilinmeyen belge → 0 satır", function (assert) {
		var oModel = model("911");
		// EPETROVA: EN-SA, R04 kendi birimi; belge EN-MH'de (INVOICE, sahte serviste ZFI_INV'in karşılığı).
		var sBase = "Uname eq 'EPETROVA' and Doctype eq 'INVOICE' and Action eq 'RD'";
		return rows(oModel, "/AuthStep", sBase + " and DocNo eq 'fatura 2026-001'").then(function (a) {
			assert.equal(a.length, 7);
			assert.equal(a[3].Outcome, "F");
			assert.equal(a[3].Detail, "SCOPE");
			return rows(oModel, "/AuthStep", sBase + " and DocNo eq 'YOK-1'");
		}).then(function (a) {
			assert.equal(a.length, 0);
		});
	});

	QUnit.test("taslakla rol izni eklenir", function (assert) {
		var oHttp = new ODataHttp(MAIN, tenantFetch("912"));
		var oModel = model("912");
		var sRole, nBefore;
		return rows(oModel, "/Role", "Code eq 'R06' and IsActiveEntity eq true").then(function (a) {
			sRole = "Role(RoleId=" + a[0].RoleId + ",IsActiveEntity=true)";
			return rows(oModel, "/RolePerm", "RoleId eq " + a[0].RoleId + " and IsActiveEntity eq true");
		}).then(function (a) {
			nBefore = a.length;
			return oHttp.draftSave(sRole, function (sDraft) {
				return oHttp.post(sDraft + "/_RolePerm", { Doctype: "ZFI_PAY", Action: "RD" });
			});
		}).then(function () {
			return rows(oModel, "/RolePerm", "RoleId eq " + sRole.slice(12, 48) + " and IsActiveEntity eq true");
		}).then(function (a) {
			assert.equal(a.length, nBefore + 1);
		});
	});
});
