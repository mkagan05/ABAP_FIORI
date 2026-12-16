sap.ui.define(["zdh/upload/model/DocService"], function (DocService) {
	"use strict";

	function baseName(sName) {
		var i = sName.lastIndexOf(".");
		return i > 0 ? sName.slice(0, i) : sName;
	}

	/**
	 * Tek dosyanın yükleme akışı: SHA-256 → checkDuplicate → (isabet varsa) kullanıcı kararı → createWithFile eylemi.
	 */
	return {
		/**
		 * Yüklemeden sonra elle başlatılacak akış (WF_START = 'M'); 'A' türünde sunucu kendisi başlatır, taslakta hiç başlamaz.
		 * @param {{WfId?: string, WfStart?: string}} oType belge türünün güncel satırı
		 * @param {boolean} bStart "akışı başlat" kutusu
		 * @param {boolean} bDraft taslak kaydı
		 * @returns {string} akış kimliği ya da boş
		 */
		flowToStart: function (oType, bStart, bDraft) {
			var o = oType || {};
			return !bDraft && bStart && o.WfId && o.WfStart !== "A" ? o.WfId : "";
		},

		/**
		 * Başarılı yüklemeden sonra formda boşaltılacak, belgeye özgü alanlar. Tür, birim, klasör ve gizlilik
		 * sonraki belge için kalır.
		 * @returns {{title: string, values: object, objKey: string, files: number}} forma yazılacak değerler
		 */
		cleared: function () {
			return { title: "", values: {}, objKey: "", files: 0 };
		},

		/**
		 * @param {{name: string, type: string, file: Blob}} oFile Uploader'dan gelen dosya
		 * @param {{docType: string, title: string, orgId: string, folderId: string, index: object[], dupJson: string,
		 *   confLevel?: number, draft?: boolean, sapObj?: string, objKey?: string}} oForm form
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
						// Title char(120); dosya adı 255 olabilir.
						Title: oForm.title || baseName(oFile.name).slice(0, 120)
					};
					if (oForm.orgId) {
						oPayload.OrgId = oForm.orgId;
					}
					// Gateway V4 (7.57) eylem parametrelerinin hepsini zorunlu sayar (GUID dışında Nullable=false):
					// eksik alan "No value for mandatory parameter" verir. Boş değerler sunucuda varsayılana döner.
					// conf_level NUMC(1): OData'da Edm.String; sayı gönderilirse Gateway 400 döner.
					oPayload.ConfLevel = String(Number(oForm.confLevel) || 0);
					// "Taslak kaydet" (M7d Ruling 2): taslakta akış otomatik başlamaz; "Arşivle" boş gider, sunucu A yapar.
					oPayload.Status = oForm.draft ? "D" : "";
					// Düz eylem gövdesi (createWithFile): OData derin oluşturmayı RAP 7.57 desteklemez. Boş GUID
					// gönderilmez (400 verir); indeks değerleri checkDuplicate ile aynı JSON biçiminde gider.
					oPayload.FileName = oFile.name;
					oPayload.Mime = oFile.type || "application/octet-stream";
					oPayload.Content = sContent;
					oPayload.DupReason = sReason;
					oPayload.IndexJson = JSON.stringify((oForm.index || []).map(function (o) {
						return { field: o.Fieldname, value: o.ValueC };
					}));
					if (oForm.folderId) {
						oPayload.FolderId = oForm.folderId;
					}
					var sKey = String(oForm.objKey || "").trim();
					var bObj = Boolean(oForm.sapObj && sKey);
					oPayload.BoType = bObj ? oForm.sapObj : "";
					oPayload.BoKey = bObj ? sKey : "";
					return oDeps.service.createDocument(oPayload).then(function (oDoc) {
						return { docId: oDoc.DocId };
					});
				});
			});
		}
	};
});
