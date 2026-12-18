// Birim testleri (QUnit): headless Chromium.
module.exports = function (config) {
	"use strict";
	process.env.CHROME_BIN = process.env.CHROME_BIN || "/opt/pw-browsers/chromium";
	config.set({
		basePath: ".",
		frameworks: ["ui5"],
		ui5: { configPath: "ui5.yaml" },
		browsers: ["ChromeHeadlessCI"],
		customLaunchers: {
			ChromeHeadlessCI: { base: "ChromeHeadless", flags: ["--no-sandbox"] }
		},
		reporters: ["progress"],
		browserNoActivityTimeout: 120000,
		singleRun: true
	});
};
