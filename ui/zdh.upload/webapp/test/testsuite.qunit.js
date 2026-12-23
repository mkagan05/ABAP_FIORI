sap.ui.define(function () {
	"use strict";
	return {
		name: "zdh.upload",
		defaults: {
			qunit: { version: 2 },
			sinon: false,
			ui5: { libs: "sap.m,zdh.lib", theme: "sap_horizon", language: "en" },
			loader: { paths: { "zdh/upload": "../../../" } },
			page: "test-resources/zdh/upload/Test.qunit.html?testsuite={suite}&test={name}",
			autostart: true
		},
		tests: {
			"unit/IndexForm": { title: "İndeks formu" },
			"unit/DupDialog": { title: "Mükerrer iletişim kutusu" },
			"unit/UploadRunner": { title: "Dosya başına yükleme" },
			"unit/DocService": { title: "OData çağrıları" },
			"unit/UploadFlow": { title: "Tek dosya akışı" },
			"unit/UploadSteps": { title: "Adım göstergesi" },
			"unit/CsvImport": { title: "CSV toplu içe aktarma" },
			"unit/MailQueue": { title: "E-posta kutusu" }
		}
	};
});
