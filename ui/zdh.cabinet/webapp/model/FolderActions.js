sap.ui.define(["sap/ui/base/Object", "zdh/lib/ODataHttp"], function (BaseObject, ODataHttp) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001";
	/** Sunucu ileti kodu → kullanıcı dilinde zdh.lib metni (Özbekçe T100 metni olmayabilir) */
	var mCodeText = { "ZDH/040": "msg.noAuth", "ZDH/041": "msg.folderNotEmpty" };

	/**
	 * Klasör oluştur / yeniden adlandır / taşı / sil (ZC_DH_Folder). Oluşturma adı (FolderTx) ile birlikte
	 * derin oluşturmadır; bu yüzden zdh.lib.ODataHttp kullanılır.
	 */
	var FolderActions = BaseObject.extend("zdh.cabinet.model.FolderActions", {
		/** @param {zdh.lib.ODataHttp} oHttp istemci */
		constructor: function (oHttp) {
			BaseObject.call(this);
			this._oHttp = oHttp;
		},

		/** @returns {Promise<object>} yeni klasör */
		create: function (sParentId, sCode, sText, sLang) {
			return this._oHttp.post("Folder", { ParentId: sParentId, Code: sCode, _FolderTx: [{ Lang: sLang, Text: sText }] });
		},

		/** Kullanıcı dilindeki adı günceller; o dilde ad yoksa ekler. */
		rename: function (sId, sLang, sText) {
			var oHttp = this._oHttp;
			return oHttp.patch("FolderText(FolderId=" + sId + ",Lang=" + ODataHttp.literal(sLang) + ")", { Text: sText })
				.catch(function (oError) {
					if (oError.status !== 404) {
						throw oError;
					}
					return oHttp.post("Folder(" + sId + ")/_FolderTx", { Lang: sLang, Text: sText });
				});
		},

		move: function (sId, sNewParent) {
			return this._oHttp.post("Folder(" + sId + ")/" + NS + ".move", { NewParent: sNewParent });
		},

		remove: function (sId) {
			return this._oHttp.del("Folder(" + sId + ")");
		}
	});

	/**
	 * @param {{code: string, message: string}} oError ODataHttp hatası
	 * @param {module:sap/base/i18n/ResourceBundle} oBundle zdh.lib metinleri
	 * @returns {string} kullanıcıya gösterilecek metin
	 */
	FolderActions.errorText = function (oError, oBundle) {
		var sKey = mCodeText[oError && oError.code];
		return sKey ? oBundle.getText(sKey) : ((oError && oError.message) || String(oError));
	};

	return FolderActions;
});
