sap.ui.define(["zdh/upload/model/DocService"], function (DocService) {
	"use strict";

	function baseName(sName) {
		var i = sName.lastIndexOf(".");
		return i > 0 ? sName.slice(0, i) : sName;
	}

	/**
	 * Tek dosyanın yükleme akışı: SHA-256 → checkDuplicate → (isabet varsa) kullanıcı kararı → derin oluşturma.
	 */
	return {
		/**
		 * @param {{name: string, type: string, file: Blob}} oFile Uploader'dan gelen dosya
		 * @param {{docType: string, title: string, orgId: string, folderId: string, index: object[], dupJson: string}} oForm form
		 * @param {{service: object, askDuplicate: function(object[], string): Promise<{proceed: boolean, reason: string}>}} oDeps bağımlılıklar
		 * @returns {Promise<{docId: string}|{skipped: true}>} sonuç; sunucu hatası reddedilir
		 */
		uploadOne: function (oFile, oForm, oDeps) {
			var sReason = "";
			return DocService.sha256(oFile.file).then(function (sSha) {
				return oDeps.service.checkDuplicate(oForm.docType, sSha, oForm.dupJson);
			}).then(function (aHits) {
				return aHits.length ? oDeps.askDuplicate(aHits, oFile.name) : { proceed: true, reason: "" };
			}).then(function (oDecision) {
				if (!oDecision.proceed) {
					return { skipped: true };
				}
				sReason = oDecision.reason;
				return DocService.base64(oFile.file).then(function (sContent) {
					var oPayload = {
						Doctype: oForm.docType,
						Title: oForm.title || baseName(oFile.name)
					};
					if (oForm.orgId) {
						oPayload.OrgId = oForm.orgId;
					}
					oPayload._Versions = [{
						VerNo: 1,
						FileName: oFile.name,
						Mime: oFile.type || "application/octet-stream",
						Content: sContent,
						DupReason: sReason
					}];
					oPayload._Index = oForm.index;
					oPayload._Folders = oForm.folderId ? [{ FolderId: oForm.folderId }] : [];
					return oDeps.service.createDocument(oPayload).then(function (oDoc) {
						return { docId: oDoc.DocId };
					});
				});
			});
		}
	};
});
