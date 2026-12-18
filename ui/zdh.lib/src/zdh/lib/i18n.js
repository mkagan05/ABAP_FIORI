sap.ui.define(["sap/ui/core/Core"], function (Core) {
	"use strict";

	/**
	 * Kütüphane metinlerine erişim.
	 * @namespace zdh.lib.i18n
	 * @private
	 */
	return {
		/**
		 * @param {string} sKey metin anahtarı
		 * @param {any[]} [aArgs] yer tutucu değerleri
		 * @returns {string} çevrilmiş metin
		 */
		getText: function (sKey, aArgs) {
			// ui5lint-disable-next-line no-deprecated-api -- hedef sürüm 1.108: Lib.getResourceBundleFor 1.118'de geldi
			return Core.getLibraryResourceBundle("zdh.lib").getText(sKey, aArgs);
		},

		/**
		 * Geçerli UI5 dili (ör. "tr", "en-US").
		 * @returns {string} dil etiketi
		 */
		language: function () {
			// ui5lint-disable-next-line no-deprecated-api -- hedef sürüm 1.108: Localization 1.120'de geldi
			return Core.getConfiguration().getLanguage();
		}
	};
});
