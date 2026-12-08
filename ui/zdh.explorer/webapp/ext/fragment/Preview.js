sap.ui.define([], function () {
	"use strict";

	/**
	 * Önizleme adresi: güncel sürümün içeriği (Download=false → PREV günlüğü).
	 * MIME türü verilmez; zdh.lib.DocPreview türü yanıtın Content-Type başlığından seçer.
	 */
	return {
		/**
		 * @param {string} sServiceUrl OData hizmet kökü ("/" ile biter)
		 * @param {string} sDocId belge kimliği
		 * @param {number} iVer güncel sürüm
		 * @returns {string} içerik adresi; veri yoksa boş
		 */
		src: function (sServiceUrl, sDocId, iVer) {
			if (!sDocId || !iVer) {
				return "";
			}
			return sServiceUrl + "VersionContent(DocId=" + sDocId + ",VerNo=" + iVer + ",Download=false)/Content";
		}
	};
});
