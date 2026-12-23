sap.ui.define([], function () {
	"use strict";

	/**
	 * Çift gönderim koruması: aynı sahip ve anahtarla süren işlem varken gelen ikinci çağrı çalıştırılmaz
	 * (çift tıklama iki istek göndermesin; ikinci istek 412 ile "başarısız" görünmesin).
	 */
	return {
		/**
		 * @param {object} oOwner kilidin tutulduğu nesne (denetleyici)
		 * @param {string} sKey işlem anahtarı
		 * @param {function(): (Promise|any)} fn işlem
		 * @returns {Promise} işlemin sonucu; yok sayılan çağrıda hiç sonuçlanmayan söz (çağıranın devamı çalışmaz)
		 */
		run: function (oOwner, sKey, fn) {
			var mBusy = oOwner._mOnce = oOwner._mOnce || {};
			if (mBusy[sKey]) {
				return new Promise(function () {});
			}
			mBusy[sKey] = true;
			var fnFree = function () {
				mBusy[sKey] = false;
			};
			var p;
			try {
				p = Promise.resolve(fn());
			} catch (oError) {
				p = Promise.reject(oError);
			}
			p.then(fnFree, fnFree);
			return p;
		}
	};
});
