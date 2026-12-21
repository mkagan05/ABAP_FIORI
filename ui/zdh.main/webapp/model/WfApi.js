sap.ui.define([], function () {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_wf.v0001.";

	/** OData V4 anahtar değişmezi: Edm.Guid ve sayı tırnaksız, metin tırnaklı. */
	function literal(v) {
		if (typeof v === "number") {
			return String(v);
		}
		var s = String(v);
		return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(s) ? s : "'" + s.replace(/'/g, "''") + "'";
	}

	/**
	 * ZUI_DH_WF çağrıları (model "wf"): okuma, bağlı eylem/işlev, statik eylem.
	 * @namespace zdh.main.model.WfApi
	 */
	var WfApi = {
		NS: NS,

		/**
		 * Varlık yolu: path("Task", { TaskId: "…" }) → /Task(…); birden çok anahtar adlı yazılır.
		 * @param {string} sSet küme
		 * @param {object} mKeys anahtarlar
		 * @returns {string} yol
		 */
		path: function (sSet, mKeys) {
			var aNames = Object.keys(mKeys);
			var sKey = aNames.length === 1 ? literal(mKeys[aNames[0]]) : aNames.map(function (k) {
				return k + "=" + literal(mKeys[k]);
			}).join(",");
			return "/" + sSet + "(" + sKey + ")";
		},

		/**
		 * Liste: nesne dizisi (hata reddedilir).
		 * @param {object} [mParams] bağlama parametreleri (ör. { $$groupId: "$direct" }: toplu istek dışında)
		 */
		read: function (oModel, sPath, aFilters, aSorters, iMax, mParams) {
			return oModel.bindList(sPath, null, aSorters, aFilters, mParams).requestContexts(0, iMax || 500).then(function (aCtx) {
				return aCtx.map(function (c) { return c.getObject(); });
			});
		},

		/**
		 * Bağlı eylem ya da işlev: sonuç nesnesi (işlev ve "$self" sonuçları) ya da undefined.
		 * @param {sap.ui.model.odata.v4.ODataModel} oModel model
		 * @param {string} sPath varlık yolu (path( ) ile) ya da statik eylem için küme yolu ("/FlowInstance")
		 * @param {string} sName eylem adı (ad alanı eklenir)
		 * @param {object} [mParams] parametreler
		 * @param {boolean} [bAlone] kendi isteğiyle gönder: aynı anda başlatılan eylemler tek değişiklik kümesine
		 *   girip birlikte geri alınmasın
		 * @returns {Promise<object>} sonuç
		 */
		call: function (oModel, sPath, sName, mParams, bAlone) {
			var oOp = oModel.bindContext(sPath + "/" + NS + sName + "(...)", null, bAlone ? { $$groupId: "$direct" } : undefined);
			Object.keys(mParams || {}).forEach(function (k) { oOp.setParameter(k, mParams[k]); });
			// UI5 1.108'de invoke( ) yok (1.123'te geldi); execute( ) tek yol.
			// ui5lint-disable-next-line no-deprecated-api
			return oOp.execute().then(function () {
				var oCtx = oOp.getBoundContext();
				return oCtx ? oCtx.getObject() : undefined;
			});
		},

		/** Arka uç iletisinin metni (OData hata gövdesi). */
		message: function (oError) {
			return (oError && (oError.error && oError.error.message || oError.message)) || String(oError);
		}
	};
	return WfApi;
});
