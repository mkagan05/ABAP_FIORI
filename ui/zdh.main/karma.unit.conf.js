// Tek QUnit dosyası (OPA'sız, hızlı): KARMA_TEST=unit/RegistryModel npx karma start karma.unit.conf.js
module.exports = function (config) {
	"use strict";
	require("./karma.conf.js")(config);
	config.set({
		ui5: {
			configPath: "ui5.yaml",
			testpage: "webapp/test/Test.qunit.html?testsuite=test-resources/zdh/main/testsuite.qunit&test=" +
				(process.env.KARMA_TEST || "unit/Menu")
		}
	});
};
