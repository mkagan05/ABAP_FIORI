sap.ui.define(function () {
	"use strict";
	return {
		name: "zdh.main",
		defaults: {
			qunit: { version: 2 },
			sinon: false,
			ui5: { libs: "sap.m,sap.tnt,sap.fe.templates,sap.ui.export,zdh.lib", theme: "sap_horizon", language: "en" },
			loader: { paths: { "zdh/main": "../../../" } },
			page: "test-resources/zdh/main/Test.qunit.html?testsuite={suite}&test={name}",
			autostart: true
		},
		tests: {
			"unit/Menu": { title: "Menü" },
			"unit/AppPaths": { title: "Uygulama yolları" },
			"unit/EntityKey": { title: "OData anahtar yolu" },
			"unit/LanguagePref": { title: "Dil tercihi" },
			"unit/RptMock": { title: "Rapor servisi" },
			"unit/WfMock": { title: "Akış servisi" },
			"unit/CollabMock": { title: "İşbirliği servisi" },
			"unit/TaskModel": { title: "Görev modeli" },
			"unit/FlowsModel": { title: "Akış izleme modeli" },
			"unit/SharesModel": { title: "Paylaşımlar modeli" },
			"unit/FlowGraph": { title: "Akış grafiği" },
			"unit/Expr": { title: "Akış ifade dili (istemci)" },
			"unit/TryResult": { title: "SAP/kod adımı deneme sonucu" },
			"unit/DashModel": { title: "Gösterge paneli modeli" },
			"unit/ReportModel": { title: "Rapor modeli" },
			"unit/ReviewModel": { title: "Belge inceleme modeli" },
			"unit/RegistryModel": { title: "Evrak modeli" },
			"unit/QmMock": { title: "Kalite servisi" },
			"unit/AuthMock": { title: "Yetki servisi" },
			"unit/AuthModel": { title: "Yetki ekran modeli" },
			"unit/QualityModel": { title: "Kalite modeli" },
			"unit/SysModel": { title: "Sistem ekran modeli" },
			"unit/SysMock": { title: "Sistem servisi" },
			"unit/TypeModel": { title: "Belge türü ve şablon ekran modeli" },
			"unit/TypesMock": { title: "Belge türü ve şablon servisi" },
			"unit/DocumentMock": { title: "Belge sahte servisi (createWithFile)" },
			"unit/DraftCreate": { title: "Taslaklı kayıt oluşturma (iki istek)" },
			"unit/ServicePost": { title: "Model hizmetine doğrudan oluşturma" },
			"unit/Once": { title: "Çift gönderim koruması" },
			"unit/I18nFormat": { title: "Çeviri metinleri: yer tutucu biçimleme" },
			"unit/SysScreens": { title: "Sistem ekranları istekleri" },
			"unit/ExplorerModel": { title: "Belge gezgini modeli" },
			"unit/CabinetModel": { title: "Kabinet ekran modeli" },
			"integration/opaTests": { title: "DocHub kabuğu OPA", timeout: 400 },
			"integration/opaSystem": { title: "Sistem ekranları OPA", timeout: 400 },
			"integration/opaTypes": { title: "Belge türleri ve şablonlar OPA", timeout: 400 },
			"integration/opaContent": { title: "Belge gezgini OPA", timeout: 400 }
		}
	};
});
