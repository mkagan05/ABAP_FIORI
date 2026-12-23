sap.ui.define([], function () {
	"use strict";

	var GUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

	/**
	 * OData V4 anahtar değeri: mantıksal, sayı ve GUID tırnaksız; metin tırnaklı ve URL kodlu.
	 * Sayı tırnaklı giderse (Seq='1') Gateway Edm.Int32 anahtarı 400 ile reddeder; sahte sunucu kabul eder.
	 */
	function literal(v) {
		if (typeof v === "boolean" || typeof v === "number" || GUID.test(v)) {
			return String(v);
		}
		return "'" + encodeURIComponent(String(v).replace(/'/g, "''")) + "'";
	}

	/**
	 * Elle kurulan OData varlık yolları (yönetim ve sistem ekranları).
	 * @namespace
	 */
	return {
		/**
		 * @param {string} sSet varlık kümesi
		 * @param {Object<string, (string|number|boolean)>} mKeys anahtar adı → değer
		 * @returns {string} Set(K1=..,K2=..)
		 */
		path: function (sSet, mKeys) {
			return sSet + "(" + Object.keys(mKeys).map(function (k) {
				return k + "=" + literal(mKeys[k]);
			}).join(",") + ")";
		},

		/**
		 * @param {string} sSet varlık kümesi
		 * @param {Object<string, (string|number|boolean)>} mKeys anahtar adı → değer
		 * @returns {string} tek anahtarda Set('a'), çokluda path ile aynı
		 */
		short: function (sSet, mKeys) {
			var aKeys = Object.keys(mKeys);
			return aKeys.length === 1 ? sSet + "(" + literal(mKeys[aKeys[0]]) + ")" : this.path(sSet, mKeys);
		}
	};
});
