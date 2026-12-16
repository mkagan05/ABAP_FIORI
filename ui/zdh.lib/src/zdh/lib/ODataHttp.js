sap.ui.define(["sap/ui/base/Object"], function (BaseObject) {
	"use strict";

	/**
	 * ZUI_DH_MAIN için ince HTTP istemcisi (JSON). UI5 1.108 V4 modelinin yapamadığı işler için:
	 * ilişkili koleksiyonlarla derin oluşturma ve hata kodlarına göre ileti seçimi.
	 * CSRF belirteci ilk yazmada bir kez alınır; sunucu "Required" derse bir kez yenilenir.
	 * Hata nesnesi: message (sunucu iletisi), code (ör. "ZDH/041"), status.
	 * ETag (C10): PATCH ve DELETE If-Match taşır: verilen ETag (okunan satırın "@odata.etag"i) ya da yoksa "*".
	 * POST (oluşturma, bağlı eylem) yalnız ETag verilirse taşır; ETag'li varlıkların eylemlerini çağıran
	 * ekranlar satırın ETag'ini (yoksa "*") verir.
	 * @public
	 */
	var ODataHttp = BaseObject.extend("zdh.lib.ODataHttp", {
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

		/** @returns {string} hizmet kökü */
		getServiceUrl: function () {
			return this._sUrl;
		},

		/** @returns {Promise<object>} JSON gövde */
		get: function (sPath) {
			return this._fnFetch(this._sUrl + sPath, {
				method: "GET",
				credentials: "same-origin",
				headers: { "Accept": "application/json" }
			}).then(ODataHttp.json);
		},

		/**
		 * @param {string} sPath küme ya da bağlı eylem yolu
		 * @param {object} oBody gövde
		 * @param {string} [sETag] bağlı eylemde If-Match (okunan sürümün ETag'i ya da "*"); verilmezse gönderilmez
		 * @returns {Promise<object>} JSON gövde
		 */
		post: function (sPath, oBody, sETag) {
			return this._write("POST", sPath, oBody, true, sETag);
		},

		patch: function (sPath, oBody, sETag) {
			return this._write("PATCH", sPath, oBody, true, sETag);
		},

		del: function (sPath, sETag) {
			return this._write("DELETE", sPath, undefined, true, sETag);
		},

		/**
		 * Taslak düzenleme (RAP draft): etkin kaydın taslağını açar.
		 * @param {string} sEntityPath etkin kayıt yolu (…IsActiveEntity=true)
		 * @returns {Promise<string>} taslak yolu (…IsActiveEntity=false)
		 */
		draftEdit: function (sEntityPath) {
			var that = this, sDraft = ODataHttp.draftPath(sEntityPath);
			function edit() {
				return that.post(sEntityPath + "/" + that._ns() + "Edit", { PreserveChanges: true });
			}
			// Yarıda kalmış bir oturumdan kullanıcının kendi taslağı kalmışsa Edit "Taslak zaten mevcut" der.
			// Bu ekranlar taslağı açık bırakmaz (draftSave etkinleştirir ya da atar): kalan taslak artıktır,
			// atılır ve Edit bir kez daha denenir. Taslak okunamıyorsa (yok ya da başkasının) asıl hata kalır.
			return edit().catch(function (oError) {
				return that.get(sDraft).then(function () {
					return that.draftDiscard(sDraft).then(edit);
				}, function () {
					throw oError;
				});
			}).then(function () {
				return sDraft;
			});
		},

		/** @returns {Promise<object>} etkinleşen kayıt */
		draftActivate: function (sDraftPath) {
			return this.post(sDraftPath + "/" + this._ns() + "Activate", {});
		},

		/**
		 * Taslağı atar. RAP taslak kökünde DELETE'i reddeder ("Taslak kök birimi silme geçerli değil"):
		 * bağlı Discard eylemi kullanılır.
		 * @returns {Promise<object>} taslak atılır
		 */
		draftDiscard: function (sDraftPath) {
			return this.post(sDraftPath + "/" + this._ns() + "Discard", {});
		},

		/**
		 * Taslakla kaydetme: Edit → fnChanges(taslak yolu) → Activate. Değişiklik ya da etkinleştirme başarısız
		 * olursa taslak atılır ve asıl hata yeniden fırlatılır (yarım taslak kalmasın).
		 * @param {string} sEntityPath etkin kayıt yolu
		 * @param {function(string):Promise} fnChanges taslağa yapılacak yazmalar
		 * @returns {Promise<object>} etkin kayıt
		 */
		draftSave: function (sEntityPath, fnChanges) {
			var that = this;
			return this.draftEdit(sEntityPath).then(function (sDraft) {
				return Promise.resolve().then(function () {
					return fnChanges(sDraft);
				}).then(function () {
					return that.draftActivate(sDraft);
				}).catch(function (oError) {
					return that.draftDiscard(sDraft).catch(function () {
						return null;
					}).then(function () {
						throw oError;
					});
				});
			});
		},

		/** @returns {string} bağlı eylem ad alanı ("…/srvd/sap/<srv>/<ver>/" → "com.sap.gateway.srvd.<srv>.v<ver>.") */
		_ns: function () {
			var m = /\/srvd\/sap\/(\w+)\/(\d+)\//.exec(this._sUrl);
			return m ? "com.sap.gateway.srvd." + m[1] + ".v" + m[2] + "." : "SAP__self.";
		},

		_write: function (sMethod, sPath, oBody, bRetry, sETag) {
			var that = this;
			return this._token().then(function (sToken) {
				var mHeaders = { "Accept": "application/json", "X-CSRF-Token": sToken };
				if (oBody !== undefined) {
					mHeaders["Content-Type"] = "application/json";
				}
				if (sMethod !== "POST" || sETag) {
					mHeaders["If-Match"] = sETag || "*";
				}
				return that._fnFetch(that._sUrl + sPath, {
					method: sMethod,
					credentials: "same-origin",
					headers: mHeaders,
					body: oBody === undefined ? undefined : JSON.stringify(oBody)
				});
			}).then(function (oResponse) {
				if (bRetry && oResponse.status === 403 && /required/i.test(oResponse.headers.get("x-csrf-token") || "")) {
					that._pToken = null;
					return that._write(sMethod, sPath, oBody, false, sETag);
				}
				return ODataHttp.json(oResponse);
			});
		},

		_token: function () {
			var that = this;
			if (!this._pToken) {
				this._pToken = this._fnFetch(this._sUrl, {
					method: "GET",
					credentials: "same-origin",
					headers: { "X-CSRF-Token": "Fetch", "Accept": "application/json" }
				}).then(function (oResponse) {
					return oResponse.headers.get("x-csrf-token") || "";
				}, function (oError) {
					// Başarısız istek saklanmaz: sonraki yazma yeniden dener (ağ kopması kalıcı hataya dönmesin).
					that._pToken = null;
					throw oError;
				});
			}
			return this._pToken;
		}
	});

	/**
	 * Yanıtı JSON'a çevirir; başarısızsa sunucu iletisiyle reddeder. Boş gövde (204) → {}.
	 * @param {Response} oResponse fetch yanıtı
	 * @returns {Promise<object>} gövde
	 */
	ODataHttp.json = function (oResponse) {
		return oResponse.json().catch(function () {
			return {};
		}).then(function (oBody) {
			if (!oResponse.ok) {
				var oErr = (oBody && oBody.error) || {};
				var oError = new Error(oErr.message || ("HTTP " + oResponse.status));
				oError.code = oErr.code || "";
				oError.status = oResponse.status;
				throw oError;
			}
			return oBody || {};
		});
	};

	/**
	 * @param {string} sEntityPath etkin kayıt yolu
	 * @returns {string} aynı kaydın taslak yolu
	 */
	ODataHttp.draftPath = function (sEntityPath) {
		return sEntityPath.replace("IsActiveEntity=true", "IsActiveEntity=false");
	};

	/**
	 * @param {object} oRow sunucudan okunan satır
	 * @returns {string} satırın ETag'i; yoksa (ETag'siz servis, sahte sunucu) "*"
	 */
	ODataHttp.etag = function (oRow) {
		return (oRow && oRow["@odata.etag"]) || "*";
	};

	/**
	 * @param {string} s değer
	 * @returns {string} URL'de kullanılmaya hazır OData dize sabiti ('…', tek tırnak ikilenmiş)
	 */
	ODataHttp.literal = function (s) {
		return encodeURIComponent("'" + String(s).replace(/'/g, "''") + "'");
	};

	/**
	 * Edm.Binary alanları için dosya içeriği (yükleme ve yeni sürüm aynı kodlamayı kullanır).
	 * @param {Blob} oBlob dosya
	 * @returns {Promise<string>} içeriğin base64 kodu
	 */
	ODataHttp.base64 = function (oBlob) {
		var pBuffer = oBlob.arrayBuffer ? oBlob.arrayBuffer() : new Response(oBlob).arrayBuffer();
		return pBuffer.then(function (oBuffer) {
			var aBytes = new Uint8Array(oBuffer);
			var sBinary = "";
			for (var i = 0; i < aBytes.length; i += 0x8000) {
				sBinary += String.fromCharCode.apply(null, aBytes.subarray(i, i + 0x8000));
			}
			return window.btoa(sBinary);
		});
	};

	return ODataHttp;
});
