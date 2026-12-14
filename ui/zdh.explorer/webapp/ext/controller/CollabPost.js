sap.ui.define(["zdh/lib/ODataHttp"], function (ODataHttp) {
	"use strict";

	/**
	 * Belge sayfasından tek kayıt ekleme (etiket, yorum, ilişki, favori, işaret).
	 * OData V4 modelinin create() çağrısı başarısız POST'u reddetmez, yeniden denemek üzere bekletir
	 * (UI5 1.108); bu yüzden kayıtlar doğrudan POST ile gönderilir ve sunucu iletisi çağırana ulaşır.
	 */
	return {
		/**
		 * @param {string} sUrl hizmet kökü
		 * @returns {zdh.lib.ODataHttp} hizmet istemcisi
		 */
		http: function (sUrl) {
			return new ODataHttp(sUrl);
		},

		/**
		 * @param {{post: function(string, object): Promise}} oHttp işbirliği servisi
		 * @param {string} sSet küme adı
		 * @param {object} oData kayıt
		 * @returns {Promise<object>} oluşan kayıt; sunucu reddederse iletisiyle reddedilir
		 */
		create: function (oHttp, sSet, oData) {
			return oHttp.post(sSet, oData);
		},

		/**
		 * Favori anahtarı (Uname, DocId): sunucu yalnız oturum kullanıcısının satırını kabul eder (040),
		 * kullanıcı adı ana servisin UserLang kümesinden okunur.
		 * @param {{get: function(string): Promise}} oMain ana servis
		 * @param {{post: function(string, object): Promise}} oCollab işbirliği servisi
		 * @param {string} sDocId belge
		 * @returns {Promise<object>} oluşan kayıt
		 */
		favorite: function (oMain, oCollab, sDocId) {
			return oMain.get("UserLang?$top=1").then(function (o) {
				var sUname = (((o && o.value) || [])[0] || {}).Uname;
				if (!sUname) {
					throw new Error("UserLang");
				}
				return oCollab.post("Favorite", { Uname: sUname, DocId: sDocId });
			});
		}
	};
});
