/* global QUnit */
sap.ui.define(["sap/ui/model/odata/v4/ODataModel"], function (ODataModel) {
	"use strict";
	var QM = "/sap/opu/odata4/sap/zui_dh_qm_o4/srvd/sap/zui_dh_qm/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_qm.v0001.";

	// Ayrı sahte kiracı (sap-client): eylemler OPA yolculuğunun verisini değiştirmesin.
	function model(sClient) {
		// UI5 1.108'de synchronizationMode "None" zorunlu (sonraki sürümlerde kaldırıldı).
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: QM + "?sap-client=" + (sClient || "902"), synchronizationMode: "None",
			operationMode: "Server", groupId: "$direct" });
	}
	// UI5 1.108'de invoke( ) yok (1.123'te geldi); execute( ) tek yol.
	function run(oBinding) {
		// ui5lint-disable-next-line no-deprecated-api
		return oBinding.execute();
	}
	function byCode(oModel, sCode) {
		return oModel.bindList("/QDoc", null, null, null, { $filter: "Code eq '" + sCode + "'" }).requestContexts(0, 1)
			.then(function (a) { return a[0]; });
	}

	QUnit.module("Kalite servisi");

	QUnit.test("manifest qm modelini qmService'e bağlar", function (assert) {
		return fetch(sap.ui.require.toUrl("zdh/main/manifest.json")).then(function (r) { return r.json(); }).then(function (m) {
			assert.equal(m["sap.app"].dataSources.qmService.uri, QM);
			assert.equal(m["sap.ui5"].models.qm.dataSource, "qmService");
		});
	});

	QUnit.test("envanter verisi: 8 doküman, 5 talep, 10 onay", function (assert) {
		var oModel = model("903");
		return Promise.all(["QDoc", "QCr", "QAck"].map(function (s) {
			return oModel.bindList("/" + s).requestContexts(0, 100);
		})).then(function (a) {
			assert.equal(a[0].length, 8);
			assert.equal(a[1].length, 5);
			assert.equal(a[2].length, 10);
			return byCode(oModel, "PR-KYS-001");
		}).then(function (oCtx) {
			assert.equal(oCtx.getProperty("AckDone"), 118);
			assert.equal(oCtx.getProperty("AckTotal"), 124);
			return Promise.all([
				oModel.bindList("/QRev", null, null, null, { $filter: "QdocId eq " + oCtx.getProperty("QdocId") }).requestContexts(0, 10),
				oModel.bindList("/QDoc(" + oCtx.getProperty("QdocId") + ")/_Dist").requestContexts(0, 10)
			]);
		}).then(function (a) {
			assert.equal(a[0].length, 4, "4 revizyon");
			assert.equal(a[1].length, 4, "4 dağıtım satırı");
			assert.ok(a[1][0].getProperty("WhoText"));
		});
	});

	QUnit.test("yürürlüğe alma: revizyon +1, 36 kişi, talep tamamlanır", function (assert) {
		var oModel = model();
		var oDoc;
		return byCode(oModel, "TL-URT-014").then(function (oCtx) {
			oDoc = oCtx;
			var oAction = oModel.bindContext(NS + "release(...)", oCtx);
			oAction.setParameter("EffDate", "2026-12-05").setParameter("Summary", "Kalıp temizliği adımı eklendi");
			return run(oAction).then(function () { return oAction.getBoundContext().requestObject(); });
		}).then(function (oResult) {
			assert.equal(oResult.ItemCount, 36);
			return byCode(model(), "TL-URT-014");
		}).then(function (oFresh) {
			oDoc = oFresh;
			assert.equal(oDoc.getProperty("Rev"), 3);
			assert.equal(oDoc.getProperty("Status"), "E");
			assert.equal(oDoc.getProperty("NextReview"), "2027-12-05");
			return oModel.bindList("/QCr", null, null, null, { $filter: "CrNo eq 'DDT-2026-0007'" }).requestContexts(0, 1);
		}).then(function (a) {
			assert.equal(a[0].getProperty("Status"), "C");
		});
	});

	QUnit.test("yeni talep DDT-2026-0010 numarasını alır", function (assert) {
		var oModel = model("904");
		return byCode(oModel, "FR-KAL-021").then(function (oCtx) {
			var oList = oModel.bindList("/QCr");
			var oNew = oList.create({ QdocId: oCtx.getProperty("QdocId"), Reason: "I", Prio: "N", Text: "Alan eklensin" });
			return oNew.created().then(function () { return oNew; });
		}).then(function (oNew) {
			assert.equal(oNew.getProperty("CrNo"), "DDT-2026-0010");
			assert.equal(oNew.getProperty("Status"), "N");
		});
	});

	QUnit.test("ret açıklamasız 147; kendi onayım kaydedilir", function (assert) {
		var oModel = model("905");
		return oModel.bindList("/QCr", null, null, null, { $filter: "CrNo eq 'DDT-2026-0008'" }).requestContexts(0, 1)
			.then(function (a) {
				var oAction = oModel.bindContext(NS + "reject(...)", a[0]);
				oAction.setParameter("Note", "");
				return run(oAction).then(function () { assert.ok(false, "hata bekleniyordu"); }, function (oError) {
					assert.ok(/147/.test(oError.error.code), oError.error.code);
				});
			}).then(function () {
				return oModel.bindList("/QAck", null, null, null, { $filter: "IsMine eq true and Status eq 'P'" }).requestContexts(0, 10);
			}).then(function (a) {
				assert.equal(a.length, 1);
				return run(oModel.bindContext(NS + "acknowledge(...)", a[0])).then(function () {
					return oModel.bindList("/QAck", null, null, null, { $filter: "IsMine eq true and Status eq 'P'" }).requestContexts(0, 10);
				});
			}).then(function (a) {
				assert.equal(a.length, 0);
			});
	});
	QUnit.test("özetsiz yürürlüğe alma 147 (son inceleme 3)", function (assert) {
		var oModel = model("906");
		return byCode(oModel, "TL-URT-014").then(function (oCtx) {
			var oAction = oModel.bindContext(NS + "release(...)", oCtx);
			oAction.setParameter("EffDate", "2026-12-05").setParameter("Summary", " ");
			return run(oAction).then(function () { assert.ok(false, "hata bekleniyordu"); }, function (oError) {
				assert.ok(/147/.test(oError.error.code), oError.error.code);
			});
		});
	});

	QUnit.test("geri çekme bekleyen onayları düşürür, açık talebi reddeder (son inceleme 1–2)", function (assert) {
		var oModel = model("907");
		return byCode(oModel, "PR-SAT-003").then(function (oCtx) {
			var oAction = oModel.bindContext(NS + "withdraw(...)", oCtx);
			oAction.setParameter("Note", "Yerine PR-SAT-004");
			return run(oAction);
		}).then(function () {
			return oModel.bindList("/QAck", null, null, null, { $filter: "QdocCode eq 'PR-SAT-003' and Status eq 'P'" })
				.requestContexts(0, 10);
		}).then(function (a) {
			assert.equal(a.length, 0);
			return oModel.bindList("/QCr", null, null, null, { $filter: "CrNo eq 'DDT-2026-0009'" }).requestContexts(0, 1);
		}).then(function (a) {
			assert.equal(a[0].getProperty("Status"), "R");
			assert.equal(a[0].getProperty("DecNote"), "Yerine PR-SAT-004");
		});
	});
});
