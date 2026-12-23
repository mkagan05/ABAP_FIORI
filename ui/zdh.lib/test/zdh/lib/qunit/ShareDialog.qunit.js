/* global QUnit */
sap.ui.define(["zdh/lib/ShareDialog", "sap/ui/core/Core"], function (ShareDialog, Core) {
	"use strict";
	var NOW = new Date("2026-12-09T10:00:00Z");
	var DOC = "00000000-0000-0000-0000-0000000000d1";
	var RULES = { MaxDays: 30, Domains: "*.uz,*.gov.uz", ExtMaxConf: 1, NoPwMaxConf: 0, ApproveConf: 1, LinksActive: true };

	QUnit.module("ShareDialog yardımcıları");

	QUnit.test("varsayılanlar envanterdeki gibi", function (assert) {
		var m = ShareDialog.defaults("mail", "Fatura 4711", NOW);
		assert.deepEqual([m.to, m.subject, m.how, m.expiry, m.watermark, m.notifyRead], ["", "Fatura 4711", "link", "7d", true, false]);
		assert.ok(m.message.length > 10, "mesaj: " + m.message);
		var l = ShareDialog.defaults("link", "Fatura 4711", NOW);
		assert.deepEqual([l.perm, l.expiry, l.password, l.maxViews, l.watermark, l.otp], ["V", "7d", "", 10, true, true]);
		var i = ShareDialog.defaults("int", "Fatura 4711", NOW);
		assert.deepEqual([i.user, i.perm, i.until], ["", "V", "2026-12-31"]);
	});

	QUnit.test("request mail 7 gün", function (assert) {
		var o = ShareDialog.request("mail", Object.assign(ShareDialog.defaults("mail", "Fatura", NOW),
			{ docId: DOC, to: "legal@navoimetall.uz; audit@kpmg.uz;", notifyRead: true }), NOW);
		assert.deepEqual(o, { DocId: DOC, Kind: "E", Recipients: "legal@navoimetall.uz,audit@kpmg.uz", Perm: "V",
			ExpiresAt: "2026-12-16T10:00:00.000Z", Password: "", MaxViews: 0, Watermark: true, OtpReq: false, NotifyRead: true,
			Subject: "Fatura", Message: ShareDialog.defaults("mail", "Fatura", NOW).message });
	});

	QUnit.test("request link custom date", function (assert) {
		var o = ShareDialog.request("link", Object.assign(ShareDialog.defaults("link", "Fatura", NOW),
			{ docId: DOC, perm: "D", expiry: "custom", customDate: "2026-12-20", password: "Gizli-1", maxViews: "25" }), NOW);
		assert.equal(o.Kind, "L");
		assert.equal(o.Recipients, "");
		assert.equal(o.Perm, "D");
		assert.equal(o.ExpiresAt, "2026-12-20T23:59:59.000Z");
		assert.equal(o.Password, "Gizli-1");
		assert.strictEqual(o.MaxViews, 25);
		assert.strictEqual(o.OtpReq, true);
		var o1 = ShareDialog.request("link", Object.assign(ShareDialog.defaults("link", "Fatura", NOW), { docId: DOC, expiry: "1h" }), NOW);
		assert.equal(o1.ExpiresAt, "2026-12-09T11:00:00.000Z");
	});

	QUnit.test("request int edit", function (assert) {
		var o = ShareDialog.request("int", Object.assign(ShareDialog.defaults("int", "Fatura", NOW),
			{ docId: DOC, user: "SIVANOV", perm: "E" }), NOW);
		assert.deepEqual([o.Kind, o.Recipients, o.Perm, o.ExpiresAt, o.Watermark, o.OtpReq],
			["I", "SIVANOV", "E", "2026-12-31T23:59:59.000Z", false, false]);
	});

	QUnit.test("validate empty recipients", function (assert) {
		var aMail = ShareDialog.validate("mail", Object.assign(ShareDialog.defaults("mail", "F", NOW), { to: " ; ", conf: 0 }), RULES, NOW);
		assert.equal(aMail.length, 1);
		assert.ok(/recipient/i.test(aMail[0]), aMail[0]);
		var aInt = ShareDialog.validate("int", ShareDialog.defaults("int", "F", NOW), RULES, NOW);
		assert.equal(aInt.length, 1);
	});

	QUnit.test("validate domain warning", function (assert) {
		var a = ShareDialog.validate("mail", Object.assign(ShareDialog.defaults("mail", "F", NOW),
			{ to: "legal@navoimetall.uz; x@gmail.com", conf: 1 }), RULES, NOW);
		assert.equal(a.length, 1);
		assert.ok(a[0].indexOf("gmail.com") >= 0, a[0]);
		assert.deepEqual(ShareDialog.validate("mail", Object.assign(ShareDialog.defaults("mail", "F", NOW),
			{ to: "info@tax.gov.uz", conf: 1 }), RULES, NOW), []);
	});

	QUnit.test("validate gizlilik, parola ve süre", function (assert) {
		var l = Object.assign(ShareDialog.defaults("link", "F", NOW), { conf: 2 });
		assert.ok(/externally/i.test(ShareDialog.validate("link", l, RULES, NOW)[0]), "gizli belge dışarı çıkmaz");
		l = Object.assign(ShareDialog.defaults("link", "F", NOW), { conf: 1 });
		assert.ok(/password/i.test(ShareDialog.validate("link", l, RULES, NOW)[0]), "parola zorunlu");
		l = Object.assign(ShareDialog.defaults("link", "F", NOW), { conf: 1, password: "x", expiry: "custom", customDate: "2027-02-01" });
		assert.ok(/30/.test(ShareDialog.validate("link", l, RULES, NOW)[0]), "en çok 30 gün");
	});

	QUnit.module("ShareDialog penceresi", {
		afterEach: function () {
			ShareDialog._close();
		}
	});

	QUnit.test("üç sekme; dosya eki Planlandı ve seçilemez", function (assert) {
		ShareDialog.open({ docId: DOC, title: "Fatura 4711", conf: 0, tab: "link", model: null, rules: RULES, now: NOW });
		// UI5 1.108'de nextUIUpdate yok; eşzamanlı çizim için tek yol.
		// ui5lint-disable-next-line no-deprecated-api
		Core.applyChanges();
		var oDialog = ShareDialog._dialog();
		assert.ok(oDialog && oDialog.isOpen(), "açık");
		var oBar = oDialog.getContent()[1];
		assert.equal(oBar.getItems().length, 3);
		assert.equal(oBar.getSelectedKey(), "link");
		var oHow = oDialog.findAggregatedObjects(true, function (o) { return o.getId() === oDialog.getId() + "--how"; })[0];
		var oAtt = oHow.getItems().filter(function (i) { return i.getKey() === "att"; })[0];
		assert.strictEqual(oAtt.getEnabled(), false);
		assert.ok(/planned/i.test(oAtt.getText()), oAtt.getText());
	});

	QUnit.test("filigran işaretliyken sınır notu görünür", function (assert) {
		ShareDialog.open({ docId: DOC, title: "Fatura 4711", conf: 0, tab: "link", model: null, rules: RULES, now: NOW });
		// ui5lint-disable-next-line no-deprecated-api
		Core.applyChanges();
		var oDialog = ShareDialog._dialog();
		var oNote = oDialog.findAggregatedObjects(true, function (o) { return o.getId() === oDialog.getId() + "--wmNoteLink"; })[0];
		assert.ok(oNote, "not var");
		assert.strictEqual(oNote.getVisible(), true, "varsayılan filigran açık");
		assert.ok(/can still be saved/i.test(oNote.getText()), oNote.getText());
		oDialog.getModel("share").setProperty("/link/watermark", false);
		assert.strictEqual(oNote.getVisible(), false);
	});
	QUnit.test("ShareDialog varsayılan süre ayardan", function (assert) {
		var m = ShareDialog.defaults("mail", "F", NOW, 14);
		assert.deepEqual([m.expiry, m.customDate], ["custom", "2026-12-23"]);
		assert.equal(ShareDialog.request("mail", Object.assign(m, { docId: DOC, to: "a@b.uz" }), NOW).ExpiresAt,
			"2026-12-23T23:59:59.000Z", "bitiş bugün+14");
		assert.equal(ShareDialog.defaults("mail", "F", NOW, 30).expiry, "30d");
		var l30 = ShareDialog.defaults("link", "F", NOW, 30);
		assert.deepEqual([l30.expiry, l30.customDate], ["custom", "2027-01-08"], "bağlantıda 30 gün seçeneği yok");
		assert.equal(ShareDialog.defaults("mail", "F", NOW, 1).expiry, "24h");
		assert.equal(ShareDialog.defaults("link", "F", NOW, 0).expiry, "7d", "ayar yoksa 7 gün");
		assert.equal(ShareDialog.defaults("mail", "F", NOW).customDate, "", "mail özel tarih alanı boş");
	});

	QUnit.test("kurallardaki varsayılan süre pencereye uygulanır", function (assert) {
		ShareDialog.open({ docId: DOC, title: "F", conf: 0, tab: "mail", model: null,
			rules: Object.assign({ DefaultDays: 14 }, RULES), now: NOW });
		// ui5lint-disable-next-line no-deprecated-api
		Core.applyChanges();
		var oDialog = ShareDialog._dialog();
		var oModel = oDialog.getModel("share");
		assert.deepEqual([oModel.getProperty("/mail/expiry"), oModel.getProperty("/mail/customDate")], ["custom", "2026-12-23"]);
		assert.equal(oModel.getProperty("/link/expiry"), "custom");
		var oDate = oDialog.findAggregatedObjects(true, function (o) { return o.getId() === oDialog.getId() + "--mailDate"; })[0];
		assert.ok(oDate && oDate.getVisible(), "mail özel tarih seçicisi görünür");
	});
});
