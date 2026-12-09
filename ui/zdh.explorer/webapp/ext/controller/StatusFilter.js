sap.ui.define([], function () {
	"use strict";

	/**
	 * Kabuktan gelen belge durumu süzgecini (ör. çöp kutusu = "T") liste raporunun filtre çubuğuna uygular.
	 * Yalnız Status koşuluna dokunur; kullanıcının diğer süzgeçleri kalır.
	 * @namespace
	 */
	return {
		/**
		 * @param {{setConditions: function(object): Promise, search: function()}} oBar filtre çubuğu bağdaştırıcısı
		 * @param {string} sStatus istenen durum ("" = varsayılan)
		 * @param {string} sPrevious önceki istenen durum ("" = varsayılan)
		 * @param {string} sDefault Status alanının varsayılan süzgeç değeri (Common.FilterDefaultValue; yoksa "")
		 * @returns {Promise} süzgeç uygulandıktan sonra çözülür
		 */
		apply: function (oBar, sStatus, sPrevious, sDefault) {
			var sWant = sStatus || sDefault || "",
				sWas = sPrevious || sDefault || "",
				aConditions = [];
			if (sWant === sWas) {
				return Promise.resolve();
			}
			if (sWas) {
				aConditions.push({ operator: "EQ", values: [sWas], filtered: false });
			}
			if (sWant) {
				aConditions.push({ operator: "EQ", values: [sWant] });
			}
			return oBar.setConditions({ Status: aConditions }).then(function () {
				oBar.search();
			});
		},

		/**
		 * Kabuğun genel arama metnini filtre çubuğunun arama alanına ($search) yazar ve arar.
		 * @param {{setConditions: function(object): Promise, search: function()}} oBar filtre çubuğu bağdaştırıcısı
		 * @param {string} sText aranan metin
		 * @returns {Promise} uygulandıktan sonra çözülür
		 */
		search: function (oBar, sText) {
			if (!sText) {
				return Promise.resolve();
			}
			return oBar.setConditions({ $search: [{ operator: "Contains", values: [sText] }] }).then(function () {
				oBar.search();
			});
		}
	};
});
