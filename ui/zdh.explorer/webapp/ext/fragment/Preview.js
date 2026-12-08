sap.ui.define([], function () {
	"use strict";

	/**
	 * Önizleme bölümünün biçimlendiricisi: güncel sürümün içerik adresi (Download=false → PREV günlüğü).
	 * MIME türü verilmez; zdh.lib.DocPreview türü yanıtın Content-Type başlığından seçer.
	 */
	return {
		/**
		 * @this sap.ui.core.Control
		 * @param {string} sDocId belge kimliği
		 * @param {number} iVer güncel sürüm
		 * @returns {string} içerik adresi; veri yoksa boş
		 */
		src: function (sDocId, iVer) {
			var oModel = this.getModel();
			if (!sDocId || !iVer || !oModel) {
				return "";
			}
			return oModel.getServiceUrl() + "VersionContent(DocId=" + sDocId + ",VerNo=" + iVer + ",Download=false)/Content";
		}
	};
});
