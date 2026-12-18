sap.ui.define(["sap/m/library"], function (mobileLibrary) {
	"use strict";

	var oShell = null;
	var sListStatus = "";
	var aListListeners = [];
	var sPendingSearch = "";
	var aSearchListeners = [];

	/**
	 * Uygulamalar arası gezinme. DocHub ana uygulaması (zdh.main) açıkken kendini kabuk olarak kaydeder;
	 * belgeye gitmek kabuğun içinde kalır. Uygulama tek başına açıldıysa eski FLP niyetine
	 * (#DocHubDocument-display) gider.
	 * Liste durumu: kabuk "Çöp kutusu" menüsünde belge gezginine Status=T süzgecini bu kanalla iletir
	 * (aynı Fiori Elements uygulamasının ikinci örneği kimlik çakışması yaratır, bu yüzden tek örnek kullanılır).
	 * @namespace
	 * @public
	 */
	var AppNav = {
		/**
		 * @param {{documentHash: function(string): string, toDocument: function(string)}} oNewShell kabuk
		 */
		setShell: function (oNewShell) {
			oShell = oNewShell;
		},

		clearShell: function () {
			oShell = null;
		},

		/**
		 * @param {string} sDocId belge kimliği
		 * @returns {string} bağlantı için karma ("#" ile başlar)
		 */
		documentHref: function (sDocId) {
			return oShell ? oShell.documentHash(sDocId) : "#DocHubDocument-display?DocId=" + encodeURIComponent(sDocId);
		},

		/**
		 * @param {string} sDocId belge kimliği
		 */
		toDocument: function (sDocId) {
			if (oShell) {
				oShell.toDocument(sDocId);
			} else {
				mobileLibrary.URLHelper.redirect(AppNav.documentHref(sDocId), false);
			}
		},

		/**
		 * @param {string} sStatus istenen belge durumu süzgeci ("T" = çöp kutusu, "" = süzgeç yok)
		 */
		setListStatus: function (sStatus) {
			sStatus = sStatus || "";
			if (sStatus === sListStatus) {
				return;
			}
			sListStatus = sStatus;
			aListListeners.slice().forEach(function (fnListener) {
				fnListener(sStatus);
			});
		},

		/** @returns {string} son istenen durum süzgeci */
		listStatus: function () {
			return sListStatus;
		},

		/** @param {function(string)} fnListener durum değişince çağrılır */
		onListStatus: function (fnListener) {
			aListListeners.push(fnListener);
		},

		/** @param {function(string)} fnListener */
		offListStatus: function (fnListener) {
			aListListeners = aListListeners.filter(function (fn) {
				return fn !== fnListener;
			});
		},

		/**
		 * Kabuğun genel arama çubuğu: metni belge gezginine iletir. Gezgin henüz açık değilse metin
		 * bekletilir ve gezgin açılınca takeListSearch ile bir kez alınır.
		 * @param {string} sText aranan metin
		 */
		setListSearch: function (sText) {
			sPendingSearch = sText || "";
			aSearchListeners.slice().forEach(function (fnListener) {
				fnListener(sPendingSearch);
			});
		},

		/** @returns {string} bekleyen arama metni (alındıktan sonra silinir) */
		takeListSearch: function () {
			var s = sPendingSearch;
			sPendingSearch = "";
			return s;
		},

		/** @param {function(string)} fnListener arama gelince çağrılır */
		onListSearch: function (fnListener) {
			aSearchListeners.push(fnListener);
		},

		/** @param {function(string)} fnListener */
		offListSearch: function (fnListener) {
			aSearchListeners = aSearchListeners.filter(function (fn) {
				return fn !== fnListener;
			});
		}
	};
	return AppNav;
});
