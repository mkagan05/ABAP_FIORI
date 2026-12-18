/* global QUnit */
sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/opaQunit",
	"./pages/Shell",
	"./pages/Dash",
	"./pages/Types"
], function (Opa5, opaTest) {
	"use strict";

	QUnit.config.testTimeout = 300000;
	Opa5.extendConfig({ autoWait: true, timeout: 120 });

	QUnit.module("Belge türleri ve kabinet şablonları (M7c)");

	opaTest("belge türleri: liste, ZFI_INV seçili, 4 KPI ve 9 indeks alanı", function (Given, When, Then) {
		Given.iStartMyAppInAFrame({
			source: sap.ui.require.toUrl("zdh/main/test/flpSandbox.html") + "#DocHub-manage",
			width: 1440,
			height: 1000,
			timeout: 180
		});
		When.onTheShell.iSelectMenu("doctypes");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/doctypes/);
		Then.onTheShell.iSeeMenuSelected("doctypes");
		Then.onTheTypes.iSeeItems("dtList", 11);
		Then.onTheTypes.iSeeSelected("dtList", "Doctype", "ZFI_INV");
		Then.onTheTypes.iSeeKpis("dtKpi", { "Document": "402,100", "Index field": "9", "Missing index": "512",
			"Retention": "10 years" });
		Then.onTheTypes.iSeeItems("dtFields", 9);
	});

	opaTest("başka tür seçilince alanları gelir", function (Given, When, Then) {
		When.onTheTypes.iPressItem("dtList", "Doctype", "ZEV_IN");
		Then.onTheTypes.iSeeItems("dtFields", 6);
		When.onTheTypes.iSelectTab("dtTabs", "gen");
		Then.onTheTypes.iSeeValue("dtCodeIn", "ZEV_IN");
		When.onTheTypes.iSelectTab("dtTabs", "fields");
	});

	opaTest("SAP'den alan öner 3 satır ekler; alan ekle penceresi satır ekler", function (Given, When, Then) {
		When.onTheTypes.iPressItem("dtList", "Doctype", "ZFI_INV");
		Then.onTheTypes.iSeeItems("dtFields", 9);
		When.onTheTypes.iPress("dtSuggest");
		Then.onTheDashboard.iSeeToast("3 suggestions from the fields of SAP object BKPF");
		Then.onTheTypes.iSeeItems("dtFields", 12);
		When.onTheTypes.iPress("dtAddField");
		When.onTheTypes.iEnterText("dtNfName", "Internal note");
		When.onTheTypes.iEnterText("dtNfTech", "zz_note");
		When.onTheTypes.iEnterText("dtNfLen", "10");
		When.onTheTypes.iPress("dtNfSave");
		Then.onTheDashboard.iSeeToast("New field added");
		Then.onTheTypes.iSeeItems("dtFields", 13);
	});

	opaTest("indeksleri yeniden oluştur iş planlandığını bildirir", function (Given, When, Then) {
		When.onTheTypes.iPress("dtRebuild");
		Then.onTheDashboard.iSeeToast("Index rebuild job scheduled: tonight 01:00");
	});

	opaTest("doctype_save_error_keeps_values: kayıt hatası iletisi, sunucudaki eski değer kalır", function (Given, When, Then) {
		When.onTheTypes.iPressItem("dtList", "Doctype", "ZMM_PO");
		Then.onTheTypes.iSeeItems("dtFields", 4);
		When.onTheTypes.iSelectTab("dtTabs", "ret");
		When.onTheTypes.iEnterText("dtLegalIn", "HATA");
		When.onTheTypes.iPress("dtSave");
		Then.onTheTypes.iSeeErrorBox("Yasal dayanak kaydedilemedi");
		When.onTheTypes.iConfirm("Close");
		When.onTheShell.iSelectMenu("roles");
		When.onTheShell.iSelectMenu("doctypes");
		When.onTheTypes.iPressItem("dtList", "Doctype", "ZMM_PO");
		When.onTheTypes.iSelectTab("dtTabs", "ret");
		Then.onTheTypes.iSeeValue("dtLegalIn", "");
		Then.onTheTypes.iSeeValue("dtRetYears", "7");
	});

	opaTest("saklama 15 yıl kaydedilir; taslak atıldığı için ikinci kayıt da çalışır", function (Given, When, Then) {
		When.onTheTypes.iSelectKey("dtRetYears", "15");
		When.onTheTypes.iPress("dtSave");
		Then.onTheDashboard.iSeeToast("Document type saved");
		Then.onTheTypes.iSeeKpis("dtKpi", { "Document": "211,400", "Index field": "4", "Missing index": "288",
			"Retention": "15 years" });
		Then.onTheTypes.iSeeValue("dtRetYears", "15");
	});

	opaTest("yeni belge türü listeye eklenir ve seçilir", function (Given, When, Then) {
		When.onTheTypes.iPress("dtNew");
		When.onTheTypes.iEnterText("dtNtCode", "zqa_test");
		When.onTheTypes.iEnterText("dtNtName", "Quality record");
		When.onTheTypes.iSelectKey("dtNtRepo", "Z1");
		When.onTheTypes.iPress("dtNtSave");
		Then.onTheDashboard.iSeeToast("Document type created: Quality record");
		Then.onTheTypes.iSeeItems("dtList", 12);
		Then.onTheTypes.iSeeSelected("dtList", "Doctype", "ZQA_TEST");
		Then.onTheTypes.iSeeSelected("dtList", "Active", true);
	});

	opaTest("seçim listeleri FE yönetim sayfasını açar, menü belge türlerinde kalır", function (Given, When, Then) {
		When.onTheTypes.iPress("dtLists");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/admin&\/a\/ValueList/);
		Then.onTheShell.iSeeMenuSelected("doctypes");
	});

	opaTest("kabinet şablonları: 4 şablon, K1 1.284 klasör, zincir 3 düzey", function (Given, When, Then) {
		When.onTheShell.iSelectMenu("cabtpl");
		Then.onTheShell.iSeeHash(/#DocHub-manage&\/cabtpl/);
		Then.onTheShell.iSeeMenuSelected("cabtpl");
		Then.onTheTypes.iSeeItems("ctList", 4);
		Then.onTheTypes.iSeeSelected("ctList", "Code", "K1");
		Then.onTheTypes.iSeeText("ctFolders", "1,284 folders");
		Then.onTheTypes.iSeeItems("ctChain", 3);
		Then.onTheTypes.iSeeSelected("ctChain", "Seq", 1);
		Then.onTheTypes.iSeeItemText("ctPreview", "Namuna Enerji (2000)");
	});

	opaTest("düzey 3 seçilince 5 alt klasör ve önizlemede alt klasörler", function (Given, When, Then) {
		When.onTheTypes.iPressItem("ctChain", "Seq", 3);
		Then.onTheTypes.iSeeValue("ctLvlName", "Sözleşme");
		Then.onTheTypes.iSeeItems("ctSubs", 5);
		Then.onTheTypes.iSeeItems("ctPreview", 9);
		Then.onTheTypes.iSeeItemText("ctPreview", "Faturalar");
	});

	opaTest("doğrula: sorun yok; bilinmeyen yer tutucu sorun listesi verir", function (Given, When, Then) {
		When.onTheTypes.iPress("ctValidate");
		Then.onTheDashboard.iSeeToast("Validation: no issues");
		When.onTheTypes.iEnterText("ctPattern", "{Sözleşme no} · {Yok}");
		When.onTheTypes.iPress("ctValidate");
		Then.onTheTypes.iSeeErrorBox("{Yok}");
		When.onTheTypes.iConfirm("Close");
	});

	opaTest("kalıp düzeltilince yayınlanır", function (Given, When, Then) {
		When.onTheTypes.iEnterText("ctPattern", "{Sözleşme no} · {Karşı taraf}");
		When.onTheTypes.iPress("ctPublish");
		Then.onTheDashboard.iSeeToast("Template published. Existing folders are kept; new folders follow the new rule.");
	});

	opaTest("kopyala yeni şablon açar; düzey ekle zinciri uzatır", function (Given, When, Then) {
		When.onTheTypes.iPress("ctCopy");
		Then.onTheDashboard.iSeeToast("Template copied");
		Then.onTheTypes.iSeeItems("ctList", 5);
		Then.onTheTypes.iSeeSelected("ctList", "Code", "K1_K");
		When.onTheTypes.iPress("ctAddLevel");
		Then.onTheDashboard.iSeeToast("New level added");
		Then.onTheTypes.iSeeItems("ctChain", 4);
		Then.onTheTypes.iSeeSelected("ctChain", "Seq", 4);
		When.onTheTypes.iEnterText("ctLvlName", "Yıl");
		When.onTheTypes.iEnterText("ctPattern", "{Yıl}");
		When.onTheTypes.iEnterText("ctMeta", "Yıl", true);
		Then.onTheDashboard.iSeeToast("Field added");
		When.onTheTypes.iPress("ctAddSub");
		Then.onTheDashboard.iSeeToast("Subfolder added");
		Then.onTheTypes.iSeeItems("ctSubs", 1);
		When.onTheTypes.iPress("ctSave");
		Then.onTheDashboard.iSeeToast("Template saved");
		Then.onTheTypes.iSeeItems("ctChain", 4);
		Then.onTheTypes.iSeeItemText("ctPreview", "2026");
	});

	opaTest("yeni şablon boş şablon oluşturur", function (Given, When, Then) {
		When.onTheTypes.iPress("ctNew");
		Then.onTheDashboard.iSeeToast("Empty template created");
		Then.onTheTypes.iSeeItems("ctList", 6);
		Then.onTheTypes.iSeeItems("ctChain", 0);
		Then.iTeardownMyApp();
	});
});
