/* global QUnit */
sap.ui.define(["zdh/lib/ODataHttp"], function (ODataHttp) {
	"use strict";
	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var ACTIVE = "$filter=" + encodeURIComponent("IsActiveEntity eq true");

	function http(sClient) {
		return new ODataHttp(MAIN, function (sUrl, oInit) {
			return window.fetch(sUrl + (sUrl.indexOf("?") < 0 ? "?" : "&") + "sap-client=" + sClient, oInit);
		});
	}
	function tpl(oHttp) {
		return oHttp.get("CabinetTpl?" + ACTIVE + "&$expand=_CabinetLevel,_CabinetTplTx").then(function (o) { return o.value; });
	}
	function byCode(a, s) {
		return a.filter(function (t) { return t.Code === s; })[0];
	}

	QUnit.module("Belge türü ve şablon sahte servisi");

	QUnit.test("9 tür (ZEV_IN dahil), ZFI_INV 9 alan, 4 şablon ve K1 1284 klasör", function (assert) {
		var oHttp = http("931");
		return Promise.all([oHttp.get("DocType?" + ACTIVE + "&$expand=_DocTypeField"), tpl(oHttp)]).then(function (a) {
			var aTypes = a[0].value.filter(function (t) { return /^Z/.test(t.Doctype); });
			assert.equal(aTypes.length, 9);
			var oInv = aTypes.filter(function (t) { return t.Doctype === "ZFI_INV"; })[0];
			assert.equal(oInv._DocTypeField.length, 9);
			assert.equal(oInv.SapObj, "BKPF");
			assert.equal(a[1].length, 4);
			assert.equal(byCode(a[1], "K1").FolderCount, 1284);
			assert.equal(byCode(a[1], "K1")._CabinetLevel.length, 3);
		});
	});

	QUnit.test("publish K1: PublishedAt dolar; copy: K1_K yeni şablon", function (assert) {
		var oHttp = http("932");
		return tpl(oHttp).then(function (a) {
			var oK1 = byCode(a, "K1");
			var sPath = "CabinetTpl(TplId=" + oK1.TplId + ",IsActiveEntity=true)";
			return oHttp.post(sPath + "/" + NS + "publish", {}).then(function (oRes) {
				assert.ok(oRes.PublishedAt, "yayın zamanı");
				// Taslaklı BO'da factory action sonucu, ResultIsActiveEntity verilmezse taslaktır (RAP %param-%is_draft).
				return oHttp.post(sPath + "/" + NS + "copy", {});
			}).then(function (oDraft) {
				assert.strictEqual(oDraft.IsActiveEntity, false, "parametresiz kopya taslak");
				return tpl(oHttp);
			}).then(function (aNow) {
				assert.equal(aNow.length, 4, "taslak kopya etkin listede yok");
				return oHttp.post(sPath + "/" + NS + "copy", { ResultIsActiveEntity: true });
			}).then(function (oCopy) {
				assert.strictEqual(oCopy.IsActiveEntity, true, "ekranın gönderdiği biçim: etkin kopya");
				return tpl(oHttp);
			});
		}).then(function (a) {
			assert.equal(a.length, 5);
			var oCopy = byCode(a, "K1_K");
			assert.ok(oCopy, "kopya");
			assert.equal(oCopy._CabinetLevel.length, 3);
			assert.notOk(oCopy.PublishedAt, "kopya yayımlanmamış");
		});
	});

	QUnit.test("validate: bilinmeyen yer tutucu sorun döner; publish reddedilir", function (assert) {
		var oHttp = http("933");
		return tpl(oHttp).then(function (a) {
			var oK4 = byCode(a, "K4");
			var oLvl = oK4._CabinetLevel.filter(function (l) { return l.Seq === 1; })[0];
			var sLvl = "CabinetLevel(TplId=" + oK4.TplId + ",Seq=1,IsActiveEntity=true)";
			var sPath = "CabinetTpl(TplId=" + oK4.TplId + ",IsActiveEntity=true)";
			assert.ok(oLvl);
			return oHttp.patch(sLvl, { NamePattern: "{Yok}" }).then(function () {
				return oHttp.post(sPath + "/" + NS + "validate", {});
			}).then(function (o) {
				assert.equal(o.value.length, 1);
				assert.equal(o.value[0].IssueLevel, 1);
				return oHttp.post(sPath + "/" + NS + "publish", {}).then(function () {
					assert.ok(false, "hata bekleniyordu");
				}, function (oError) {
					assert.ok(/Yok/.test(oError.message), oError.message);
				});
			});
		});
	});

	QUnit.test("suggestFields BKPF: tanımlı olmayan 3 alan", function (assert) {
		var oHttp = http("934");
		return oHttp.get("DocType/" + NS + "suggestFields(SapObj='BKPF',Doctype='ZFI_INV')").then(function (o) {
			assert.equal(o.value.length, 3);
			o.value.forEach(function (f) {
				assert.notOk(["BUKRS", "XBLNR", "BLDAT", "WAERS"].indexOf(f.Fieldname) >= 0, f.Fieldname + " zaten tanımlı");
				assert.equal(f.SapSrc, "BKPF-" + f.Fieldname);
			});
		});
	});
});
