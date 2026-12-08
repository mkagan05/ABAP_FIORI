sap.ui.define(["./i18n"], function (i18n) {
	"use strict";

	/**
	 * Yükleme öncesi istemci denetimleri. Sunucu aynı kuralları ayrıca uygular (Config / ZDH_CONFIG).
	 * @namespace zdh.lib.uploadRules
	 * @public
	 */
	var uploadRules = {
		/**
		 * "pdf, .TIF,,png" → ["pdf", "tif", "png"]
		 * @param {string|string[]} vList virgüllü liste veya dizi
		 * @returns {string[]} küçük harfli, noktasız uzantılar
		 */
		parseExtensions: function (vList) {
			var aRaw = Array.isArray(vList) ? vList : String(vList || "").split(",");
			return aRaw.map(function (s) {
				return String(s).trim().replace(/^\.+/, "").toLowerCase();
			}).filter(Boolean);
		},

		/**
		 * Dosya adının son uzantısı; ".pdf" veya "README" gibi adlarda boş.
		 * @param {string} sName dosya adı
		 * @returns {string} küçük harfli uzantı
		 */
		extensionOf: function (sName) {
			var s = String(sName || "");
			var i = s.lastIndexOf(".");
			return i > 0 && i < s.length - 1 ? s.slice(i + 1).toLowerCase() : "";
		},

		/**
		 * @param {{name: string, size: number}} oFile dosya
		 * @param {{maxFileSizeMb: number, allowedExtensions: (string|string[])}} mCfg kurallar
		 * @returns {null|{code: string, name: string, ext: string, limitMb: number}} null = kabul
		 */
		check: function (oFile, mCfg) {
			var sExt = uploadRules.extensionOf(oFile.name);
			var aAllowed = uploadRules.parseExtensions(mCfg.allowedExtensions);
			var iMax = Number(mCfg.maxFileSizeMb) * 1024 * 1024;
			var oBase = { name: oFile.name, ext: sExt, limitMb: Number(mCfg.maxFileSizeMb) };
			if (!sExt || aAllowed.indexOf(sExt) < 0) {
				return Object.assign({ code: "EXT" }, oBase);
			}
			if (!oFile.size) {
				return Object.assign({ code: "EMPTY" }, oBase);
			}
			if (iMax > 0 && oFile.size > iMax) {
				return Object.assign({ code: "SIZE" }, oBase);
			}
			return null;
		},

		/**
		 * Red sonucunu kullanıcı diline çevirir.
		 * @param {{code: string, name: string, ext: string, limitMb: number}} oRes check() sonucu
		 * @param {string|string[]} vAllowed izin verilen uzantılar
		 * @returns {string} ileti
		 */
		message: function (oRes, vAllowed) {
			switch (oRes.code) {
				case "EXT":
					return i18n.getText("UPLOAD_EXT", [oRes.ext || "?", uploadRules.parseExtensions(vAllowed).join(", ")]);
				case "SIZE":
					return i18n.getText("UPLOAD_SIZE", [oRes.name, oRes.limitMb]);
				default:
					return i18n.getText("UPLOAD_EMPTY", [oRes.name]);
			}
		},

		/**
		 * Yükleme alanının alt notu: izin verilen uzantılar ve en büyük boyut.
		 * @param {string|string[]} vAllowed izin verilen uzantılar
		 * @param {number} iMaxMb en büyük boyut (MB)
		 * @returns {string} not
		 */
		note: function (vAllowed, iMaxMb) {
			var aExt = uploadRules.parseExtensions(vAllowed);
			return (aExt.length ? aExt.join(", ") + " · " : "") + "≤ " + iMaxMb + " MB";
		}
	};

	return uploadRules;
});
