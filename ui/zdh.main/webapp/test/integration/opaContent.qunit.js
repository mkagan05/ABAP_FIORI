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

	opaTest("gezginde kilitli belge çipi", function (Given, When, Then) {
		Then.onTheContent.iSeeVisibleCopies("exHoldChip", 1);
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
	});

	QUnit.module("Kabinetler (M7d)");

	opaTest("kabinet ağacı: ilk sözleşme klasörü, 7 belge, kaynak çipleri, 5 yetki satırı", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("cabinets");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/cabinets/);
		Then.onTheContent.iSeeText("cbName", "SZL-2026-0141 · Toshkent Energo Servis");
		Then.onTheContent.iSeeText("cbLevel", "Sözleşme");
		Then.onTheContent.iSeeText("cbDocsTitle", "Documents (7)");
		Then.onTheContent.iSeeRows("cbTable", 7);
		Then.onTheContent.iSeeFirstCell("cbTable", "Source", "S");
		Then.onTheContent.iSeeRows("cbAclTable", 5);
		Then.onTheContent.iSeeRows("cbSubs", 5);
	});

	opaTest("şablondan alt klasör: Toshkent altında yeni sözleşme klasörü", function (Given, When, Then) {
		When.onTheContent.iPressTreeItem("Toshkent");
		Then.onTheContent.iSeeText("cbName", "Toshkent");
		When.onTheContent.iPress("cbSub");
		When.onTheContent.iFillOpenFields({ "Sözleşme no": "SZL-2026-0300", "Karşı taraf": "Test Kabel" });
		When.onTheContent.iPress("cbDlgOpenOk");
		Then.onTheContent.iSeeText("cbName", "SZL-2026-0300 · Test Kabel");
		Then.onTheContent.iSeeRows("cbSubs", 5);
		Then.onTheContent.iSeeText("cbDocsTitle", "Documents (0)");
	});

	opaTest("takip et / takibi bırak", function (Given, When, Then) {
		When.onTheContent.iPress("cbFollow");
		Then.onTheContent.iSeeText("cbFollow", "Unfollow");
		When.onTheContent.iPress("cbFollow");
		Then.onTheContent.iSeeText("cbFollow", "Follow");
	});

	opaTest("yetki: yazılan kullanıcıyla paylaş, satırdan kaldır; boş alt klasörü sil", function (Given, When, Then) {
		Then.onTheContent.iSeeText("cbName", "SZL-2026-0300 · Test Kabel");
		When.onTheContent.iRememberRows("cbAclTable");
		When.onTheContent.iPress("cbShare");
		When.onTheContent.iEnterText("cbDlgGrantWho", "akarimov");
		When.onTheContent.iPress("cbDlgGrantOk");
		Then.onTheContent.iSeeRowsDelta("cbAclTable", 1);
		When.onTheContent.iPressRowButton("cbAclDel");
		Then.onTheContent.iSeeRowsDelta("cbAclTable", 0);
		When.onTheContent.iPressFirst("cbSubName");
		Then.onTheContent.iSeeText("cbDocsTitle", "Documents (0)");
		When.onTheContent.iPress("cbDelete");
		When.onTheContent.iConfirm("Delete");
		Then.onTheContent.iSeeText("cbName", "SZL-2026-0300 · Test Kabel");
		Then.onTheContent.iSeeRows("cbSubs", 4);
	});

	opaTest("buraya yükle yükleme ekranını klasörle açar", function (Given, When, Then) {
		When.onTheContent.iPress("cbUploadHere");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/upload\?folder=00000000-0000-0000-000b-/);
		Then.iTeardownMyApp();
	});
});
