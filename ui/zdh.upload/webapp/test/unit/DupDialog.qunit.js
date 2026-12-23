sap.ui.define([
	"zdh/upload/model/DupDialog",
	"sap/base/i18n/ResourceBundle"
], function (DupDialog, ResourceBundle) {
	"use strict";

	var oBundle = ResourceBundle.create({ bundleName: "zdh.lib.i18n.i18n", supportedLocales: ["en"], fallbackLocale: "en" });
	var D1 = "00000000-0000-0000-0000-0000000000d1";

	function find(oDialog, sType) {
		return oDialog.findAggregatedObjects(true, function (o) { return o.isA(sType); });
	}

	function continueButton(oDialog) {
		return oDialog.getBeginButton();
	}

	QUnit.module("DupDialog", {
		afterEach: function () {
			if (this.oHandle) {
				this.oHandle.dialog.destroy();
			}
		}
	});

	QUnit.test("duplicate visible shows link", function (assert) {
		this.oHandle = DupDialog.create([{ Kind: "H", Visible: true, DocId: D1, Title: "Fatura 2026-001" }], oBundle, "a.pdf");
		var aLinks = find(this.oHandle.dialog, "sap.m.Link");
		assert.strictEqual(aLinks.length, 1, "bir bağlantı");
		assert.strictEqual(aLinks[0].getText(), "Fatura 2026-001", "başlık");
		assert.strictEqual(aLinks[0].getHref(), "#DocHubDocument-display?DocId=" + D1, "belge sayfası");
		assert.notOk(find(this.oHandle.dialog, "sap.m.Text").some(function (o) {
			return o.getText() === oBundle.getText("msg.dupHidden");
		}), "gizli metni yok");
	});

	QUnit.test("duplicate hidden shows generic text and requires reason", function (assert) {
		var done = assert.async();
		var oHandle = this.oHandle = DupDialog.create([{ Kind: "K", Visible: false, DocId: "", Title: "" }], oBundle, "a.pdf");
		assert.strictEqual(find(oHandle.dialog, "sap.m.Link").length, 0, "bağlantı yok");
		assert.ok(find(oHandle.dialog, "sap.m.Text").some(function (o) {
			return o.getText() === oBundle.getText("msg.dupHidden");
		}), "genel metin");
		var oReason = find(oHandle.dialog, "sap.m.TextArea")[0];
		assert.notOk(continueButton(oHandle.dialog).getEnabled(), "gerekçesiz devam kapalı");
		oReason.setValue("   ");
		oReason.fireLiveChange({ value: "   " });
		assert.notOk(continueButton(oHandle.dialog).getEnabled(), "boşluk gerekçe sayılmaz");
		oReason.setValue("ikinci nüsha");
		oReason.fireLiveChange({ value: "ikinci nüsha" });
		assert.ok(continueButton(oHandle.dialog).getEnabled(), "gerekçeyle açık");
		oHandle.result.then(function (oResult) {
			assert.deepEqual(oResult, { proceed: true, reason: "ikinci nüsha" }, "devam ve gerekçe");
			done();
		});
		continueButton(oHandle.dialog).firePress();
	});

	QUnit.test("cancel resolves without proceeding", function (assert) {
		var oHandle = this.oHandle = DupDialog.create([{ Kind: "H", Visible: true, DocId: D1, Title: "T" }], oBundle, "a.pdf");
		oHandle.dialog.getEndButton().firePress();
		return oHandle.result.then(function (oResult) {
			assert.deepEqual(oResult, { proceed: false, reason: "" });
		});
	});
});
