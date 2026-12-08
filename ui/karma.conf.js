// QUnit testleri headless Chromium'da UI5 araçlarıyla (karma-ui5) çalışır.
module.exports = function (config) {
	"use strict";
	process.env.CHROME_BIN = process.env.CHROME_BIN || "/opt/pw-browsers/chromium";
	config.set({
		basePath: "zdh.lib",
		frameworks: ["ui5"],
		ui5: {
			configPath: "ui5.yaml",
			testpage: "test/zdh/lib/qunit/testsuite.qunit.html"
		},
		browsers: ["ChromeHeadlessCI"],
		customLaunchers: {
			ChromeHeadlessCI: { base: "ChromeHeadless", flags: ["--no-sandbox"] }
		},
		reporters: ["progress"],
		browserNoActivityTimeout: 120000,
		singleRun: true
	});
};
