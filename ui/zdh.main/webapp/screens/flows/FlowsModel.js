sap.ui.define([
	"sap/ui/core/format/NumberFormat",
	"zdh/lib/chartOptions"
], function (NumberFormat, chartOptions) {
	"use strict";

	// Prototip "flows" renkleri: Zamanında, Riskte, Gecikmiş.
	var COLORS = { onTime: "#3BB27B", risk: "#E9B10C", late: "#AA0808" };
	var SLA_TARGET = 95;
	var SLA = { O: ["flOnTime", "Success"], R: ["flRisk", "Warning"], L: ["flLate", "Error"] };
	var FLOW_STATE = { P: "Success", D: "Indication06", O: "None" };
	// Kuyruk satırı durumu (ZDH_WF_QUEUE-STATUS): W bekliyor, R çalışıyor, D bitti, E hata, S atlandı.
	var QUEUE_STATE = { W: "Information", R: "Information", D: "Success", E: "Error", S: "Warning" };

	function num(v) {
		var n = Number(v);
		return isNaN(n) ? 0 : n;
	}
	function dec1(n) {
		return NumberFormat.getFloatInstance({ groupingEnabled: true, minFractionDigits: 1, maxFractionDigits: 1 }).format(n);
	}
	function int(n) {
		return NumberFormat.getIntegerInstance({ groupingEnabled: true }).format(n);
	}

	/**
	 * Akış izleme ekranının saf hesapları (prototip "flows"). fnText(sKey, aArgs) i18n metni verir.
	 * @namespace zdh.main.screens.flows.FlowsModel
	 */
	var FlowsModel = {
		COLORS: COLORS,

		/** "19,6 sa"; 0 ya da boş → "—". */
		hoursText: function (v, fnText) {
			return num(v) ? fnText("flHours", [dec1(num(v))]) : "—";
		},

		/** "%92,4"; 0 ya da boş → "—". */
		pctText: function (v, fnText) {
			return num(v) ? fnText("flPct", [dec1(num(v))]) : "—";
		},

		/** Dört KPI: açık akış, ortalama süre, SLA uyumu (hedef %95), gecikmiş adım. */
		kpiTiles: function (oKpi, fnText) {
			var o = oKpi || {}, bData = !!oKpi;
			var nSla = num(o.SlaPct), nLate = num(o.LateSteps);
			return [
				{ key: "OPEN", label: fnText("flKpiOpen"), value: bData ? int(num(o.OpenCount)) : "",
					note: bData ? fnText("flStartedToday", [int(num(o.StartedToday))]) : "", tone: "None" },
				{ key: "AVG", label: fnText("flKpiAvg"), value: bData ? FlowsModel.hoursText(o.AvgHours, fnText) : "",
					note: bData ? fnText("flLast30") : "", tone: "None" },
				{ key: "SLA", label: fnText("flKpiSla"), value: bData ? FlowsModel.pctText(nSla, fnText) : "",
					note: fnText("flTarget", [String(SLA_TARGET)]), tone: !bData || !nSla ? "None" : nSla < SLA_TARGET ? "Warning" : "Good" },
				{ key: "LATE", label: fnText("flKpiLate"), value: bData ? int(nLate) : "",
					note: o.TopLateStep ? fnText("flTopLate", [o.TopLateStep]) : "", tone: nLate > 0 ? "Error" : "None" }
			];
		},

		/** Darboğaz: adım başına Zamanında / Riskte / Gecikmiş; en çok geciken en üstte. */
		bottleneckOption: function (aRows, fnText) {
			var a = (aRows || []).slice().sort(function (x, y) {
				return num(x.Late) - num(y.Late) || num(x.Risk) - num(y.Risk);
			});
			var fnCol = function (s) { return a.map(function (r) { return num(r[s]); }); };
			return chartOptions.stackedBar(a.map(function (r) { return r.StepName; }), [
				{ name: fnText("flOnTime"), data: fnCol("OnTime"), color: COLORS.onTime },
				{ name: fnText("flRisk"), data: fnCol("Risk"), color: COLORS.risk },
				{ name: fnText("flLate"), data: fnCol("Late"), color: COLORS.late }
			], { horizontal: true });
		},

		/** Son 30 gün: başlatılan (alanlı) ve tamamlanan. fnDay gün etiketini verir. */
		dailyOption: function (aRows, fnText, fnDay) {
			var a = (aRows || []).slice().sort(function (x, y) { return x.StatDate < y.StatDate ? -1 : 1; });
			return chartOptions.line(a.map(function (r) { return fnDay(r.StatDate); }), [
				{ name: fnText("flStarted"), data: a.map(function (r) { return num(r.Started); }), area: true },
				{ name: fnText("flCompleted"), data: a.map(function (r) { return num(r.Completed); }) }
			]);
		},

		/**
		 * Akış tanımları: akış başına bir satır (son sürüm, durumu); açık / süre / SLA yayındaki sürümden.
		 * @param {object[]} aFlows ZC_DH_Flow satırları (tüm sürümler)
		 * @param {function} fnText metin
		 * @returns {object[]} satırlar
		 */
		flowRows: function (aFlows, fnText) {
			var mBy = {};
			(aFlows || []).forEach(function (f) { (mBy[f.FlowId] = mBy[f.FlowId] || []).push(f); });
			return Object.keys(mBy).sort().map(function (sId) {
				var a = mBy[sId].sort(function (x, y) { return x.Ver - y.Ver; });
				var oLast = a[a.length - 1];
				var oPub = a.filter(function (f) { return f.Status === "P"; })[0] || oLast;
				return {
					id: sId, name: oLast.Name, ver: "v" + oLast.Ver, verNo: oLast.Ver, status: oLast.Status,
					sub: sId + " · " + String(oLast.Doctypes || "").split(",").filter(Boolean).join(", "),
					statusText: fnText("flStatus" + oLast.Status), statusState: FLOW_STATE[oLast.Status] || "None",
					running: num(oPub.Running), avg: FlowsModel.hoursText(oPub.AvgHours, fnText),
					sla: FlowsModel.pctText(oPub.SlaPct, fnText)
				};
			});
		},

		/** Açık örnekler: SLA hapı (tamamlanan yeşil), bekleme, kısa kimlik (GUID'in son 8 hanesi). */
		instanceRows: function (aInst, fnText) {
			// AgeHours sanal alandır; sunucu ona göre sıralayamaz, sıralama burada (en eski önce).
			return (aInst || []).slice().sort(function (a, b) {
				return (Number(b.AgeHours) || 0) - (Number(a.AgeHours) || 0);
			}).map(function (i) {
				var aSla = i.Status === "C" ? ["flDone", "Success"] : SLA[i.SlaState] || SLA.O;
				return Object.assign({}, i, {
					short: String(i.InstId).replace(/-/g, "").slice(-8).toUpperCase(),
					age: FlowsModel.hoursText(i.AgeHours, fnText),
					slaText: fnText(aSla[0]), slaState: aSla[1],
					late: i.Status === "R" && i.SlaState === "L"
				});
			});
		},

		/**
		 * Örneğin sistem adımları (ZC_DH_WfQueue): güncel tur önce, turda en yeni satır önce.
		 * canRetry: E satırı; yeniden dene ve atla yalnız bunlarda sunulur (son kararı arka uç verir, 190).
		 * @param {object[]} aRows kuyruk satırları
		 * @param {function} fnText metin
		 * @param {function} [fnTime] zaman damgası biçimi
		 * @returns {object[]} satırlar
		 */
		queueRows: function (aRows, fnText, fnTime) {
			var fnT = fnTime || function (s) { return s ? String(s) : ""; };
			return (aRows || []).slice().sort(function (a, b) {
				return num(b.Round) - num(a.Round) || (a.CreatedAt < b.CreatedAt ? 1 : a.CreatedAt > b.CreatedAt ? -1 : 0);
			}).map(function (q) {
				return Object.assign({}, q, {
					step: q.StepName || q.StepId,
					statusText: QUEUE_STATE[q.Status] ? fnText("flQSt" + q.Status) : String(q.Status || ""),
					statusState: QUEUE_STATE[q.Status] || "None",
					attempts: String(num(q.Attempts)),
					error: q.LastError || "",
					nextAt: fnT(q.NextAt),
					finishedAt: fnT(q.FinishedAt),
					canRetry: q.Status === "E"
				});
			});
		},

		/** Örnek değişkenleri (ZC_DH_WfVar): ada göre; boş değer "—". */
		varRows: function (aRows) {
			return (aRows || []).slice().sort(function (a, b) { return a.Name < b.Name ? -1 : a.Name > b.Name ? 1 : 0; })
				.map(function (v) {
					return { Name: v.Name, Value: v.Value, value: v.Value === "" || v.Value === null || v.Value === undefined ? "—" : v.Value };
				});
		},

		/**
		 * İzin listesi anahtarı (FM ya da sınıf adı): arka uç yalnız büyük harfli, boşluksuz adı kabul eder.
		 * @param {string} s girilen ad
		 * @returns {string} büyük harf, boşluksuz
		 */
		allowName: function (s) {
			return String(s || "").replace(/\s+/g, "").toUpperCase();
		}
	};
	return FlowsModel;
});
