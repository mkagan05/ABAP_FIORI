/* global QUnit */
sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/opaQunit",
	"./pages/Shell",
	"./pages/Dash",
	"./pages/Content"
], function (Opa5, opaTest) {
	"use strict";

	QUnit.config.testTimeout = 300000;
	Opa5.extendConfig({ autoWait: true, timeout: 120 });

	QUnit.module("Belge gezgini (M7d)");

	opaTest("gezgin belgeleri listeler", function (Given, When, Then) {
		Given.iStartMyAppInAFrame({
			source: sap.ui.require.toUrl("zdh/main/test/flpSandbox.html") + "#DocHub-manage",
			width: 1440,
			height: 1000,
			timeout: 180
		});
		When.onTheShell.iSelectMenu("explorer");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/explorer/);
		Then.onTheContent.iSeeText("exCount", "Documents found: 59");
		Then.onTheContent.iSeeRows("exTable", 59);
		Then.onTheContent.iSeeChips(4, 0);
	});

	opaTest("tutar koşulu (> 100.000.000) 15 belge bulur", function (Given, When, Then) {
		When.onTheContent.iSetCondition(0, "WRBTR", ">", "100.000.000");
		When.onTheContent.iPress("exGo");
		Then.onTheContent.iSeeText("exCount", "Documents found: 15");
		Then.onTheContent.iSeeRows("exTable", 15);
	});

	opaTest("kayıtlı arama çipi ölçütleri uygular", function (Given, When, Then) {
		When.onTheContent.iPressChip("Akıştaki faturalar");
		Then.onTheContent.iSeeValue("exType", "ZFI_INV");
		Then.onTheContent.iSeeValue("exStatus", "F");
		Then.onTheContent.iSeeText("exCount", "Documents found: 5");
		Then.onTheContent.iSeeFirstCell("exTable", "DocType", "ZFI_INV");
	});

	opaTest("arama kaydedilince silinebilir çip eklenir", function (Given, When, Then) {
		When.onTheContent.iPress("exSave");
		When.onTheContent.iEnterText("exSsName", "Benim faturalarım");
		When.onTheContent.iPress("exSsOk");
		Then.onTheContent.iSeeChips(5, 1);
	});

	opaTest("genel arama gezginde yeni arama açar", function (Given, When, Then) {
		When.onTheShell.iSearchGlobally("Navoi");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/explorer\?q=Navoi/);
		Then.onTheContent.iSeeValue("exQ", "Navoi");
		Then.onTheContent.iSeeValue("exType", "");
		Then.onTheContent.iSeeText("exCount", "Documents found: 2");
	});

	opaTest("satıra basınca belge ayrıntısı açılır", function (Given, When, Then) {
		When.onTheContent.iPressRow("exTable", 0);
		Then.onTheShell.iSeeHash(/docs&\/d\/Document\(DocId=/);
		Then.iTeardownMyApp();
	});
});
