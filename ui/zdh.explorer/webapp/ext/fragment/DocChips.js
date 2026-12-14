sap.ui.define(["sap/ui/core/format/DateFormat"], function (DateFormat) {
	"use strict";

	var oDT = DateFormat.getDateTimeInstance({ style: "medium" });

	function date(v) {
		if (!v) {
			return "";
		}
		var o = v instanceof Date ? v : new Date(v);
		return isNaN(o.getTime()) ? "" : oDT.format(o);
	}

	var oD = DateFormat.getDateInstance({ style: "medium" });

	/** Tarih alanı (abap.dats → "yyyy-MM-dd"): saat dilimi kaydırması olmadan, yalnız gün. */
	function dateOnly(v) {
		var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(v || "");
		return m ? oD.format(new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]))) : "";
	}

	/**
	 * Belge detayı çipleri ve bölümlerinin biçimlendiricileri.
	 * @namespace zdh.explorer.ext.fragment.DocChips
	 */
	return {
		dateTime: date,
		dateOnly: dateOnly,

		/** "Teslim alındı" ipucu: "<ad> teslim aldı · <zaman>"; desen i18n'den. */
		coTooltip: function (sName, sUser, vAt, sPattern) {
			if (!sUser) {
				return "";
			}
			return String(sPattern || "{0} · {1}").replace("{0}", sName || sUser).replace("{1}", date(vAt));
		},

		/** Hukuki kilit ipucu: "<gerekçe> · <ad> · <zaman>". */
		holdTooltip: function (sReason, sName, sUser, vAt) {
			return [sReason, sName || sUser, date(vAt)].filter(Boolean).join(" · ");
		},

		/** Favori düğmesi simgesi. */
		favIcon: function (bOn) {
			return bOn ? "sap-icon://favorite" : "sap-icon://unfavorite";
		},

		/** Takip özeti: "Sergey Ivanov · Müdür + finans direktörü · 22 / 24 sa". */
		summary: function (oSum, sPattern) {
			if (!oSum || !oSum.Holder) {
				return "";
			}
			return String(sPattern || "{0} · {1} · {2} / {3}").replace("{0}", oSum.HolderName || oSum.Holder)
				.replace("{1}", oSum.StepName || "").replace("{2}", oSum.HoursInStep).replace("{3}", oSum.SlaHours || "–");
		},

		/** Takip satırı metni ve zamanı. */
		trackText: function (sText, sTime) {
			return [sText, sTime].filter(Boolean).join(" · ");
		}
	};
});
