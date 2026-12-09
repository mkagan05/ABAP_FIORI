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
	});

	opaTest("new version uploads the picked file; duplicate asks for a reason", function (Given, When, Then) {
		var D1 = "00000000-0000-0000-0000-0000000000d1";
		When.onTheExplorer.iPickFileForNewVersion("fatura-v2.pdf");
		When.onTheExplorer.iPressNewVersion();
		When.onTheExplorer.iPickFileForNewVersion("fatura-dup.pdf");
		When.onTheExplorer.iPressNewVersion();
		When.onTheExplorer.iGiveDuplicateReason("imzalı kopya");
		Then.onTheExplorer.iSeeNewVersionPosts([
			[D1, "fatura-v2.pdf", "application/pdf", true, ""],
			[D1, "fatura-dup.pdf", "application/pdf", true, ""],
			[D1, "fatura-dup.pdf", "application/pdf", true, "imzalı kopya"]
		]);
	});

	opaTest("belgeden akış başlat; açık akış varken 089 iletisi", function (Given, When, Then) {
		var D1 = "00000000-0000-0000-0000-0000000000d1";
		When.onTheExplorer.iPressStartFlow();
		Then.onTheExplorer.iSeeStartFlowPosts([[D1, "WF01"]]);
		When.onTheExplorer.iPressStartFlow();
		Then.onTheExplorer.iSeeErrorDialog("open flow");
		Then.iTeardownMyApp();
	});
});
