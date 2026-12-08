sap.ui.define([
	"sap/ui/core/format/NumberFormat",
	"sap/ui/core/Locale",
	"./i18n"
], function (NumberFormat, Locale, i18n) {
	"use strict";

	var aUnits = ["B", "KB", "MB", "GB", "TB"];

	// Özbekçe için EN sayı biçimleri kullanılır (kapsam kararı).
	function numberLocale(sLang) {
		var s = (sLang || i18n.language() || "en").toLowerCase();
		return new Locale(s.indexOf("uz") === 0 ? "en" : s);
	}

	/**
	 * Ortak biçimlendiriciler.
	 * @namespace zdh.lib.formatter
	 * @public
	 */
	return {
		/**
		 * Bayt sayısını okunur boyuta çevirir: 1288490 → "1,2 MB" (tr), "1.2 MB" (en).
		 * @param {number} iBytes bayt
		 * @param {string} [sLang] dil; verilmezse UI5 dili
		 * @returns {string} biçimlenmiş boyut; geçersiz değerde boş metin
		 */
		fileSize: function (iBytes, sLang) {
			var f = Number(iBytes);
			if (iBytes === null || iBytes === undefined || iBytes === "" || !isFinite(f) || f < 0) {
				return "";
			}
			var i = 0;
			while (f >= 1024 && i < aUnits.length - 1) {
				f = f / 1024;
				i++;
			}
			var oFmt = NumberFormat.getFloatInstance({
				maxFractionDigits: i === 0 ? 0 : 1,
				groupingEnabled: true
			}, numberLocale(sLang));
			return oFmt.format(f) + " " + aUnits[i];
		},

		/**
		 * Belge durum kodunu metne çevirir (A = etkin, T = çöp kutusu).
		 * @param {string} sCode durum kodu
		 * @returns {string} metin; bilinmeyen kod olduğu gibi
		 */
		status: function (sCode) {
			switch (sCode) {
				case "A": return i18n.getText("STATUS_ACTIVE");
				case "T": return i18n.getText("STATUS_TRASH");
				default: return sCode || "";
			}
		},

		/**
		 * MIME türüne uygun SAP simgesi.
		 * @param {string} sMime MIME türü
		 * @returns {string} sap-icon URI
		 */
		mimeIcon: function (sMime) {
			var s = (sMime || "").toLowerCase();
			if (s.indexOf("pdf") >= 0) {
				return "sap-icon://pdf-attachment";
			}
			if (s.indexOf("image/") === 0) {
				return "sap-icon://attachment-photo";
			}
			if (s.indexOf("wordprocessing") >= 0 || s.indexOf("msword") >= 0) {
				return "sap-icon://doc-attachment";
			}
			if (s.indexOf("spreadsheet") >= 0 || s.indexOf("ms-excel") >= 0) {
				return "sap-icon://excel-attachment";
			}
			return "sap-icon://document";
		}
	};
});
