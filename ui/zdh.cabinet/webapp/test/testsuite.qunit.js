sap.ui.define(function () {
	"use strict";
	return {
		name: "zdh.cabinet",
		defaults: {
			qunit: { version: 2 },
			sinon: false,
			ui5: { libs: "sap.m,zdh.lib", theme: "sap_horizon", language: "en" },
			loader: { paths: { "zdh/cabinet": "../../../" } },
			page: "test-resources/zdh/cabinet/Test.qunit.html?testsuite={suite}&test={name}",
			autostart: true
		},
		tests: {
			"unit/FolderTree": { title: "Klasör ağacı" },
			"unit/Treemap": { title: "Doluluk haritası" },
			"unit/FolderActions": { title: "Klasör işlemleri" }
		}
	};
});
