sap.ui.define(["sap/ui/base/Object"], function (BaseObject) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001";

	function literal(s) {
		return encodeURIComponent("'" + String(s).replace(/'/g, "''") + "'");
	}

	function readBytes(oBlob) {
		return oBlob.arrayBuffer ? oBlob.arrayBuffer() : new Response(oBlob).arrayBuffer();
	}

	/**
	 * ZUI_DH_MAIN çağrıları (yükleme için). Derin oluşturma doğrudan HTTP ile yapılır: UI5 1.108 V4 modeli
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
			this._sUrl = sServiceUrl;
			this._fnFetch = fnFetch || window.fetch.bind(window);
			this._pToken = null;
		},

		/** @returns {Promise<object[]>} ZA_DH_DupHit satırları */
		checkDuplicate: function (sDocType, sSha256, sIndexJson) {
			var sUrl = this._sUrl + "Document/" + NS + ".checkDuplicate(DocType=@d,Sha256=@s,IndexJson=@i)?@d=" +
				literal(sDocType) + "&@s=" + literal(sSha256) + "&@i=" + literal(sIndexJson);
			return this._fnFetch(sUrl, { method: "GET", credentials: "same-origin", headers: { Accept: "application/json" } })
				.then(this._json).then(function (oBody) {
					return oBody.value || [];
				});
		},

		/** @returns {Promise<object>} oluşturulan belge (DocId) */
		createDocument: function (oPayload) {
			return this._post("Document", oPayload, true);
		},

		_post: function (sPath, oPayload, bRetry) {
			var that = this;
			return this._token().then(function (sToken) {
				return that._fnFetch(that._sUrl + sPath, {
					method: "POST",
					credentials: "same-origin",
					headers: { "Accept": "application/json", "Content-Type": "application/json", "X-CSRF-Token": sToken },
					body: JSON.stringify(oPayload)
				});
			}).then(function (oResponse) {
				if (bRetry && oResponse.status === 403 && /required/i.test(oResponse.headers.get("x-csrf-token") || "")) {
					that._pToken = null;
					return that._post(sPath, oPayload, false);
				}
				return that._json(oResponse);
			});
		},

		_token: function () {
			if (!this._pToken) {
				this._pToken = this._fnFetch(this._sUrl, {
					method: "GET",
					credentials: "same-origin",
					headers: { "X-CSRF-Token": "Fetch", "Accept": "application/json" }
				}).then(function (oResponse) {
					return oResponse.headers.get("x-csrf-token") || "";
				});
			}
			return this._pToken;
		},

		_json: function (oResponse) {
			return oResponse.json().catch(function () {
				return {};
			}).then(function (oBody) {
				if (!oResponse.ok) {
					throw new Error((oBody && oBody.error && oBody.error.message) || ("HTTP " + oResponse.status));
				}
				return oBody;
			});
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
