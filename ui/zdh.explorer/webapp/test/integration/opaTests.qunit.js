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
	});

	QUnit.module("Belge detayı işbirliği", {
		// QUnit 90 sn'de keser; OPA'nın hatası raporlansın diye bekleme daha kısa.
		before: function () { Opa5.extendConfig({ timeout: 40 }); }
	});

	opaTest("teslim al → çip ve ipucu; teslim et → yeni sürüm penceresi", function (Given, When, Then) {
		var D1 = "00000000-0000-0000-0000-0000000000d1";
		When.onTheExplorer.iScrollToTop();
		Then.onTheExplorer.iSeeHeaderActions(["download", "markup", "checkOut", "mail", "link", "sign", "newVersion", "startFlow",
			"placeHold"]);
		When.onTheExplorer.iPressHeaderAction("checkOut");
		Then.onTheExplorer.iSeeToast("The document is yours: others cannot upload a new version");
		Then.onTheExplorer.iSeeCheckoutChip("Kağan");
		Then.onTheExplorer.iSeeHeaderActions(["download", "markup", "checkIn", "release", "mail", "link", "sign", "newVersion",
			"startFlow"]);
		When.onTheExplorer.iPickFileForNewVersion("fatura-v3.pdf");
		When.onTheExplorer.iPressHeaderAction("checkIn");
		Then.onTheExplorer.iSeeLastNewVersionPost([D1, "fatura-v3.pdf"]);
		When.onTheExplorer.iPressHeaderAction("release");
		Then.onTheExplorer.iSeeNoCheckoutChip();
	});

	opaTest("yorum @bahsetme ile gönderilir", function (Given, When, Then) {
		When.onTheExplorer.iGoToCustomSection("Comments");
		Then.onTheExplorer.iSeeListItems("commentList", 3);
		When.onTheExplorer.iPostComment("@Sergey Ivanov ek protokolü ekledim");
		Then.onTheExplorer.iSeeListItems("commentList", 4);
		Then.onTheExplorer.iSeeStoredComment("@Sergey Ivanov ek protokolü ekledim", "SIVANOV");
		Then.onTheExplorer.iSeeToast("Comment added, Sergey Ivanov was notified");
	});

	opaTest("etiket eklenir", function (Given, When, Then) {
		When.onTheExplorer.iScrollToTop();
		Then.onTheExplorer.iSeeTags(["2026-Q4", "bakım"]);
		When.onTheExplorer.iAddTag("acil");
		Then.onTheExplorer.iSeeTags(["2026-Q4", "acil", "bakım"]);
		Then.onTheExplorer.iSeeToast("Tag added");
	});

	opaTest("süreli bağlantı oluşturulur ve adres görünür", function (Given, When, Then) {
		When.onTheExplorer.iPressHeaderAction("link");
		When.onTheExplorer.iFillShareField("password", "Gizli-42");
		When.onTheExplorer.iPressShareButton("go");
		Then.onTheExplorer.iSeeShareText("url", "https://dochub.example/s/7KQ2-M9XA");
		When.onTheExplorer.iPressShareButton("close");
	});

	opaTest("kimler erişebilir 5 satır; Yetki analizinde aç belgeyle gider", function (Given, When, Then) {
		When.onTheExplorer.iGoToCustomSection("Access");
		Then.onTheExplorer.iSeeTableRows("accessTable", 5);
		When.onTheExplorer.iStubNavigation();
		When.onTheExplorer.iPressButton("--accEffective");
		Then.onTheExplorer.iSeeNavigation("DocHub-manage&/effective?doc=00000000-0000-0000-0000-0000000000d1");
	});

	opaTest("imzalar Planlandı", function (Given, When, Then) {
		When.onTheExplorer.iGoToCustomSection("Signatures");
		Then.onTheExplorer.iSeeSignaturesPlanned();
	});

	opaTest("başkasının teslim aldığı belgede Teslim al yok, ipucu ad gösterir", function (Given, When, Then) {
		When.onTheExplorer.iOpenDocumentById("00000000-0000-0000-0000-0000000000d3");
		Then.onTheExplorer.iSeeCheckoutChip("Sergey Ivanov");
		Then.onTheExplorer.iSeeHeaderActions(["download", "mail", "link", "sign", "newVersion", "placeHold"]);
	});

	opaTest("gizli belgeyi dış e-postayla paylaşma 102 iletisini gösterir", function (Given, When, Then) {
		When.onTheExplorer.iPressHeaderAction("mail");
		When.onTheExplorer.iFillShareField("to", "legal@navoimetall.uz");
		When.onTheExplorer.iPressShareButton("go");
		Then.onTheExplorer.iSeeShareText("error", "Documents of this confidentiality cannot be shared externally");
		When.onTheExplorer.iPressShareButton("close");
	});

	QUnit.module("İşaretleme ve tarayıcıda düzenleme (M4)", {
		before: function () { Opa5.extendConfig({ timeout: 40 }); }
	});

	opaTest("PDF: İşaretle → araçlar ve 3 işaret; vurgu eklenir; işaretli PDF indirilir ve günlüğe yazılır", function (Given, When, Then) {
		var D1 = "00000000-0000-0000-0000-0000000000d1";
		When.onTheExplorer.iOpenDocumentById(D1);
		When.onTheExplorer.iScrollToTop();
		Then.onTheExplorer.iSeeHeaderActions(["download", "markup", "checkOut", "mail", "link", "sign", "newVersion", "startFlow",
			"placeHold"]);
		When.onTheExplorer.iPressHeaderAction("markup");
		Then.onTheExplorer.iSeeMarkupBar();
		Then.onTheExplorer.iSeeMarks(3);
		When.onTheExplorer.iDrawHighlight();
		Then.onTheExplorer.iSeeMarks(4);
		When.onTheExplorer.iStubMarkedSave();
		When.onTheExplorer.iPressButton("--markedPdf");
		Then.onTheExplorer.iSeeMarkedPdf("fatura-001-v2-marked.pdf");
		Then.onTheExplorer.iSeeAccessLog(D1, "MPDF");
		When.onTheExplorer.iPressButton("--markupDone");
	});

	opaTest("DOCX: Tarayıcıda düzenle sahte OnlyOffice'i açar; Değişiklikleri incele inceleme ekranına gider", function (Given, When, Then) {
		var D5 = "00000000-0000-0000-0000-0000000000d5";
		When.onTheExplorer.iOpenDocumentById(D5);
		When.onTheExplorer.iScrollToTop();
		Then.onTheExplorer.iSeeHeaderAction("editOnline", true);
		Then.onTheExplorer.iSeeHeaderAction("markup", false);
		When.onTheExplorer.iPressHeaderAction("editOnline");
		Then.onTheExplorer.iSeeFakeEditor("OnlyOffice · SZL-2026-0219 · Buxoro Invest · edit");
		When.onTheExplorer.iPressButton("--officeClose");
		When.onTheExplorer.iStubNavigation();
		When.onTheExplorer.iGoToSection("Versions");
		When.onTheExplorer.iPressHeaderAction("reviewChanges");
		Then.onTheExplorer.iSeeNavigation("DocHub-manage&/review?d=" + D5);
		Then.onTheExplorer.iSeeHeaderAction("archive", false);
	});

	opaTest("hukuki kilit: gerekçesiz olmaz; koyunca çip, kaldırınca çip gider", function (Given, When, Then) {
		When.onTheExplorer.iOpenDocumentById("00000000-0000-0000-0000-0000000000d2");
		When.onTheExplorer.iScrollToTop();
		Then.onTheExplorer.iSeeHeaderAction("releaseHold", false);
		When.onTheExplorer.iPressHeaderAction("placeHold");
		When.onTheExplorer.iPressDialogButton("holdOk");
		Then.onTheExplorer.iSeeHoldReasonError();
		When.onTheExplorer.iEnterHoldReason("Dava 2026/14");
		When.onTheExplorer.iPressDialogButton("holdOk");
		Then.onTheExplorer.iSeeToast("Legal hold placed");
		Then.onTheExplorer.iSeeHoldChip(true);
		Then.onTheExplorer.iSeeHeaderAction("placeHold", false);
		When.onTheExplorer.iPressHeaderAction("releaseHold");
		When.onTheExplorer.iEnterHoldReason("Dava kapandı");
		When.onTheExplorer.iPressDialogButton("holdOk");
		Then.onTheExplorer.iSeeToast("Legal hold released");
		Then.onTheExplorer.iSeeHoldChip(false);
	});

	opaTest("taslak belgede Arşivle görünür; basınca belge arşivlenir", function (Given, When, Then) {
		When.onTheExplorer.iOpenDocumentById("00000000-0000-0000-0000-0000000000d6");
		When.onTheExplorer.iScrollToTop();
		Then.onTheExplorer.iSeeHeaderAction("archive", true);
		When.onTheExplorer.iPressHeaderAction("archive");
		Then.onTheExplorer.iSeeToast("Document archived");
		Then.onTheExplorer.iSeeHeaderAction("archive", false);
		Then.iTeardownMyApp();
	});
});
