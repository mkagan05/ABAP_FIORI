sap.ui.define([
	"sap/ui/core/format/NumberFormat",
	"sap/ui/core/format/DateFormat"
], function (NumberFormat, DateFormat) {
	"use strict";

	// Ek A durum renkleri (prototip PILLQ): doküman, talep, onay.
	var STATE = {
		doc: { E: "good", R: "warn", T: "neutral", W: "bad" },
		cr: { N: "info", A: "good", R: "bad", C: "neutral" },
		ack: { P: "warn", L: "bad", D: "good" }
	};
	var CATS = ["PR", "TL", "FR", "PL", "PN", "EK", "SP", "DK"];
	var DOC_ORDER = ["E", "R", "T", "W"];
	var DATE = DateFormat.getDateInstance({ style: "medium" });
	var MONTH = DateFormat.getDateInstance({ pattern: "MMM" });

	function int(n) {
		return NumberFormat.getIntegerInstance({ groupingEnabled: true }).format(Number(n) || 0);
	}
	function date(s) {
		return s ? DATE.format(new Date(String(s).slice(0, 10) + "T00:00:00"), false) : "";
	}
	// Zaman damgası (Edm.DateTimeOffset, UTC) yerel güne çevrilir; tarih alanı (Edm.Date) olduğu gibi kalır.
	function localDay(s) {
		var sVal = String(s || "");
		if (sVal.length <= 10) {
			return sVal;
		}
		var o = new Date(sVal);
		return isNaN(o.getTime()) ? sVal.slice(0, 10) : ym(o) + "-" + String(o.getDate()).padStart(2, "0");
	}
	function count(a, fn) {
		return (a || []).filter(fn).length;
	}
	function ym(o) {
		return o.getFullYear() + "-" + String(o.getMonth() + 1).padStart(2, "0");
	}
	// Anahtar sırasıyla gruplar: ilk görülen sırada.
	function group(a, fnKey) {
		var m = {}, aKeys = [];
		(a || []).forEach(function (x) {
			var k = fnKey(x);
			if (!k) { return; }
			if (!(k in m)) { m[k] = 0; aKeys.push(k); }
			m[k]++;
		});
		return aKeys.map(function (k) { return { key: k, value: m[k] }; });
	}

	/**
	 * Kalite ekranlarının saf hesapları (prototip qpanel/qdocs/qcr/qack; plan M6 Ruling 7).
	 * fnText(sKey, aArgs) i18n metni verir.
	 * @namespace zdh.main.screens.quality.QualityModel
	 */
	var QualityModel = {
		/** Liste okumaları (Ruling 7: doküman ve talep 1000, onay 5000 satır). */
		DOC_PATH: "QDoc?$orderby=Code&$top=1000",
		CR_PATH: "QCr?$orderby=CreatedAt%20desc&$top=1000",
		ACK_PATH: "QAck?$orderby=DueDate%20desc&$top=5000",

		/**
		 * @param {string} sCode durum kodu
		 * @param {string} [sKind] doc (varsayılan), cr ya da ack
		 * @returns {string} good|warn|bad|info|neutral
		 */
		statusState: function (sCode, sKind) {
			return STATE[sKind || "doc"][sCode] || "neutral";
		},

		/** Okuma onayı oranı: TR'de "%91", diğer dillerde "91%" (CLDR yüzde biçimi). */
		percent: function (n, oLocale) {
			return NumberFormat.getPercentInstance({ maxFractionDigits: 0 }, oLocale).format(n / 100);
		},

		/** Panel KPI'ları (6 kart). @returns {object[]} */
		panelKpis: function (aDocs, aCrs, fnText, oLocale) {
			var aD = aDocs || [];
			var aAck = aD.filter(function (d) { return d.AckTotal > 0; });
			var nAll = aAck.reduce(function (s, d) { return s + d.AckTotal; }, 0);
			var nDone = aAck.reduce(function (s, d) { return s + d.AckDone; }, 0);
			return [
				{ key: "EFF", label: fnText("qpKpiEff"), value: int(count(aD, function (d) { return d.Status === "E"; })),
					note: fnText("qpKpiEffNote"), state: "neutral", go: "qdocs" },
				{ key: "WIP", label: fnText("qpKpiWip"), value: int(count(aD, function (d) { return d.Status === "T" || d.Status === "R"; })),
					note: fnText("qpKpiWipNote"), state: "warn", go: "" },
				{ key: "LATE", label: fnText("qpKpiLate"), value: int(count(aD, function (d) { return d.ReviewLate; })),
					note: fnText("qpKpiLateNote"), state: "bad", go: "" },
				{ key: "SOON", label: fnText("qpKpiSoon"), value: int(count(aD, function (d) { return d.ReviewSoon; })),
					note: fnText("qpKpiSoonNote"), state: "warn", go: "" },
				{ key: "ACK", label: fnText("qpKpiAck"), value: nAll ? QualityModel.percent(Math.round(nDone * 100 / nAll), oLocale) : "–",
					note: fnText("qpKpiAckNote"), state: "neutral", go: "" },
				{ key: "CR", label: fnText("qpKpiCr"), value: int(count(aCrs, function (c) { return c.Status === "N" || c.Status === "A"; })),
					note: fnText("qpKpiCrNote"), state: "neutral", go: "qcr" }
			];
		},

		/** Gözden geçirme takvimi: yürürlükte ve (gecikmiş ya da bu yıl içinde). */
		calendar: function (aDocs, oToday, fnText) {
			var sYear = String((oToday || new Date()).getFullYear());
			return (aDocs || []).filter(function (d) {
				return d.Status === "E" && (d.ReviewLate || String(d.NextReview || "").slice(0, 4) === sYear);
			}).sort(function (a, b) {
				return a.NextReview < b.NextReview ? -1 : (a.NextReview > b.NextReview ? 1 : 0);
			}).map(function (d) {
				return { id: d.QdocId, code: d.Code, title: d.DocTitle, org: d.OrgPath, next: date(d.NextReview),
					pill: d.ReviewLate ? "qpLate" : "qpRisk", pillText: fnText(d.ReviewLate ? "qpLate" : "qpRisk"),
					state: d.ReviewLate ? "bad" : "warn" };
			});
		},

		/** Okuma onayı durumu: AckTotal > 0; ton gecikmiş varsa bad, eksikse warn. */
		ackStatus: function (aDocs) {
			return (aDocs || []).filter(function (d) { return d.AckTotal > 0; }).map(function (d) {
				var nPct = Math.round(d.AckDone * 100 / d.AckTotal);
				return { id: d.QdocId, code: d.Code, rev: d.Rev, pct: nPct, late: d.AckLate || 0,
					text: int(d.AckDone) + " / " + int(d.AckTotal),
					state: d.AckLate > 0 ? "bad" : (nPct < 100 ? "warn" : "good") };
			});
		},

		/** Benim bekleyen onaylarım (gecikmiş dahil). */
		myAcks: function (aAcks) {
			return (aAcks || []).filter(function (a) { return a.IsMine && a.Status !== "D"; });
		},

		/** Kategoriye göre halka verisi. */
		byCategory: function (aDocs, fnText) {
			return group(aDocs, function (d) { return d.Cat; }).map(function (x) {
				return { key: x.key, value: x.value, text: fnText("qdCat" + x.key) };
			});
		},

		/** Duruma göre halka verisi (E, R, T, W sırası). */
		byStatus: function (aDocs, fnText) {
			return DOC_ORDER.map(function (k) {
				return { key: k, value: count(aDocs, function (d) { return d.Status === k; }), text: fnText("qdSt" + k) };
			}).filter(function (x) { return x.value > 0; });
		},

		/** Ana liste satırları; sekmeler all, eff (E), wip (T/R), old (W). */
		docRows: function (aDocs, sTab, fnText) {
			return (aDocs || []).filter(function (d) {
				switch (sTab) {
					case "eff": return d.Status === "E";
					case "wip": return d.Status === "T" || d.Status === "R";
					case "old": return d.Status === "W";
					default: return true;
				}
			}).map(function (d) {
				return { id: d.QdocId, code: d.Code, title: d.DocTitle, proc: d.ProcCode || "", cat: fnText("qdCat" + d.Cat),
					rev: fnText("qdRev", [d.Rev]), status: d.Status, statusText: fnText("qdSt" + d.Status),
					state: QualityModel.statusState(d.Status), eff: date(d.EffDate), next: date(d.NextReview),
					late: !!d.ReviewLate };
			});
		},

		/** Talep KPI'ları: Yeni, Kabul edildi, bu yıl Tamamlandı, bu yıl Reddedildi. */
		/** @returns {string} yyyy-MM-dd: zaman damgasının yerel günü; tarih alanı olduğu gibi */
		localDay: localDay,

		crKpis: function (aCrs, oToday, fnText) {
			var sYear = String((oToday || new Date()).getFullYear());
			var bYear = function (c) { return localDay(c.DecAt || c.CreatedAt).slice(0, 4) === sYear; };
			return [
				{ key: "N", label: fnText("qcKpiNew"), value: int(count(aCrs, function (c) { return c.Status === "N"; })),
					note: fnText("qcKpiNewNote"), state: "warn" },
				{ key: "A", label: fnText("qcKpiAcc"), value: int(count(aCrs, function (c) { return c.Status === "A"; })),
					note: fnText("qcKpiAccNote"), state: "neutral" },
				{ key: "C", label: fnText("qcKpiDone"), value: int(count(aCrs, function (c) { return c.Status === "C" && bYear(c); })),
					note: fnText("qcKpiYear"), state: "neutral" },
				{ key: "R", label: fnText("qcKpiRej"), value: int(count(aCrs, function (c) { return c.Status === "R" && bYear(c); })),
					note: fnText("qcKpiYear"), state: "neutral" }
			];
		},

		/** Onay grafikleri: duruma göre (D, P, L), dokümana göre bekleyen, son 12 ay onaylanan. */
		ackCharts: function (aAcks, oToday, fnText) {
			var a = aAcks || [];
			var oNow = oToday || new Date();
			var byStatus = ["D", "P", "L"].map(function (k) {
				return { key: k, value: count(a, function (x) { return x.StatusShown === k; }), text: fnText("qaSt" + k) };
			});
			var byDoc = group(a.filter(function (x) { return x.Status !== "D"; }), function (x) { return x.QdocCode; })
				.sort(function (p, q) { return q.value - p.value; });
			var byMonth = [];
			for (var i = 11; i >= 0; i--) {
				var oM = new Date(oNow.getFullYear(), oNow.getMonth() - i, 1);
				var sKey = ym(oM);
				byMonth.push({ key: sKey, text: MONTH.format(oM),
					value: count(a, function (x) { return x.Status === "D" && localDay(x.AckAt).slice(0, 7) === sKey; }) });
			}
			return { byStatus: byStatus, byDoc: byDoc, byMonth: byMonth };
		},

		/** Revizyon özeti; akışın nihai sürümüyle yürürlüğe girende (on_final, talepsiz) özet boştur → "Nihai sürüm". */
		revSummary: function (sSummary, fnText) {
			return sSummary || fnText("qdRevFinal");
		},

		/** Doküman kodu ipucu: kategori öneki (PR-, TL- …). */
		codeHint: function (sCat) {
			return sCat ? sCat + "-" : "";
		},

		/** Kategori seçenekleri (ZDH_QDOC_CAT). */
		catOptions: function (fnText) {
			return CATS.map(function (k) { return { key: k, text: fnText("qdCat" + k) }; });
		}
	};
	return QualityModel;
});
