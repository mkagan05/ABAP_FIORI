sap.ui.define(["sap/ui/base/Object", "zdh/lib/ODataHttp"], function (BaseObject, ODataHttp) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001";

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
		 */
		constructor: function (sServiceUrl, fnFetch) {
			BaseObject.call(this);
			this._oHttp = new ODataHttp(sServiceUrl, fnFetch);
		},

		/** @returns {Promise<object[]>} ZA_DH_DupHit satırları */
		checkDuplicate: function (sDocType, sSha256, sIndexJson) {
			return this._oHttp.get("Document/" + NS + ".checkDuplicate(DocType=@d,Sha256=@s,IndexJson=@i)?@d=" +
				ODataHttp.literal(sDocType) + "&@s=" + ODataHttp.literal(sSha256) + "&@i=" + ODataHttp.literal(sIndexJson))
				.then(function (oBody) {
					return oBody.value || [];
				});
		},

		/** @returns {Promise<object>} oluşturulan belge (DocId) */
		createDocument: function (oPayload) {
			return this._oHttp.post("Document", oPayload);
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
	DocService.base64 = function (oBlob) {
		return readBytes(oBlob).then(function (oBuffer) {
			var aBytes = new Uint8Array(oBuffer);
			var sBinary = "";
			for (var i = 0; i < aBytes.length; i += 0x8000) {
				sBinary += String.fromCharCode.apply(null, aBytes.subarray(i, i + 0x8000));
			}
			return window.btoa(sBinary);
		});
	};

	return DocService;
});
