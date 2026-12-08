/* global QUnit */
sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/opaQunit",
	"./pages/Explorer"
], function (Opa5, opaTest) {
	"use strict";

	Opa5.extendConfig({ autoWait: true, timeout: 120, viewNamespace: "zdh.explorer" });

	QUnit.module("Belge gezgini");

	opaTest("list shows SearchResult rows", function (Given, When, Then) {
		Given.iStartMyAppInAFrame({
			source: sap.ui.require.toUrl("zdh/explorer/test/flpSandbox.html") + "#DocHubDocument-search",
			width: 1440,
			height: 1000,
			timeout: 120
		});
		When.onTheExplorer.iResetServerCounters();
		Then.onTheExplorer.iSeeResultRows(3);
	});

	opaTest("facet click adds filter and refreshes counts", function (Given, When, Then) {
		Then.onTheExplorer.iSeeFacetFields(["DOCTYPE", "VENDOR"]);
		When.onTheExplorer.iClickFacet("DOCTYPE", "INVOICE");
		Then.onTheExplorer.iSeeFilterCondition("DocType", "INVOICE");
		Then.onTheExplorer.iSeeFacetFields(["VENDOR"]);
		Then.onTheExplorer.iSeeResultRows(2);
	});

	opaTest("index facet click adds IndexFilter condition", function (Given, When, Then) {
		When.onTheExplorer.iClickFacet("VENDOR", "ACME");
		Then.onTheExplorer.iSeeFilterCondition("IndexFilter", "[{\"field\":\"VENDOR\",\"op\":\"EQ\",\"low\":\"ACME\"}]");
	});

	opaTest("object page shows index table and versions", function (Given, When, Then) {
		When.onTheExplorer.iOpenDocument("Fatura 2026-001");
		// Alt bölüm tabloları görünür alana girince bağlanır (FE tembel yükleme).
		When.onTheExplorer.iGoToSection("Versions");
		Then.onTheExplorer.iSeeObjectPageTables();
	});

	opaTest("preview renders pdf", function (Given, When, Then) {
		Then.onTheExplorer.iSeePdfPreview();
	});

	opaTest("register view called once on open", function (Given, When, Then) {
		Then.onTheExplorer.iSeeViewRegisteredOnce();
		Then.iTeardownMyApp();
	});
});
