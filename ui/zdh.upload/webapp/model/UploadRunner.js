sap.ui.define([], function () {
	"use strict";

	/**
	 * Dosyaları sırayla yükler; bir dosyanın hatası diğerlerini durdurmaz.
	 * fnOne(oFile) → Promise<{docId}|{skipped: true}>; reddedilirse sonuç "error".
	 */
	return {
		/**
		 * @param {{name: string}[]} aFiles dosyalar
		 * @param {function(object): Promise<object>} fnOne tek dosya yükleyici
		 * @returns {Promise<{name: string, status: string, docId: string, message: string}[]>} dosya başına sonuç
		 */
		run: function (aFiles, fnOne) {
			var aResults = [];
			return aFiles.reduce(function (oChain, oFile) {
				return oChain.then(function () {
					return new Promise(function (resolve) {
						resolve(fnOne(oFile));
					}).then(function (oOut) {
						aResults.push(oOut && oOut.skipped
							? { name: oFile.name, status: "skipped", docId: "", message: "" }
							: { name: oFile.name, status: "ok", docId: (oOut && oOut.docId) || "", message: "" });
					}, function (oError) {
						aResults.push({ name: oFile.name, status: "error", docId: "", message: (oError && oError.message) || String(oError) });
					});
				});
			}, Promise.resolve()).then(function () {
				return aResults;
			});
		}
	};
});
