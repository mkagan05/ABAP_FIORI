sap.ui.define(["sap/ui/base/Object", "zdh/lib/ODataHttp", "zdh/upload/model/MailQueue"], function (BaseObject, ODataHttp, MailQueue) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001";
	var WF_START = "FlowInstance/com.sap.gateway.srvd.zui_dh_wf.v0001.startFlow";

	function readBytes(oBlob) {
		return oBlob.arrayBuffer ? oBlob.arrayBuffer() : new Response(oBlob).arrayBuffer();
	}

	/**
	 * ZUI_DH_MAIN çağrıları (yükleme için). Derin oluşturma zdh.lib.ODataHttp ile yapılır: UI5 1.108 V4 modeli
	 * ilişkili koleksiyonlarla tek istekte oluşturmayı (deep create) desteklemez.
	 * İçerik Edm.Binary (base64) olarak ilk sürümle birlikte gider; sunucu özeti, uzantıyı ve boyutu kaydetmede denetler.
	 */
	var DocService = BaseObject.extend("zdh.upload.model.DocService", {
		/**
		 * @param {string} sServiceUrl hizmet kökü ("/" ile biter)
		 * @param {function} [fnFetch] test için fetch yerine geçen işlev
		 * @param {string} [sWfUrl] akış hizmeti kökü (ZUI_DH_WF; "Yükledikten sonra akışı başlat")
		 */
		constructor: function (sServiceUrl, fnFetch, sWfUrl) {
			BaseObject.call(this);
			this._oHttp = new ODataHttp(sServiceUrl, fnFetch);
			this._oWf = sWfUrl ? new ODataHttp(sWfUrl, fnFetch) : null;
		},

		/** @returns {Promise<{Fieldname: string, ValueC: string}[]>} "SAP'den doldur" (ZCL_DH_SAP_FILL) değerleri */
		fillFromSap: function (sDocType, sObjKey) {
			return this._oHttp.get("DocType/" + NS + ".fillFromSap(Doctype=@d,ObjKey=@k)?@d=" + ODataHttp.literal(sDocType) +
				"&@k=" + ODataHttp.literal(String(sObjKey || "").trim())).then(function (oBody) {
				return oBody.value || [];
			});
		},

		/** @returns {Promise<Object<string, string>>} akış kimliği → ad (etkin sürüm, yoksa ilk görülen); okunamazsa boş */
		flowNames: function () {
			if (!this._oWf) {
				return Promise.resolve({});
			}
			return this._oWf.get("Flow?$select=FlowId,Ver,Name,Status&$top=500").then(function (oBody) {
				var m = {};
				(oBody.value || []).forEach(function (o) {
					if (!m[o.FlowId] || o.Status === "A") {
						m[o.FlowId] = o.Name || o.FlowId;
					}
				});
				return m;
			}, function () {
				return {};
			});
		},

		/** @returns {Promise} türün akışını belge için başlatır (WF_START = 'M') */
		startFlow: function (sDocId, sFlowId) {
			if (!this._oWf) {
				return Promise.reject(new Error("wf service"));
			}
			return this._oWf.post(WF_START, { DocId: sDocId, FlowId: sFlowId });
		},

		/** @returns {Promise<object[]>} ZA_DH_DupHit satırları */
		checkDuplicate: function (sDocType, sSha256, sIndexJson) {
			return this._oHttp.get("Document/" + NS + ".checkDuplicate(DocType=@d,Sha256=@s,IndexJson=@i)?@d=" +
				ODataHttp.literal(sDocType) + "&@s=" + ODataHttp.literal(sSha256) + "&@i=" + ODataHttp.literal(sIndexJson))
				.then(function (oBody) {
					return oBody.value || [];
				});
		},

		/**
		 * Belge, ilk sürüm, indeks, klasör ve nesne bağı tek eylemde (statik fabrika eylemi createWithFile).
		 * @param {object} oPayload ZA_DH_NewDoc alanları
		 * @returns {Promise<object>} oluşturulan belge (DocId)
		 */
		createDocument: function (oPayload) {
			return this._oHttp.post("Document/" + NS + ".createWithFile", oPayload);
		},

		/** @returns {Promise<object[]>} E-posta kutusu (ZC_DH_MailInbox): işlenmemiş postalar, yeniden eskiye; görünürlük sunucuda */
		mailInbox: function () {
			return this._oHttp.get("MailInbox?$select=MailId,FromAddr,Subject,ReceivedAt,Doctype,OrgId,FolderId,AttCount" +
				"&$filter=" + encodeURIComponent("Status eq 'N'") + "&$orderby=" + encodeURIComponent("ReceivedAt desc") + "&$top=200")
				.then(function (oBody) {
					return oBody.value || [];
				});
		},

		/** @returns {Promise<File[]>} postanın ekleri, yükleyiciye eklenecek dosyalar */
		mailAttachments: function (sMailId) {
			return this._oHttp.get("MailInbox(" + sMailId + ")/_Attachments?$select=AttNo,FileName,Mime,Content&$orderby=AttNo")
				.then(function (oBody) {
					return MailQueue.toFiles(oBody.value || []);
				});
		},

		/** @returns {Promise<string>} postanın güncel durumu (N/I/X); okunamazsa "" (başkası işlemiş ya da izin yok) */
		mailStatus: function (sMailId) {
			return this._oHttp.get("MailInbox(" + sMailId + ")?$select=Status").then(function (oBody) {
				return oBody.Status || "";
			}, function () {
				return "";
			});
		},

		/** @returns {Promise} postayı "içe aktarıldı" yapar; oluşan belgeler virgülle */
		markImported: function (sMailId, aDocIds) {
			return this._oHttp.post("MailInbox(" + sMailId + ")/" + NS + ".markImported", { DocIds: (aDocIds || []).join(",") });
		},

		/** @returns {Promise} postayı yok sayar (kuyruktan düşer) */
		discardMail: function (sMailId) {
			return this._oHttp.post("MailInbox(" + sMailId + ")/" + NS + ".discard", {});
		}
	});

	/** @returns {Promise<string>} içeriğin SHA-256 özeti (küçük harf onaltılık) */
	DocService.sha256 = function (oBlob) {
		return readBytes(oBlob).then(function (oBuffer) {
			return window.crypto.subtle.digest("SHA-256", oBuffer);
		}).then(function (oHash) {
			return Array.prototype.map.call(new Uint8Array(oHash), function (b) {
				return ("0" + b.toString(16)).slice(-2);
			}).join("");
		});
	};

	/** @returns {Promise<string>} içeriğin base64 kodu */
	DocService.base64 = ODataHttp.base64;

	return DocService;
});
