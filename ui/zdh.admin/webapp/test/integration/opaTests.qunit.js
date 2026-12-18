sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/opaQunit",
	"zdh/admin/test/integration/pages/Admin"
], function (Opa5, opaTest) {
	"use strict";

	QUnit.config.testTimeout = 300000;
	Opa5.extendConfig({ timeout: 120, pollingInterval: 400, autoWait: true });

	QUnit.module("Yönetim");

	opaTest("start page lists 11 cards", function (Given, When, Then) {
		Given.iStartMyAppInAFrame({ source: sap.ui.require.toUrl("zdh/admin/test/flpSandbox.html") + "#DocHubAdmin-manage", timeout: 120 });
		Then.onTheAdmin.iSeeCards(11);
	});

	opaTest("doctype object page shows fields table with vlist value help", function (Given, When, Then) {
		When.onTheAdmin.iPressCard("DocType");
		When.onTheAdmin.iPressRow("DocType", "INVOICE");
		When.onTheAdmin.iGoToSection("DocTypeField");
		Then.onTheAdmin.iSeeTableRows("_DocTypeField", 2);
		When.onTheAdmin.iPressEdit();
		Then.onTheAdmin.iSeeValueHelpFor("_DocTypeField", "Vlist");
	});

	opaTest("config page warns when DB storage chosen", function (Given, When, Then) {
		When.onTheAdmin.iNavigateTo("Repo(RepoId='DBTEST',IsActiveEntity=true)");
		Then.onTheAdmin.iSeeStorageWarning(true);
		When.onTheAdmin.iNavigateTo("Repo(RepoId='CS',IsActiveEntity=true)");
		Then.onTheAdmin.iSeeStorageWarning(false);
	});

	opaTest("audit list is read-only (no create/delete buttons)", function (Given, When, Then) {
		When.onTheAdmin.iNavigateTo("Audit");
		Then.onTheAdmin.iSeeTableRows("Audit", 1);
		Then.onTheAdmin.iSeeNoWriteActions("Audit");
		Then.iTeardownMyApp();
	});
});
