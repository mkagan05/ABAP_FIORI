/* global QUnit */
sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/opaQunit",
	"./pages/Shell",
	"./pages/Dash",
	"./pages/Reports",
	"./pages/Tasks",
	"./pages/Flows",
	"./pages/Designer",
	"./pages/Shares",
	"./pages/Review"
], function (Opa5, opaTest) {
	"use strict";

	// Fiori Elements kaynakları testte önbelleksiz yüklenir: yönetim bileşeninin ilk açılışı uzun sürer.
	QUnit.config.testTimeout = 300000;
	Opa5.extendConfig({ autoWait: true, timeout: 180 });

	QUnit.module("DocHub kabuğu");

	opaTest("sol menü ve açılışta gösterge paneli", function (Given, When, Then) {
		Given.iStartMyAppInAFrame({
			source: sap.ui.require.toUrl("zdh/main/test/flpSandbox.html") + "#DocHub-manage",
			width: 1440,
			height: 1000,
			timeout: 180
		});
		Then.onTheShell.iSeeMenuGroups(["grp:general", "grp:content", "grp:quality", "grp:config", "grp:workflow",
			"grp:auth", "grp:system"]);
		Then.onTheShell.iSeeMenuSelected("dash");
		Then.onTheShell.iSeeTaskBadge("7");
		Then.onTheDashboard.iSeeDashboard();
		Then.onTheDashboard.iSeeKpiTilesWithValues(6);
		Then.onTheDashboard.iSeeKpiValue("PEND", "149");
		Then.onTheDashboard.iSeeCharts(4);
		Then.onTheDashboard.iSeeActivityItems(1);
	});

	opaTest("panel düzeni kaydedilir", function (Given, When, Then) {
		When.onTheDashboard.iSaveLayout();
		Then.onTheDashboard.iSeeToast("Dashboard layout saved");
	});

	opaTest("toplam belge kutucuğu belge gezginini açar", function (Given, When, Then) {
		When.onTheDashboard.iPressKpi("DOCS");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/docs/);
		Then.onTheShell.iSeeTableWithRows("SearchResult", 3);
		Then.onTheShell.iSeeStatusFilter("A");
	});

	opaTest("raporlar menüsü belge hacmi raporunu açar", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("reports");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/reports/);
		Then.onTheReports.iSeeReport("vol");
		Then.onTheReports.iSeeChart();
		Then.onTheReports.iSeeTableRows(6, "Repository");
	});

	opaTest("indeks kalitesi raporu tabloyla", function (Given, When, Then) {
		When.onTheReports.iSelectReport("qual");
		Then.onTheShell.iSeeHash(/reports\?r=qual/);
		Then.onTheReports.iSeeChart();
		Then.onTheReports.iSeeTableRows(7, "Document type");
	});

	opaTest("SLA raporu grafikle", function (Given, When, Then) {
		When.onTheReports.iSelectReport("sla");
		Then.onTheShell.iSeeHash(/reports\?r=sla/);
		Then.onTheReports.iSeeChart();
		Then.onTheReports.iSeeTableRows(5, "Step");
	});

	opaTest("derin bağlantı r=RETENTION saklama raporunu açar", function (Given, When, Then) {
		When.onTheReports.iOpenHash("#DocHub-manage&/reports?r=RETENTION");
		Then.onTheReports.iSeeReport("ret");
		Then.onTheReports.iSeeTableRows(5, "Document type");
	});

	opaTest("depolama raporu kapasite çizgisini gösterir", function (Given, When, Then) {
		When.onTheReports.iSelectReport("stor");
		Then.onTheReports.iSeeReport("stor").and.iSeeSeriesCount(3);
	});

	opaTest("abone olunca abonelik kaydedilir", function (Given, When, Then) {
		When.onTheReports.iSubscribe();
		Then.onTheDashboard.iSeeToast("Will be emailed every Monday at 08:00");
	});

	opaTest("aynı gün ve saate ikinci abonelik yenisini açmaz", function (Given, When, Then) {
		When.onTheReports.iSubscribe();
		Then.onTheDashboard.iSeeToast("Will be emailed every Monday at 08:00");
		Then.onTheReports.iSeeSubscriptions("REPO", 1);
	});

	opaTest("panelde bekleyen işlerim", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("dash");
		Then.onTheDashboard.iSeeMyTasks(5);
		When.onTheDashboard.iPressMyTask(0);
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/tasks\?t=/);
		Then.onTheTasks.iSeeDetailOf("Hukuk müdürü + finans onayı");
	});

	opaTest("görevlerim ilk görevi seçili açar", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("tasks");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/tasks/);
		Then.onTheTasks.iSeeTasksWithFirstSelected(7);
		Then.onTheTasks.iSeeDetailOf("Hukuk müdürü + finans onayı");
		Then.onTheTasks.iSeeTimeline();
	});

	opaTest("derin bağlantı t= görevi seçer", function (Given, When, Then) {
		When.onTheReports.iOpenHash("#DocHub-manage&/tasks?t=00000000-0000-0000-0000-000000007a04");
		Then.onTheTasks.iSeeDetailOf("İK doğrulaması");
		Then.onTheTasks.iSeeTimeline();
	});

	opaTest("açıklamasız red uyarı verir", function (Given, When, Then) {
		When.onTheTasks.iPress("taskReject");
		Then.onTheDashboard.iSeeToast("Write a comment to reject or return");
		Then.onTheTasks.iSeeNoteError();
	});

	opaTest("onaylayınca görev listeden düşer ve bildirim", function (Given, When, Then) {
		When.onTheTasks.iRememberTaskCount().and.iPress("taskApprove");
		Then.onTheDashboard.iSeeToast("Decision saved: Approved");
		Then.onTheTasks.iSeeOneTaskLess();
		Then.onTheShell.iSeeTaskBadge("6");
	});

	opaTest("vekâlet kaydedilir", function (Given, When, Then) {
		When.onTheTasks.iPress("taskSubst").and.iChooseSubstitute("MAYDIN").and.iPress("substSave");
		Then.onTheDashboard.iSeeToast("Murat Aydın");
	});

	opaTest("akış izleme tabloları dolu", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("flows");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/flows/);
		Then.onTheFlows.iSeeKpis();
		Then.onTheFlows.iSeeTables(6, 16);
	});

	opaTest("gecikenlere hatırlat bildirim verir", function (Given, When, Then) {
		When.onTheFlows.iRemindLate();
		Then.onTheDashboard.iSeeToast("Reminder sent for 9 overdue steps");
	});

	opaTest("tasarımcıda aç tasarımcıya gider", function (Given, When, Then) {
		When.onTheFlows.iOpenDesignerOf("WF02");
		Then.onTheShell.iSeeHash(/designer\?f=WF02/);
		Then.onTheDesigner.iSeeSteps(8);
	});

	opaTest("tasarımcı WF01'i açar ve adım seçilince özellik paneli", function (Given, When, Then) {
		When.onTheReports.iOpenHash("#DocHub-manage&/designer?f=WF01");
		When.onTheDesigner.iClickStep("n3");
		Then.onTheDesigner.iSeePanelFor("Condition", 2);
		Then.onTheShell.iSeeMenuSelected("designer");
	});

	opaTest("doğrula bildirim verir", function (Given, When, Then) {
		When.onTheDesigner.iPress("dsValidate");
		Then.onTheDashboard.iSeeToast("Validation: 0 errors, 1 warnings");
	});

	opaTest("paletten adım eklenir", function (Given, When, Then) {
		When.onTheDesigner.iClickStep("n8").and.iPressPalette("mail");
		Then.onTheDesigner.iSeeOneStepMore();
		Then.onTheDashboard.iSeeToast("Step added: Notification");
	});

	opaTest("kaydet taslak sürümü bildirir", function (Given, When, Then) {
		When.onTheDesigner.iPress("dsSave");
		Then.onTheDashboard.iSeeToast("Draft saved: v4");
		Then.onTheDesigner.iSeeVersion("v3 published · v4 draft");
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
		When.onTheShell.iSelectMenu("explorer");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/docs/);
		Then.onTheShell.iSeeStatusFilter("A");
		Then.onTheShell.iSeeTableWithRows("SearchResult", 3);
	});

	opaTest("belge türleri sayfasında seçim listeleri sekmesi", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("doctypes");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/admin&\/a\/DocType/);
		When.onTheShell.iSelectTab("ValueList");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/admin&\/a\/ValueList/);
		Then.onTheShell.iSeeMenuSelected("doctypes");
	});

	opaTest("yapılmamış ekran yer tutucu sayfayla açılır", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("qpanel");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/soon\/qpanel/);
		Then.onTheShell.iSeeSoonTitle("Quality dashboard");
	});

	opaTest("paylaşımlar ekranı 6 satır ve 4 KPI", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("shares");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/shares/);
		Then.onTheShares.iSeeShares(6, 4);
		Then.onTheShares.iSeeRowStatus(0, "Active");
	});

	opaTest("iptal et onaylanınca durum İptal edildi", function (Given, When, Then) {
		When.onTheShares.iRevokeRow(0);
		When.onTheShares.iConfirm();
		Then.onTheShares.iSeeRowStatus(0, "Revoked");
		Then.onTheDashboard.iSeeToast("Link revoked");
	});

	opaTest("zil 2 okunmamış; tıklayınca belgeye gider ve sayı 1", function (Given, When, Then) {
		Then.onTheShares.iSeeBellCount("2");
		When.onTheShares.iOpenBell();
		Then.onTheShares.iSeeBoldNotifications(2);
		When.onTheShares.iPressNotification("mentioned you");
		Then.onTheShell.iSeeHash(/docs&\/d\/Document\(DocId=00000000-0000-0000-0000-0000000000d1\)/);
		Then.onTheShares.iSeeBellCount("1");
	});

	opaTest("genel arama belge gezgininde arar", function (Given, When, Then) {
		When.onTheShell.iSearchGlobally("Fatura");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/docs/);
		Then.onTheShell.iSeeBasicSearch("Fatura");
	});

	opaTest("menüden belge inceleme: inceleme bekleyen görevlerim", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("review");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/review/);
		Then.onTheReview.iSeeReviewTasks(1);
	});

	opaTest("inceleme: WF02 adımları, 6 değişiklik; Kabul et → sayaç 5, Reddet → sayaç 4", function (Given, When, Then) {
		When.onTheReview.iPressReviewTask(0);
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/review\?d=00000000-0000-0000-0000-0000000000d5&t=/);
		Then.onTheReview.iSeeSteps(["Hukuk incelemesi", "Karşı taraf görüşü", "Açık değişiklik var mı?", "Hukuk müdürü + finans onayı",
			"E-imza", "Nihai sürüm"], "Hukuk incelemesi");
		Then.onTheReview.iSeeChanges(6);
		Then.onTheReview.iSeePending("Pending changes: 6");
		When.onTheReview.iAcceptChange(0);
		Then.onTheReview.iSeeChangeState(0, "Accepted");
		Then.onTheReview.iSeePending("Pending changes: 5");
		// Karar yeni ara sürüm açar; ikinci karar güncel sürüme gider (eski sürüme karar sunucuda 133).
		When.onTheReview.iRejectChange(1);
		Then.onTheReview.iSeeChangeState(1, "Rejected");
		Then.onTheReview.iSeePending("Pending changes: 4");
	});

	opaTest("karşılaştır v0.3 ↔ v0.4: eklenen metin görünür", function (Given, When, Then) {
		When.onTheReview.iCompare(3, 4);
		Then.onTheReview.iSeeDiffInsert("45 (kırk beş)");
		When.onTheReview.iPress("rvDiffClose");
	});

	opaTest("turu tamamla açık değişiklikle yeni tura döner; tümünü kabul et", function (Given, When, Then) {
		When.onTheReview.iPress("rvComplete");
		Then.onTheDashboard.iSeeToast("Open changes remain: the workflow returns to a new review round");
		When.onTheReview.iPress("rvAcceptAll");
		Then.onTheDashboard.iSeeToast("All changes accepted");
		Then.onTheReview.iSeePending("Pending changes: 0");
	});

	opaTest("belge sayfasından Karşılaştır: cmp=4 önceki sürümle karşılaştırmayı açar", function (Given, When, Then) {
		When.onTheReview.iOpenHash("DocHub-manage&/review?d=00000000-0000-0000-0000-0000000000d5&cmp=4");
		Then.onTheReview.iSeeDiffInsert("45 (kırk beş)");
		When.onTheReview.iPress("rvDiffClose");
		Then.iTeardownMyApp();
	});
});
