sap.ui.define(function () {
	"use strict";
	return {
		name: "zdh.explorer OPA",
		defaults: {
			qunit: { version: 2 },
			sinon: false,
			ui5: { libs: "sap.m,sap.fe.templates,zdh.lib", theme: "sap_horizon", language: "en" },
			loader: { paths: { "zdh/explorer": "../../../" } },
			page: "test-resources/zdh/explorer/Test.qunit.html?testsuite={suite}&test={name}",
			autostart: true
		},
		tests: {
			"unit/NewVersionFlow": { title: "Yeni sürüm akışı" },
			"unit/StatusFilter": { title: "Çöp kutusu süzgeci" },
			"unit/StartFlow": { title: "Belgeden akış başlatma" },
			"unit/CheckOutMock": { title: "Teslim al sahte servis" },
			"unit/CollabMock": { title: "Belge inceleme sahte servisi" },
			"unit/DocCollab": { title: "Belge işbirliği yardımcıları" },
			"unit/CollabPost": { title: "Belge sayfası kayıt ekleme" },
			"unit/DocChips": { title: "Belge çipleri biçimlendiricileri" },
			"unit/FacetFilters": { title: "Sayaç paneli süzgeçleri" },
			"unit/DocMarkup": { title: "İşaretleme ve tarayıcıda düzenleme yardımcıları" },
			"integration/opaTests": { title: "Belge gezgini OPA", timeout: 240 }
		}
	};
});
