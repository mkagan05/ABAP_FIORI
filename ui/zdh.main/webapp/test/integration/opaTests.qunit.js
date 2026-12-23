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
	"./pages/Review",
	"./pages/Registry",
	"./pages/Quality",
	"./pages/Auth",
	"./pages/Content"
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
		Then.onTheDashboard.iSeeCharts(5);
		Then.onTheDashboard.iSeeActivityItems(1);
	});

	opaTest("panel düzeni kaydedilir", function (Given, When, Then) {
		When.onTheDashboard.iSaveLayout();
		Then.onTheDashboard.iSeeToast("Dashboard layout saved");
	});

	opaTest("toplam belge kutucuğu belge gezginini açar", function (Given, When, Then) {
		When.onTheDashboard.iPressKpi("DOCS");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/explorer/);
		Then.onTheContent.iSeeRows("exTable", 59);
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

	opaTest("vekil olarak kendini seçmek reddedilir ve neden gösterilir", function (Given, When, Then) {
		When.onTheTasks.iPress("taskSubst").and.iChooseSubstitute("TESTUSER").and.iPress("substSave");
		Then.onTheTasks.iSeeErrorBox("Vekil kendisi olamaz");
		When.onTheTasks.iConfirm("Close");
		When.onTheTasks.iPress("substCancel");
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

	opaTest("örnek ayrıntısı: sistem adımları ve değişkenler; gerekçesiz atla 191, gerekçeli atla", function (Given, When, Then) {
		When.onTheFlows.iOpenInstanceDetail("00000000-0000-0000-0000-000000001a00");
		Then.onTheFlows.iSeeQueue(["s1:Error", "c1:Done"]);
		Then.onTheFlows.iSeeVars(["ONAY", "TUTAR", "VADE"]);
		When.onTheFlows.iPressQueueAction("flQueueSkip", "s1");
		When.onTheFlows.iPress("flSkipOk");
		Then.onTheTasks.iSeeErrorBox("Adımı atlamak için gerekçe zorunlu");
		When.onTheFlows.iCloseMessageBox();
		When.onTheFlows.iEnterSkipReason("Kayıt SAP'de elle girildi").and.iPress("flSkipOk");
		Then.onTheDashboard.iSeeToast("System step skipped");
		Then.onTheFlows.iSeeQueue(["s1:Skipped", "c1:Done"]);
		When.onTheFlows.iPress("flDetailClose");
	});

	opaTest("akış izin listeleri: ad büyük harfe çevrilip eklenir, pasifleştirilir, silinir", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("flowfuncs");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/flowfuncs/);
		Then.onTheFlows.iSeeAllowRows("ffFuncs", "FuncName", ["BAPI_ACC_DOCUMENT_POST", "BAPI_INCOMINGINVOICE_CREATE"]);
		When.onTheFlows.iEnterAllowName("ffFuncName", "  bapi_user_get_detail ").and.iPress("ffFuncAdd");
		Then.onTheDashboard.iSeeToast("Added to allow list: BAPI_USER_GET_DETAIL");
		Then.onTheFlows.iSeeAllowRows("ffFuncs", "FuncName",
			["BAPI_ACC_DOCUMENT_POST", "BAPI_INCOMINGINVOICE_CREATE", "BAPI_USER_GET_DETAIL"]);
		When.onTheFlows.iToggleAllowRow("ffFuncs", "FuncName", "BAPI_USER_GET_DETAIL");
		Then.onTheFlows.iSeeAllowRows("ffFuncs", "FuncName",
			["BAPI_ACC_DOCUMENT_POST", "BAPI_INCOMINGINVOICE_CREATE", "BAPI_USER_GET_DETAIL(-)"]);
		When.onTheFlows.iDeleteAllowRow("ffFuncs", "FuncName", "BAPI_USER_GET_DETAIL");
		When.onTheTasks.iConfirm("Delete");
		Then.onTheFlows.iSeeAllowRows("ffFuncs", "FuncName", ["BAPI_ACC_DOCUMENT_POST", "BAPI_INCOMINGINVOICE_CREATE"]);
		When.onTheFlows.iPress("ffTabActions");
		Then.onTheFlows.iSeeAllowRows("ffActions", "ClassName", ["ZCL_DH_WF_ACT_SAMPLE"]);
		When.onTheShell.iSelectMenu("flows");
		Then.onTheFlows.iSeeTables(6, 16);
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

	opaTest("atama adımı eklenir, satır girilir; kaydedilen grafikte assign", function (Given, When, Then) {
		When.onTheDesigner.iPressPalette("assign");
		Then.onTheDesigner.iSeeStepKind("Assignment");
		When.onTheDesigner.iPress("dsAssignAdd");
		When.onTheDesigner.iEnterAssignLine(0, "TUTAR = 1 + 2");
		When.onTheDesigner.iPress("dsApply");
		When.onTheDesigner.iPress("dsSave");
		Then.onTheDashboard.iSeeToast("Draft saved: v4");
		Then.onTheDesigner.iSeeSavedGraphWith("WF01", 4, ["\"kind\":\"assign\"", "TUTAR = 1 + 2"]);
	});

	opaTest("kod adımı: izin listesindeki sınıf seçilince parametreler ve eşlenmemiş zorunlu girdiler", function (Given, When, Then) {
		When.onTheDesigner.iPressPalette("code");
		Then.onTheDesigner.iSeeStepKind("Code");
		When.onTheDesigner.iEnterValue("dsCodeClass", "ZCL_DH_WF_ACT_SAMPLE");
		Then.onTheDesigner.iSeeText("dsSysMissing", "Required parameter not mapped: A, B");
		When.onTheDesigner.iPress("dsSysAddIn");
		Then.onTheDesigner.iSeeParamChoices("dsSysInParam", ["A", "B"]);
		When.onTheDesigner.iPress("dsDeleteStep");
	});

	opaTest("kod adımı Dene: kaydedip gerçek çağrının sonucunu pencerede gösterir", function (Given, When, Then) {
		When.onTheDesigner.iPressPalette("code");
		When.onTheDesigner.iEnterValue("dsCodeClass", "ZCL_DH_WF_ACT_SAMPLE");
		When.onTheDesigner.iPress("dsSysTry");
		Then.onTheDesigner.iSeeText("tryWarn", "The call is rolled back. Changes of functions that commit internally remain.");
		When.onTheDesigner.iPress("tryRun");
		Then.onTheDesigner.iSeeText("tryStrip", "Call succeeded: ZCL_DH_WF_ACT_SAMPLE");
		Then.onTheDesigner.iSeeTryRow("Output", "SUM", "0");
		When.onTheDesigner.iPress("tryClose");
		When.onTheDesigner.iPress("dsDeleteStep");
	});

	opaTest("yönetim ekranı ilk seferde kabuğun içinde açılır", function (Given, When, Then) {
		When.onTheReview.iOpenHash("DocHub-manage&/admin&/a/ValueList");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/admin&\/a\/ValueList/);
		Then.onTheShell.iSeeTableWithRows("ValueList", 1);
	});

	opaTest("belge listesine (Fiori Elements) dönünce varsayılan süzgeç geri gelir", function (Given, When, Then) {
		When.onTheReview.iOpenHash("DocHub-manage&/docs");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/docs/);
		Then.onTheShell.iSeeStatusFilter("A");
		Then.onTheShell.iSeeTableWithRows("SearchResult", 3);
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
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/explorer\?q=Fatura/);
		Then.onTheContent.iSeeValue("exQ", "Fatura");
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

	var NEXT_IN = "GLN-" + new Date().getFullYear() + "-004531";

	opaTest("gelen-giden evrak: menüden 4 KPI ve 11 gelen evrak", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("evrak");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/registry/);
		Then.onTheShell.iSeeMenuSelected("evrak");
		Then.onTheRegistry.iSeeRegistry(11, 4);
		Then.onTheRegistry.iSeeRowNo(0, "GLN-2026-004530");
	});

	opaTest("evrak seçilince ayrıntı ve zaman çizelgesi; Giden sekmesi 5 satır", function (Given, When, Then) {
		When.onTheRegistry.iPressRow(0);
		Then.onTheRegistry.iSeeText("rgDetNo", "GLN-2026-004530");
		Then.onTheRegistry.iSeeText("rgDetParty", "Toshkent shahar hokimligi");
		Then.onTheRegistry.iSeeTimeline(["done", "done", "current", "todo", "todo"]);
		When.onTheRegistry.iSelectTab("out");
		Then.onTheRegistry.iSeeRegistry(5, 4);
		When.onTheRegistry.iSelectTab("in");
		Then.onTheRegistry.iSeeRegistry(11, 4);
	});

	opaTest("zorunlu alan boşken Kaydet ve havale et alan hatası verir", function (Given, When, Then) {
		When.onTheRegistry.iPress("rgNewIn");
		When.onTheRegistry.iPress("rgSave");
		Then.onTheRegistry.iSeeFieldError("rgParty");
		Then.onTheRegistry.iSeeFieldError("rgSubject");
	});

	opaTest("formla gelen evrak kaydı: numara, havale, barkod etiketi", function (Given, When, Then) {
		When.onTheRegistry.iStubPrintWindow();
		When.onTheRegistry.iEnterText("rgParty", "Navoi Metall");
		When.onTheRegistry.iEnterText("rgSubject", "Teslimat programı");
		When.onTheRegistry.iSelectKey("rgUnit", "00000000-0000-0000-0000-0000000006a0");
		When.onTheRegistry.iPress("rgSave");
		Then.onTheDashboard.iSeeToast(NEXT_IN + " registered and routed to Hukuk");
		Then.onTheRegistry.iSeeRegistry(12, 4);
		Then.onTheRegistry.iSeeRowNo(0, NEXT_IN);
		Then.onTheRegistry.iSeeText("rgDetNo", NEXT_IN);
		Then.onTheRegistry.iSeeLabelPrinted(NEXT_IN);
	});

	opaTest("havale penceresi birimi değiştirir", function (Given, When, Then) {
		When.onTheRegistry.iPress("rgRoute");
		When.onTheRegistry.iSelectKey("rgRouteUnit", "00000000-0000-0000-0000-0000000006a1");
		When.onTheRegistry.iEnterText("rgRouteNote", "Finans görüşü");
		When.onTheRegistry.iPress("rgRouteOk");
		Then.onTheDashboard.iSeeToast("Routed to Merkez / Finans");
		Then.onTheRegistry.iSeeText("rgDetUnit", "Merkez / Finans · Sergey Ivanov");
	});

	opaTest("Cevap yaz giden formunu İlgi dolu açar; Kabinete dosyala; Barkod etiketi", function (Given, When, Then) {
		When.onTheRegistry.iPress("rgReply");
		Then.onTheDashboard.iSeeToast("Outgoing draft opened, reference: " + NEXT_IN);
		Then.onTheRegistry.iSeeText("rgRefNo", NEXT_IN);
		Then.onTheRegistry.iSeeText("rgSubject", "Ynt: Teslimat programı");
		When.onTheRegistry.iPressRow(0);
		When.onTheRegistry.iPress("rgFile");
		When.onTheRegistry.iSelectKey("rgFileFolder", "00000000-0000-0000-0000-00000000f200");
		When.onTheRegistry.iPress("rgFileOk");
		Then.onTheDashboard.iSeeToast("Filed to cabinet: Sözleşmeler / Navoi Metall / Yazışmalar");
		When.onTheRegistry.iStubPrintWindow();
		When.onTheRegistry.iPress("rgLabel");
		Then.onTheRegistry.iSeeLabelPrinted("GLN-2026-00");
	});

	opaTest("giden yazı şablonları: yönetici penceresinde ekle ve sil", function (Given, When, Then) {
		When.onTheRegistry.iPress("rgNewOut");
		Then.onTheRegistry.iSeeTemplateOptions(3);
		When.onTheRegistry.iPress("rgTemplates");
		Then.onTheRegistry.iSeeTemplates(2);
		When.onTheRegistry.iPress("rgTplAdd");
		Then.onTheRegistry.iSeeFieldError("rgTplName");
		When.onTheRegistry.iEnterText("rgTplName", "Teklif yazısı");
		When.onTheRegistry.iEnterText("rgTplDescr", "Fiyat teklifi");
		When.onTheRegistry.iChooseTemplateFile("Teklif.docx");
		When.onTheRegistry.iPress("rgTplAdd");
		Then.onTheDashboard.iSeeToast("Template added: Teklif yazısı");
		Then.onTheRegistry.iSeeTemplates(3);
		When.onTheRegistry.iPressTemplateRowButton("Teklif yazısı", "rgTplDelete");
		When.onTheRegistry.iConfirm("OK");
		Then.onTheDashboard.iSeeToast("Template deleted");
		Then.onTheRegistry.iSeeTemplates(2);
		When.onTheRegistry.iPress("rgTplClose");
		Then.onTheRegistry.iSeeTemplateOptions(3);
	});

	opaTest("şablonla giden evrak kaydedilir; yazı numarayı ve alıcıyı taşır", function (Given, When, Then) {
		When.onTheRegistry.iSpyDocumentPosts();
		When.onTheRegistry.iPress("rgNewOut");
		When.onTheRegistry.iEnterText("rgParty", "Olmaliq KMK");
		When.onTheRegistry.iEnterText("rgSubject", "Sözleşme yenileme");
		When.onTheRegistry.iSelectKey("rgUnit", "00000000-0000-0000-0000-0000000006a0");
		When.onTheRegistry.iSelectKey("rgTpl", "00000000-0000-0000-0000-00000000a001");
		When.onTheRegistry.iPress("rgSave");
		Then.onTheDashboard.iSeeToast("letter created from template");
		Then.onTheRegistry.iSeeLetterUploaded("Olmaliq KMK");
		Then.onTheRegistry.iSeeText("rgDetAtt", "1 files");
	});

	opaTest("kalite paneli: menüden 6 KPI, %91 okuma onayı, benim 1 bekleyen onayım", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("qpanel");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/qpanel/);
		Then.onTheShell.iSeeMenuSelected("qpanel");
		Then.onTheQuality.iSeePanel(6, "91%", 1);
		Then.onTheQuality.iSeeMenuBadge("qpanel", "1");
		Then.onTheQuality.iSeeRows("qpAckStatus", 5);
	});

	opaTest("Okudum, anladım: onay kaydedilir, satır ve menü rozeti kalkar", function (Given, When, Then) {
		When.onTheQuality.iPressRowButton("qpMine", 0, "qpAck");
		When.onTheQuality.iPress("qpAckOk");
		Then.onTheDashboard.iSeeToast("Your acknowledgement was recorded");
		Then.onTheQuality.iSeeRows("qpMine", 0);
		Then.onTheQuality.iSeeMenuBadge("qpanel", "");
	});

	opaTest("takvim satırı kontrollü dokümanı seçili açar", function (Given, When, Then) {
		When.onTheQuality.iPressRow("qpCalendar", 0);
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/qdocs\?id=0{28}8c01/);
		Then.onTheShell.iSeeMenuSelected("qdocs");
		Then.onTheQuality.iSeeText("qdDetCode", "PR-SAT-003");
	});

	opaTest("kontrollü dokümanlar: 8 satır, Yürürlükte 5; PR-KYS-001'in 4 revizyonu ve dağıtım listesi", function (Given, When, Then) {
		Then.onTheQuality.iSeeRows("qdTable", 8);
		When.onTheQuality.iSelectSegment("qdTabs", "eff");
		Then.onTheQuality.iSeeRows("qdTable", 5);
		When.onTheQuality.iSelectSegment("qdTabs", "all");
		When.onTheQuality.iPressCode("PR-KYS-001");
		Then.onTheQuality.iSeeText("qdDetCode", "PR-KYS-001");
		Then.onTheQuality.iSeeRows("qdRevTable", 4);
		When.onTheQuality.iSelectSegment("qdSubTabs", "dist");
		Then.onTheQuality.iSeeRows("qdDistTable", 4);
		When.onTheQuality.iSelectSegment("qdSubTabs", "rev");
	});

	opaTest("TL-URT-014 yürürlüğe alınır: özet zorunlu, Rev.3 ve 36 kişiye okuma onayı", function (Given, When, Then) {
		When.onTheQuality.iPressCode("TL-URT-014");
		When.onTheQuality.iPress("qdRelease");
		When.onTheQuality.iPress("qdRelOk");
		Then.onTheQuality.iSeeFieldError("qdRelSummary");
		When.onTheQuality.iEnterText("qdRelSummary", "Kalıp temizliği adımı eklendi");
		When.onTheQuality.iPress("qdRelOk");
		Then.onTheDashboard.iSeeToast("Released: Rev.3 · read acknowledgement sent to 36 people");
		Then.onTheQuality.iSeeText("qdDetStatus", "Effective");
	});

	opaTest("Revizyon başlat; nedensiz kaldırma alan hatası verir", function (Given, When, Then) {
		When.onTheQuality.iPressCode("PR-KYS-001");
		When.onTheQuality.iPress("qdStartRev");
		Then.onTheDashboard.iSeeToast("Revision started; readers continue to see the effective revision");
		When.onTheQuality.iPressCode("PL-KAL-001");
		When.onTheQuality.iPress("qdWithdraw");
		When.onTheQuality.iPress("qdWdOk");
		Then.onTheQuality.iSeeFieldError("qdWdReason");
		When.onTheQuality.iPress("qdWdCancel");
	});

	opaTest("Yeni kayıt: kodsuz alan hatası, kodlu taslak oluşur", function (Given, When, Then) {
		When.onTheQuality.iPress("qdNew");
		When.onTheQuality.iPress("qdNewOk");
		Then.onTheQuality.iSeeFieldError("qdNewCode");
		When.onTheQuality.iSelectKey("qdNewDoc", "00000000-0000-0000-0000-000000001299");
		When.onTheQuality.iEnterText("qdNewCode", "PR-KYS-002");
		When.onTheQuality.iPress("qdNewOk");
		Then.onTheDashboard.iSeeToast("Controlled document created (draft)");
		Then.onTheQuality.iSeeRows("qdTable", 9);
		Then.onTheQuality.iSeeText("qdDetCode", "PR-KYS-002");
	});

	var NEXT_CR = "DDT-" + new Date().getFullYear() + "-0010";

	opaTest("değişiklik talepleri: 4 KPI, 5 talep, DDT-2026-0009 seçili; notsuz Reddet uyarır, Kabul et revizyona alır", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("qcr");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/qcr/);
		Then.onTheShell.iSeeMenuSelected("qcr");
		Then.onTheQuality.iSeeKpis("qcKpi", 4, { "New": "2" });
		Then.onTheQuality.iSeeRows("qcTable", 5);
		Then.onTheQuality.iSeeText("qcDetNo", "DDT-2026-0009");
		When.onTheQuality.iPress("qcReject");
		Then.onTheDashboard.iSeeToast("Write a note to reject");
		When.onTheQuality.iPress("qcAccept");
		Then.onTheDashboard.iSeeToast("Accepted: PR-SAT-003 moved to revision");
		Then.onTheQuality.iSeeText("qcDetStatus", "Accepted");
	});

	opaTest("panelden Değişiklik talebi aç: pencere açılır, talep oluşur", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("qpanel");
		When.onTheQuality.iPress("qpNewCr");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/qcr\?new=1/);
		Then.onTheQuality.iSeeDialogOpen("qcNewOk");
		When.onTheQuality.iPress("qcNewOk");
		Then.onTheQuality.iSeeFieldError("qcNewText");
		When.onTheQuality.iSelectKey("qcNewDoc", "00000000-0000-0000-0000-000000008c03");
		When.onTheQuality.iSelectKey("qcNewReason", "I");
		When.onTheQuality.iEnterText("qcNewText", "Forma kök neden analizi alanı eklensin");
		When.onTheQuality.iPress("qcNewOk");
		Then.onTheDashboard.iSeeToast("Change request " + NEXT_CR + " raised · owning unit manager notified");
		Then.onTheQuality.iSeeRows("qcTable", 6);
		Then.onTheQuality.iSeeText("qcDetNo", NEXT_CR);
	});

	opaTest("okuma onayları: 3 grafik, 10 satır, Excel'e aktar", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("qack");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/qack/);
		Then.onTheQuality.iSeeCharts(["qaChSt", "qaChDoc", "qaChMonth"]);
		Then.onTheQuality.iSeeRows("qaTable", 10);
		When.onTheQuality.iStubSpreadsheet();
		When.onTheQuality.iPress("qaExcel");
		Then.onTheQuality.iSeeSpreadsheetBuilt(10);
	});

	opaTest("organizasyon: ağaç, sektör ayrıntısı ve kişileri", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("org");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/org/);
		Then.onTheAuth.iSeeTreeNodes(19);
		When.onTheAuth.iSelectOrgNode("EN");
		Then.onTheAuth.iSeeDetail("Type", "Sector");
		Then.onTheAuth.iSeeRows("orgUsers", 3);
	});

	opaTest("organizasyon: birim ekle ağaca yeni düğüm ekler", function (Given, When, Then) {
		When.onTheAuth.iPress("orgAdd");
		When.onTheAuth.iEnterText("orgNewCode", "EN-QA");
		When.onTheAuth.iEnterText("orgNewName", "Quality assurance");
		When.onTheAuth.iPress("orgNewSave");
		Then.onTheAuth.iSeeTreeNodes(20);
		Then.onTheDashboard.iSeeToast("Unit added: Quality assurance");
	});

	opaTest("kullanıcılar: rol atamaları ve rol ata", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("users");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/users/);
		Then.onTheAuth.iSeeRows("usTable", 12);
		When.onTheAuth.iSelectUser("ARAKHIMOVA");
		Then.onTheAuth.iSeeRows("usAssigns", 2);
		When.onTheAuth.iPress("usAssign");
		When.onTheAuth.iSelectKey("usAsRole", "00000000-0000-0000-0000-0000000000b6");
		When.onTheAuth.iSelectKey("usAsScope", "A");
		When.onTheAuth.iPress("usAsSave");
		Then.onTheAuth.iSeeRows("usAssigns", 3);
	});

	opaTest("kullanıcılar: kilitle nedensiz olmaz, kilidi aç", function (Given, When, Then) {
		When.onTheAuth.iPress("usLock");
		When.onTheAuth.iPress("usLkSave");
		Then.onTheAuth.iSeeFieldError("usLkReason");
		When.onTheAuth.iEnterText("usLkReason", "Annual leave");
		When.onTheAuth.iPress("usLkSave");
		Then.onTheAuth.iSeeText("usStatus", "Locked");
		When.onTheAuth.iPress("usUnlock");
		Then.onTheAuth.iSeeText("usStatus", "Active");
	});

	opaTest("kullanıcılar: etkin yetkilerini gör", function (Given, When, Then) {
		When.onTheAuth.iPress("usEffective");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/effective\?user=ARAKHIMOVA/);
	});

	opaTest("yetki analizi: kaynak roller ve belge ile test", function (Given, When, Then) {
		Then.onTheAuth.iSeeRowValue("efMatrix", "Doctype", "ZFI_INV", "DW", "✓");
		When.onTheAuth.iPressCell("efMatrix", "Doctype", "ZFI_INV", "efDW");
		Then.onTheAuth.iSeeText("efVerdict", "Permitted");
		Then.onTheAuth.iSeeRows("efSources", 2);
		When.onTheAuth.iEnterText("efDoc", "Fatura 2026-001");
		When.onTheAuth.iPress("efTest");
		Then.onTheAuth.iSeeText("efVerdictDoc", "Can view");
		When.onTheAuth.iEnterText("efDoc", "XYZ");
		When.onTheAuth.iPress("efTest");
		Then.onTheAuth.iSeeText("efResultText", "Document not found.");
	});

	opaTest("yetki analizi belge detayından ?doc= ile açılır ve testi çalıştırır", function (Given, When, Then) {
		When.onTheReports.iOpenHash("#DocHub-manage&/effective?doc=00000000-0000-0000-0000-0000000000d1");
		Then.onTheAuth.iSeeText("efVerdictDoc", "Can view");
	});

	opaTest("yetki analizi: kilitli kullanıcıda izin reddedilir", function (Given, When, Then) {
		When.onTheAuth.iSelectKey("efUser", "SALIYEV");
		Then.onTheAuth.iSeeRowValue("efMatrix", "Doctype", "ZFI_INV", "RD", "✕");
		When.onTheAuth.iPressCell("efMatrix", "Doctype", "ZFI_INV", "efRD");
		Then.onTheAuth.iSeeText("efVerdict", "Denied");
	});

	opaTest("roller: izin matrisi, kaydet ve alan kısıtları", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("roles");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/roles/);
		When.onTheAuth.iPressRow("rlList", "Code", "R04");
		Then.onTheAuth.iSeeRowFlags("rlMatrix", "Doctype", "ZFI_INV", ["RD", "DW", "UP", "CH", "PR", "WF"],
			["RD", "DW", "UP", "CH", "DL", "PR", "SH", "WF", "SG"]);
		When.onTheAuth.iPressCell("rlMatrix", "Doctype", "ZDM_DRW", "rlMxWF");
		When.onTheAuth.iPress("rlSave");
		Then.onTheDashboard.iSeeToast("Role saved, change written to the audit log");
		When.onTheAuth.iSelectTab("rlTabs", "fields");
		Then.onTheAuth.iSeeRows("rlRules", 4);
		When.onTheAuth.iSelectTab("rlTabs", "users");
		Then.onTheAuth.iSeeRows("rlUsers", 6);
	});

	opaTest("belge sayfasından Karşılaştır: cmp=4 önceki sürümle karşılaştırmayı açar", function (Given, When, Then) {
		When.onTheReview.iOpenHash("DocHub-manage&/review?d=00000000-0000-0000-0000-0000000000d5&cmp=4");
		Then.onTheReview.iSeeDiffInsert("45 (kırk beş)");
		When.onTheReview.iPress("rvDiffClose");
		Then.iTeardownMyApp();
	});
});
