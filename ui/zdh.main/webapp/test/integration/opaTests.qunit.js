/* global QUnit */
sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/opaQunit",
	"./pages/Shell"
], function (Opa5, opaTest) {
	"use strict";

	// Fiori Elements kaynakları testte önbelleksiz yüklenir: yönetim bileşeninin ilk açılışı uzun sürer.
	QUnit.config.testTimeout = 300000;
	Opa5.extendConfig({ autoWait: true, timeout: 180 });

	QUnit.module("DocHub kabuğu");

	opaTest("sol menü ve açılışta belge gezgini", function (Given, When, Then) {
		Given.iStartMyAppInAFrame({
			source: sap.ui.require.toUrl("zdh/main/test/flpSandbox.html") + "#DocHub-manage",
			width: 1440,
			height: 1000,
			timeout: 180
		});
		Then.onTheShell.iSeeMenuGroups(["grp:content", "grp:config", "grp:auth", "grp:system"]);
		Then.onTheShell.iSeeTableWithRows("SearchResult", 3);
		Then.onTheShell.iSeeStatusFilter("A");
	});

	opaTest("yönetim ekranı ilk seferde kabuğun içinde açılır", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("users");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/admin&\/a\/UserRole/);
		Then.onTheShell.iSeeTableWithRows("UserRole", 1);
	});

	opaTest("çöp kutusu belge gezginini Status = T ile gösterir", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("trash");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/trash/);
		Then.onTheShell.iSeeStatusFilter("T");
	});

	opaTest("belge gezginine dönünce varsayılan süzgeç geri gelir", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("docs");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/docs/);
		Then.onTheShell.iSeeStatusFilter("A");
		Then.onTheShell.iSeeTableWithRows("SearchResult", 3);
		Then.iTeardownMyApp();
	});
});
