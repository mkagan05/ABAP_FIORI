sap.ui.define([], function () {
	"use strict";

	/** base64 / base64url (boşluklu da olabilir) → bayt dizisi */
	function bytes(s) {
		var sB64 = String(s || "").replace(/\s+/g, "").replace(/-/g, "+").replace(/_/g, "/");
		while (sB64.length % 4) {
			sB64 += "=";
		}
		var sBin = sB64 ? atob(sB64) : "";
		var a = new Uint8Array(sBin.length);
		for (var i = 0; i < sBin.length; i++) {
			a[i] = sBin.charCodeAt(i);
		}
		return a;
	}

	/**
	 * E-posta kutusu (M8): kuyruktaki postanın ekleri (ZC_DH_MailAttachment) yükleyiciye dosya olarak verilir.
	 */
	return {
		/** @returns {File[]} ek sırasıyla; Content Edm.Binary (base64 ya da base64url) */
		toFiles: function (aAtt) {
			return (aAtt || []).slice().sort(function (a, b) {
				return a.AttNo - b.AttNo;
			}).map(function (o) {
				return new File([bytes(o.Content)], o.FileName, { type: o.Mime || "application/octet-stream" });
			});
		},

		/** @returns {string[]} yüklemede oluşan belgelerin kimlikleri (markImported) */
		docIds: function (aResults) {
			return (aResults || []).filter(function (o) {
				return o.status === "ok" && o.docId;
			}).map(function (o) {
				return o.docId;
			});
		}
	};
});
