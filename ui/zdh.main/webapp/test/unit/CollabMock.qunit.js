/* global QUnit */
sap.ui.define(["sap/ui/model/odata/v4/ODataModel"], function (ODataModel) {
	"use strict";
	var COLLAB = "/sap/opu/odata4/sap/zui_dh_collab_o4/srvd/sap/zui_dh_collab/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_collab.v0001.";
	var DOC = "00000000-0000-0000-0000-0000000000d1", SECRET = "00000000-0000-0000-0000-0000000000d3";

	// Ayrı sahte kiracı: eylemler ekran testlerinin verisini değiştirmesin.
	function model() {
		// ui5lint-disable-next-line no-deprecated-api
		return new ODataModel({ serviceUrl: COLLAB + "?sap-client=902", synchronizationMode: "None", operationMode: "Server", groupId: "$direct" });
	}
	function run(oBinding) {
		// ui5lint-disable-next-line no-deprecated-api
		return oBinding.execute();
	}
	function iso(nDays) {
		return new Date(Date.now() + nDays * 86400000).toISOString();
	}
	function create(oModel, mParams) {
		var oAction = oModel.bindContext("/Share/" + NS + "createShare(...)");
		Object.keys(mParams).forEach(function (k) { oAction.setParameter(k, mParams[k]); });
		return run(oAction).then(function () {
			return oAction.getBoundContext().getObject().value;
		});
	}
	function expectMsg(assert, oPromise, sMsgno) {
		return oPromise.then(function () {
			assert.ok(false, sMsgno + " bekleniyordu");
		}, function (oError) {
			assert.equal(oError.error && oError.error.code, "ZDH_MSG/" + sMsgno, oError.message);
		});
	}
	var LINK = { DocId: DOC, Kind: "L", Recipients: "", Perm: "V", ExpiresAt: iso(7), Password: "Parola-1", MaxViews: 10,
		Watermark: true, OtpReq: false, NotifyRead: true, Subject: "", Message: "" };
	function req(mOver) {
		return Object.assign({}, LINK, mOver);
	}

	QUnit.module("İşbirliği servisi");

	QUnit.test("manifest collab modelini collabService'e bağlar", function (assert) {
		return fetch(sap.ui.require.toUrl("zdh/main/manifest.json")).then(function (r) { return r.json(); }).then(function (m) {
			assert.equal(m["sap.app"].dataSources.collabService.uri, COLLAB);
			assert.equal(m["sap.ui5"].models.collab.dataSource, "collabService");
		});
	});

	QUnit.test("prototip verisi: yorumlar, paylaşımlar, KPI, 14 gün, kurallar, bildirimler", function (assert) {
		var oModel = model();
		return Promise.all([
			oModel.bindList("/Comment", null, null, null, { $filter: "DocId eq " + DOC }).requestContexts(0, 50),
			oModel.bindList("/Share").requestContexts(0, 50),
			oModel.bindList("/ShareKpi").requestContexts(),
			oModel.bindList("/ShareOpenDaily").requestContexts(0, 50),
			oModel.bindList("/ShareRules").requestContexts(),
			oModel.bindList("/Notification").requestContexts(0, 50),
			oModel.bindList("/NotifCount").requestContexts(),
			oModel.bindList("/Tag", null, null, null, { $filter: "DocId eq " + DOC }).requestContexts(0, 50),
			oModel.bindList("/DocRelated", null, null, null, { $filter: "DocId eq " + DOC }).requestContexts(0, 50),
			oModel.bindList("/DocAccess", null, null, null, { $filter: "DocId eq " + DOC }).requestContexts(0, 50),
			oModel.bindList("/DocAccessLog", null, null, null, { $filter: "DocId eq " + DOC }).requestContexts(0, 50),
			oModel.bindList("/DocTrack", null, null, null, { $filter: "DocId eq " + DOC }).requestContexts(0, 50),
			oModel.bindList("/DocTrackSummary").requestContexts()
		]).then(function (r) {
			assert.deepEqual(r[0].map(function (c) { return c.getProperty("UserName"); }),
				["Aziza Rakhimova", "Murat Aydın", "Sergey Ivanov"]);
			assert.equal(r[1].length, 6, "paylaşım");
			assert.deepEqual(r[1].map(function (c) { return c.getProperty("EffStatus"); }), ["A", "A", "A", "A", "E", "X"]);
			var k = r[2][0].getObject();
			assert.deepEqual([k.Active, k.ExternalCount, k.Expiring, k.OpensWeek, k.RecipientsWeek, k.BlockedWeek], [37, 21, 4, 268, 44, 3]);
			assert.equal(r[3].length, 14);
			assert.deepEqual([r[3][0].getProperty("Internal"), r[3][0].getProperty("ExternalCount")], [12, 4]);
			assert.deepEqual([r[3][1].getProperty("Internal"), r[3][1].getProperty("ExternalCount")], [19, 9]);
			var rules = r[4][0].getObject();
			assert.deepEqual([rules.MaxDays, rules.Domains, rules.ExtMaxConf, rules.NoPwMaxConf, rules.ApproveConf],
				[30, "*.uz,*.gov.uz", 1, 0, 1]);
			assert.equal(r[5].length, 3);
			assert.equal(r[6][0].getProperty("Unread"), 2);
			assert.deepEqual(r[7].map(function (c) { return c.getProperty("Tag"); }), ["2026-Q4", "bakım"]);
			assert.deepEqual(r[8].map(function (c) { return c.getProperty("Source"); }).sort(), ["C", "M", "S"]);
			assert.equal(r[9].length, 5, "erişim");
			assert.equal(r[10].length, 7, "erişim günlüğü");
			assert.ok(r[11].length >= 8, "takip olayları " + r[11].length);
			assert.equal(r[12][0].getProperty("HolderName"), "Sergey Ivanov");
		});
	});

	QUnit.test("createShare kuralları arka uçla aynı iletiler: 102, 103, 104, 105", function (assert) {
		var oModel = model();
		return Promise.all([
			expectMsg(assert, create(oModel, req({ DocId: SECRET, Kind: "E", Recipients: "legal@navoimetall.uz" })), "102"),
			expectMsg(assert, create(oModel, req({ Kind: "E", Recipients: "x@gmail.com" })), "103"),
			expectMsg(assert, create(oModel, req({ ExpiresAt: iso(45) })), "104"),
			expectMsg(assert, create(oModel, req({ Password: "" })), "105")
		]);
	});

	QUnit.test("createShare bağlantı adresini bir kez döner; revoke durumu X yapar", function (assert) {
		var oModel = model();
		return create(oModel, req({})).then(function (a) {
			assert.equal(a.length, 1);
			assert.equal(a[0].Url, "https://dochub.example/s/7KQ2-M9XA");
			return oModel.bindList("/Share", null, null, null, { $filter: "ShareId eq " + a[0].ShareId }).requestContexts();
		}).then(function (aCtx) {
			assert.equal(aCtx[0].getProperty("Status"), "A");
			assert.notOk("Url" in aCtx[0].getObject(), "adres listede yok");
			return run(oModel.bindContext(NS + "revoke(...)", aCtx[0])).then(function () {
				return aCtx[0].requestProperty("Status");
			});
		}).then(function () {
			return oModel.bindList("/Share", null, null, null, { $filter: "Status eq 'X'" }).requestContexts(0, 50);
		}).then(function (a) {
			assert.equal(a.length, 2, "prototipteki iptal + yeni iptal");
		});
	});

	QUnit.test("markRead okunmamışı azaltır", function (assert) {
		var oModel = model();
		return oModel.bindList("/Notification", null, null, null, { $filter: "IsRead eq false" }).requestContexts(0, 50).then(function (a) {
			assert.equal(a.length, 2);
			return run(oModel.bindContext(NS + "markRead(...)", a[0]));
		}).then(function () {
			return oModel.bindList("/Notification", null, null, null, { $filter: "IsRead eq false" }).requestContexts(0, 50);
		}).then(function (a) {
			assert.equal(a.length, 1);
		});
	});

	QUnit.test("DocText arka uç gibi tek sürüm döndürür: süzgeçsiz geçerli sürüm, VerNo eq ile istenen sürüm", function (assert) {
		var oModel = model(), D5 = "00000000-0000-0000-0000-0000000000d5";
		function vers(sFilter) {
			return oModel.bindList("/DocText", null, null, null, { $filter: sFilter }).requestContexts(0, 500).then(function (a) {
				return a.map(function (c) { return c.getProperty("VerNo"); }).filter(function (v, i, all) { return all.indexOf(v) === i; });
			});
		}
		return vers("DocId eq " + D5).then(function (a) {
			assert.deepEqual(a, [4], "süzgeçsiz: yalnız geçerli sürüm (v4)");
			return vers("DocId eq " + D5 + " and VerNo eq 3");
		}).then(function (a) {
			assert.deepEqual(a, [3], "VerNo eq 3: o sürüm");
		});
	});
});
