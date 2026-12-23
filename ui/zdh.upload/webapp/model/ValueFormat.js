sap.ui.define([], function () {
	"use strict";

	/**
	 * Kullanıcı biçimindeki değer → sunucu biçimi (ZCL_DH_INDEX_VALIDATOR: sayı ^-?[0-9]+([.,][0-9]+)?$, tarih yyyy-MM-dd).
	 * Kural gezgindekiyle (zdh.main ExplorerModel) aynıdır; bileşenler arası bağımlılık olmasın diye ayrı kopyadır.
	 */
	return {
		/** "1.234,56" → "1234.56"; nokta yalnızca üçlü binlik gruplamada geçerli; geçersizse "". */
		number: function (s) {
			var t = String(s == null ? "" : s).trim().replace(/\s/g, "");
			if (!/^-?(\d{1,3}(\.\d{3})+|\d+)(,\d+)?$/.test(t)) {
				return "";
			}
			return t.replace(/\./g, "").replace(",", ".");
		},

		/** "GG.AA.YYYY" → "YYYY-MM-DD"; takvimde olmayan tarih "". */
		date: function (s) {
			var m = /^(\d{1,2})\.(\d{1,2})\.(\d{4})$/.exec(String(s == null ? "" : s).trim());
			if (!m) {
				return "";
			}
			var d = Number(m[1]), mo = Number(m[2]), y = Number(m[3]);
			var o = new Date(Date.UTC(y, mo - 1, d));
			if (o.getUTCFullYear() !== y || o.getUTCMonth() !== mo - 1 || o.getUTCDate() !== d) {
				return "";
			}
			return m[3] + "-" + String(mo).padStart(2, "0") + "-" + String(d).padStart(2, "0");
		}
	};
});
