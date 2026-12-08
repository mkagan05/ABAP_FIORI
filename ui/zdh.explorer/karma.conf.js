// OPA5 testleri: Fiori Elements V4 + sahte OData V4 sunucusu (fe-mockserver), headless Chromium.
module.exports = function (config) {
	"use strict";
	process.env.CHROME_BIN = process.env.CHROME_BIN || "/opt/pw-browsers/chromium";
	config.set({
		basePath: ".",
		frameworks: ["ui5"],
		ui5: {
			configPath: "ui5.yaml"
		},
		browsers: ["ChromeHeadlessCI"],
		customLaunchers: {
			ChromeHeadlessCI: { base: "ChromeHeadless", flags: ["--no-sandbox", "--window-size=1440,1000"] }
		},
		reporters: ["progress"],
		// SAPUI5 kaynakları önbelleksiz, tek tek yüklenir: nesne sayfası ilk açılışta ana iş parçacığını ~30 sn meşgul eder.
		browserNoActivityTimeout: 300000,
		browserDisconnectTimeout: 180000,
		browserDisconnectTolerance: 1,
		pingTimeout: 180000,
		captureTimeout: 120000,
		singleRun: true
	});
};
