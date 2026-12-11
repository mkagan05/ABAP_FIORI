/* global QUnit */
sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/opaQunit",
	"./pages/Shell",
	"./pages/Dash",
	"./pages/System"
], function (Opa5, opaTest) {
	"use strict";

	QUnit.config.testTimeout = 300000;
	Opa5.extendConfig({ autoWait: true, timeout: 120 });

	QUnit.module("Sistem ekranları (M7b)");

	opaTest("gösterge panelinde içerik sunucusu yanıt süresi kartı", function (Given, When, Then) {
		Given.iStartMyAppInAFrame({
			source: sap.ui.require.toUrl("zdh/main/test/flpSandbox.html") + "#DocHub-manage",
			width: 1440,
			height: 1000,
			timeout: 180
		});
		Then.onTheSystem.iSeeVisible("dashCardSrvCard");
		Then.onTheDashboard.iSeeCharts(5);
	});

	opaTest("entegrasyonlar: 9 kart, bağlantı testi ve hazırlık durumu", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("integ");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/integ/);
		Then.onTheSystem.iSeeItems("inCards", 9);
		Then.onTheSystem.iSeeAtLeast("inLog", 6);
		When.onTheSystem.iPressIn("inCards", "Code", "CS", "inTest");
		Then.onTheDashboard.iSeeToast("Connection test successful");
		When.onTheSystem.iPressIn("inCards", "Code", "ESIGN", "inTest");
		Then.onTheDashboard.iSeeToast("Waiting for provider selection");
	});

	opaTest("entegrasyonlar: yapılandırma penceresi SM59 hedefini kaydeder", function (Given, When, Then) {
		When.onTheSystem.iPressIn("inCards", "Code", "MAIL", "inConfigure");
		When.onTheSystem.iEnterText("inCfgDest", "ZDH_MAIL");
		When.onTheSystem.iPress("inCfgSave");
		Then.onTheDashboard.iSeeToast("Configuration saved");
		When.onTheSystem.iPressIn("inCards", "Code", "MAIL", "inConfigure");
		Then.onTheSystem.iSeeDialogValue("inCfgDest", "ZDH_MAIL");
		When.onTheSystem.iPress("inCfgCancel");
	});

	opaTest("depolar: 3 sunucu kartı, depo tablosu ve tümünü test et", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("repos");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/repos/);
		Then.onTheSystem.iSeeItems("rpServers", 3);
		Then.onTheSystem.iSeeItems("rpTable", 8);
		Then.onTheSystem.iSeeCharts("rpChart", 2);
		When.onTheSystem.iPress("rpTestAll");
		Then.onTheDashboard.iSeeToast("All repositories tested: 2 successful, 1 warning");
		When.onTheSystem.iPressIn("rpServers", "ServerId", "CS-PRD-01", "rpTest");
		Then.onTheDashboard.iSeeToast("Connection test successful: 42 ms");
	});

	opaTest("denetim günlüğü: süzgeç ve boş sonuç", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("audit");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/audit/);
		Then.onTheSystem.iSeeItems("adTable", 26);
		Then.onTheSystem.iSeeCharts("adChart", 1);
		When.onTheSystem.iSelectKey("adFCode", "!");
		Then.onTheSystem.iSeeItems("adTable", 1);
		When.onTheSystem.iSelectKey("adFCode", "");
		When.onTheSystem.iEnterText("adFDoc", "YOK");
		When.onTheSystem.iPress("adSearch");
		Then.onTheSystem.iSeeNoData("adTable", "No records.");
	});

	opaTest("denetim günlüğü: erişim günlüğü sekmesi", function (Given, When, Then) {
		When.onTheSystem.iSelectTab("adTabs", "access");
		Then.onTheSystem.iSeeAtLeast("adAccess", 1);
	});

	opaTest("çöp kutusu: geri yükle ve kalıcı sil", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("trash");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/trash/);
		Then.onTheSystem.iSeeItems("trTable", 6);
		When.onTheSystem.iPressIn("trTable", "DocId", "00000000-0000-0000-000e-000000000001", "trRestore");
		Then.onTheDashboard.iSeeToast("Document restored");
		Then.onTheSystem.iSeeItems("trTable", 5);
		When.onTheSystem.iSelectRow("trTable", 0);
		When.onTheSystem.iPress("trPurge");
		When.onTheSystem.iConfirm("Delete permanently");
		Then.onTheSystem.iSeeItems("trTable", 4);
	});

	opaTest("ayarlar: paylaşım süresi kaydedilir", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("config");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/config/);
		Then.onTheSystem.iSeeSelectedText("cfDefaultLang", "SAP logon language");
		When.onTheSystem.iEnterText("cfShareDays", "14");
		When.onTheSystem.iPress("cfSave");
		Then.onTheDashboard.iSeeToast("Settings saved");
		Then.iTeardownMyApp();
	});
});
