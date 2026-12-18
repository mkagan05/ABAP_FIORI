sap.ui.define(function () {
	"use strict";
	return {
		name: "zdh.admin OPA",
		defaults: {
			qunit: { version: 2 },
			sinon: false,
			ui5: { libs: "sap.m,sap.fe.templates,zdh.lib", theme: "sap_horizon", language: "en" },
			loader: { paths: { "zdh/admin": "../../../" } },
			page: "test-resources/zdh/admin/Test.qunit.html?testsuite={suite}&test={name}",
			autostart: true
		},
		tests: {
			"integration/opaTests": { title: "Yönetim OPA", timeout: 240 }
		}
	};
});
