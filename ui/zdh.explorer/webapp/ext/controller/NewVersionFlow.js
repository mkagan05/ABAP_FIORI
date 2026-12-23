sap.ui.define([], function () {
	"use strict";

	var ACTION = "com.sap.gateway.srvd.zui_dh_main.v0001.uploadNewVersion";
	var REASON_REQUIRED = "ZDH/033";

	/**
	 * Belgeye yeni sürüm yükleme akışı (arayüzden bağımsız).
	 * İçerik Edm.Binary (base64) olarak bağlı eyleme gider; sunucu uzantıyı, boyutu ve mükerreri denetler.
	 * Sunucu mükerrer gerekçesi isterse (ZDH/033) kullanıcıya sorulur ve gerekçeyle bir kez daha denenir.
	 */
	return {
		/**
		 * @param {File} oFile seçilen dosya
		 * @param {string} sDocId belge kimliği (GUID)
		 * @param {{http: {post: function}, base64: function(Blob): Promise<string>,
		 *          askReason: function(): Promise<string|null>}} oDeps bağımlılıklar
		 * @returns {Promise<{status: string}>} "ok" ya da "cancelled"
		 */
		run: function (oFile, sDocId, oDeps) {
			var sPath = "Document(DocId=" + sDocId + ")/" + ACTION;
			return oDeps.base64(oFile).then(function (sContent) {
				var post = function (sReason) {
					return oDeps.http.post(sPath, {
						FileName: oFile.name,
						Mime: oFile.type || "application/octet-stream",
						Content: sContent,
						DupReason: sReason
					});
				};
				return post("").catch(function (oError) {
					if (!oError || oError.code !== REASON_REQUIRED) {
						throw oError;
					}
					return oDeps.askReason().then(function (sReason) {
						return sReason ? post(sReason) : null;
					});
				}).then(function (oResult) {
					return { status: oResult === null ? "cancelled" : "ok" };
				});
			});
		}
	};
});
