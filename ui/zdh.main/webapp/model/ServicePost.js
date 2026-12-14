sap.ui.define(["zdh/lib/ODataHttp"], function (ODataHttp) {
	"use strict";

	/**
	 * V4 modelinin hizmetinde kayıt oluşturma (POST), modelin kuyruğu dışında.
	 * UI5 1.108'de ODataListBinding#create başarısız olursa isteği kuyruğa geri koyar ve created() sözünü
	 * reddetmez: ekran hatayı göremez, düzeltilmiş ikinci deneme eski başarısız istekle aynı pakette gider.
	 * Bu yüzden tek seferlik oluşturmalar doğrudan gönderilir; reddedilirse sunucu iletisiyle hata döner.
	 * @namespace
	 */
	return {
		/**
		 * @param {sap.ui.model.odata.v4.ODataModel} oModel hizmetin modeli (adres buradan alınır)
		 * @param {string} sSet varlık kümesi (ör. "Subst")
		 * @param {object} oData gövde
		 * @param {function} [fnFetch] test için fetch yerine geçen işlev
		 * @returns {Promise<object>} oluşan kayıt; hata nesnesi: message, code, status
		 */
		create: function (oModel, sSet, oData, fnFetch) {
			return new ODataHttp(oModel.getServiceUrl(), fnFetch).post(sSet, oData);
		}
	};
});
