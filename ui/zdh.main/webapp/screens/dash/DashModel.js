sap.ui.define([
	"sap/ui/core/format/NumberFormat",
	"sap/ui/core/format/DateFormat",
	"zdh/lib/chartOptions"
], function (NumberFormat, DateFormat, chartOptions) {
	"use strict";

	var GB = Math.pow(1024, 3);
	var TILES = [
		{ key: "DOCS", label: "dashKpiDocs", target: "explorer", color: "" },
		{ key: "BYTES", label: "dashKpiBytes", target: "repos", color: "#7858FF" },
		{ key: "UPLM", label: "dashKpiUplm", target: "reports", color: "" },
		{ key: "PEND", label: "dashKpiPend", target: "tasks", color: "#E9730C" },
		{ key: "SLA", label: "flKpiSla", target: "flows", color: "#E9730C" },
		{ key: "MISS", label: "dashKpiMiss", target: "doctypes", color: "#D20A0A" }
	];
	var SLA_TARGET = 95;
	// Prototip "flows" renkleri (FlowsModel.COLORS ile aynı).
	var SLA_COLORS = { O: "#3BB27B", R: "#E9B10C", L: "#AA0808" };
	var ICONS = { CREATE: "sap-icon://upload", NEWVER: "sap-icon://upload", UPDATE: "sap-icon://edit",
		TRASH: "sap-icon://delete", DELETE: "sap-icon://delete", RESTORE: "sap-icon://undo" };

	function integer(n) {
		return NumberFormat.getIntegerInstance({ groupingEnabled: true }).format(Math.round(n));
	}
	function decimal(n, iDigits) {
		return NumberFormat.getFloatInstance({ groupingEnabled: true, minFractionDigits: iDigits,
			maxFractionDigits: iDigits }).format(n);
	}
	function percentChange(nNow, nBefore) {
		var n = (nNow - nBefore) / nBefore * 100;
		return (n >= 0 ? "+" : "") + decimal(n, 1) + "%";
	}
	function round1(n) {
		return Math.round(n * 10) / 10;
	}
	function sumBy(aRows, fnKey, sField) {
		var m = {};
		aRows.forEach(function (o) {
			var k = fnKey(o);
			m[k] = (m[k] || 0) + Number(o[sField] || 0);
		});
		return m;
	}

	/**
	 * Gösterge paneli verisinin ekrana hazırlanması (saf işlevler; OData'dan bağımsız).
	 * Metinler fnText(anahtar, [değişkenler]) ile alınır.
	 */
	var DashModel = {
		/** @returns {string} kullanıcının yerel bugünü YYYY-MM-DD */
		today: function () {
			var d = new Date();
			return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
		},

		/**
		 * KPI kutucukları. Her KPI'nın son görüntüsü değer, tarihe göre son 12 görüntüsü kıvılcım grafiktir.
		 * @param {object[]} aSnap ZC_DH_KpiSnap satırları {SnapDate, Kpi, Value}
		 * @param {function} fnText i18n
		 * @returns {object[]} {key, label, value, note, tone, spark, sparkColor, target}; veri yoksa value "" ve spark null
		 */
		kpiTiles: function (aSnap, fnText, oLive) {
			var mSeries = {};
			(aSnap || []).slice().sort(function (a, b) {
				return a.SnapDate < b.SnapDate ? -1 : 1;
			}).forEach(function (o) {
				(mSeries[o.Kpi] = mSeries[o.Kpi] || []).push({ date: o.SnapDate, value: Number(o.Value) });
			});
			function last(sKpi) {
				var a = mSeries[sKpi];
				return a ? a[a.length - 1].value : undefined;
			}
			function previous(sKpi) {
				// Geçen ayın son görüntüsü (son görüntüden önceki aydaki en son satır).
				var a = mSeries[sKpi] || [], sMonth, i;
				if (!a.length) {
					return undefined;
				}
				sMonth = a[a.length - 1].date.slice(0, 7);
				for (i = a.length - 1; i >= 0; i--) {
					if (a[i].date.slice(0, 7) < sMonth) {
						return a[i].value;
					}
				}
				return undefined;
			}
			var oL = oLive || {};
			return TILES.map(function (t) {
				var n = last(t.key), nPrev = previous(t.key), sValue = "", sNote = "", sTone = "None";
				// Akış ve görev sayıları canlıdır (prototip dash): varsa servis değeri gece görüntüsünün yerine.
				var nLive = t.key === "PEND" ? oL.pend : t.key === "SLA" ? oL.sla : undefined;
				var aSpark = mSeries[t.key] ? mSeries[t.key].slice(-12).map(function (o) { return o.value; }) : null;
				if (nLive !== undefined && nLive !== null) {
					n = Number(nLive);
				}
				if (n !== undefined) {
					switch (t.key) {
						case "PEND":
							sValue = integer(n);
							sNote = oL.late !== undefined ? fnText("dashNotePend", [integer(oL.late)]) : "";
							sTone = oL.late > 0 ? "Warning" : "None";
							break;
						case "SLA":
							sValue = fnText("flPct", [decimal(n, 1)]);
							sNote = fnText("flTarget", [String(SLA_TARGET)]);
							sTone = n < SLA_TARGET ? "Warning" : "Good";
							break;
						case "BYTES":
							sValue = n >= 1024 * GB ? decimal(n / (1024 * GB), 2) + " TB" : integer(n / GB) + " GB";
							sNote = nPrev ? fnText("dashNoteBytes", [percentChange(n, nPrev)]) : "";
							break;
						case "UPLM":
							sValue = integer(n);
							sNote = nPrev !== undefined ? fnText("dashNoteUplm", [integer(nPrev)]) : "";
							break;
						case "MISS":
							sValue = integer(n);
							sNote = last("DOCS") ? fnText("dashNoteMiss", [decimal(n / last("DOCS") * 100, 2)]) : "";
							sTone = n > 0 ? "Error" : "Success";
							break;
						default:
							sValue = integer(n);
							sNote = last("UPLM") !== undefined ? fnText("dashNoteDocs", [integer(last("UPLM"))]) : "";
					}
				}
				return {
					key: t.key, label: fnText(t.label), value: sValue, note: sNote, tone: sTone, target: t.target,
					sparkColor: t.color, spark: aSpark
				};
			});
		},

		/**
		 * Akış durumu (prototip c-flow): açık örnekler akış başına Zamanında / Riskte / Gecikmiş.
		 * @param {object[]} aInst ZC_DH_FlowInstance satırları {FlowName, Status, SlaState}
		 * @param {function} fnText i18n
		 * @returns {object|null} yığılmış çubuk seçeneği; açık örnek yoksa null
		 */
		flowStatus: function (aInst, fnText) {
			var aFlows = [], m = {};
			(aInst || []).filter(function (i) { return i.Status === "R"; }).forEach(function (i) {
				if (!m[i.FlowName]) {
					m[i.FlowName] = { O: 0, R: 0, L: 0 };
					aFlows.push(i.FlowName);
				}
				m[i.FlowName][SLA_COLORS[i.SlaState] ? i.SlaState : "O"]++;
			});
			if (!aFlows.length) {
				return null;
			}
			var oOption = chartOptions.stackedBar(aFlows, [["O", "flOnTime"], ["R", "flRisk"], ["L", "flLate"]].map(function (a) {
				return { name: fnText(a[1]), color: SLA_COLORS[a[0]], data: aFlows.map(function (f) { return m[f][a[0]]; }) };
			}));
			// Akış adları uzun: hepsi görünsün, sütun genişliğinde satır kırılsın.
			oOption.xAxis.axisLabel = { interval: 0, width: 110, overflow: "break" };
			return oOption;
		},

		/**
		 * İçerik sunucusu yanıt süresi: gün (DD.MM) × sunucu ortalama ms; ölçüm olmayan gün boşluk.
		 * @param {object[]} aRows ZC_DH_RptServerMs {StatDate, ServerId, AvgMs}
		 * @returns {object|null} chartOptions.line seçeneği; satır yoksa null (kart gizlenir)
		 */
		serverMs: function (aRows) {
			if (!aRows || !aRows.length) {
				return null;
			}
			var mCell = {}, aDays = [], aServers = [];
			aRows.forEach(function (o) {
				var sDay = String(o.StatDate).slice(0, 10);
				if (aDays.indexOf(sDay) < 0) { aDays.push(sDay); }
				if (aServers.indexOf(o.ServerId) < 0) { aServers.push(o.ServerId); }
				mCell[o.ServerId + "|" + sDay] = Number(o.AvgMs);
			});
			aDays.sort();
			aServers.sort();
			return chartOptions.line(aDays.map(function (d) { return d.slice(8, 10) + "." + d.slice(5, 7); }),
				aServers.map(function (sSrv) {
					return { name: sSrv, data: aDays.map(function (d) {
						var n = mCell[sSrv + "|" + d];
						return n === undefined ? null : n;
					}) };
				}), { unit: "ms" });
		},

		/**
		 * @param {string} sToday YYYY-MM-DD (kullanıcının bugünü)
		 * @returns {object[]} bu ay dahil son 12 ay {key: "YYYYMM", label: kısa ay adı (arayüz dili)}
		 */
		months: function (sToday) {
			var oFormat = DateFormat.getDateInstance({ pattern: "MMM" }),
				iYear = Number(sToday.slice(0, 4)), iMonth = Number(sToday.slice(5, 7)) - 1, a = [], i, d;
			for (i = 11; i >= 0; i--) {
				d = new Date(iYear, iMonth - i, 1);
				a.push({ key: String(d.getFullYear()) + String(d.getMonth() + 1).padStart(2, "0"), label: oFormat.format(d) });
			}
			return a;
		},

		/**
		 * Aylık giriş, depo kırılımı (bin belge, bir ondalık); seriler toplama göre azalan.
		 * @param {object[]} aRows ZC_DH_RptVolume {Month, RepoId, Doctype, DocCount}
		 * @param {object[]} aMonths months() sonucu
		 * @returns {{categories: string[], series: object[]}} chartOptions.stackedBar girdisi
		 */
		monthly: function (aRows, aMonths) {
			var mCell = sumBy(aRows, function (o) { return o.RepoId + "|" + o.YearMonth; }, "DocCount"),
				mTotal = sumBy(aRows, function (o) { return o.RepoId; }, "DocCount");
			return {
				categories: aMonths.map(function (m) { return m.label; }),
				series: Object.keys(mTotal).sort(function (a, b) {
					return mTotal[b] - mTotal[a];
				}).map(function (sRepo) {
					return { name: sRepo, data: aMonths.map(function (m) {
						return round1((mCell[sRepo + "|" + m.key] || 0) / 1000);
					}) };
				})
			};
		},

		/**
		 * @param {object[]} aRows ZC_DH_RptRepo {RepoId, Bytes}
		 * @param {object} mNames depo kodu → ad
		 * @returns {{items: object[], totalTb: string}} chartOptions.donut girdisi (GB) ve toplam (TB)
		 */
		repoDonut: function (aRows, mNames) {
			var nTotal = 0;
			var aItems = aRows.map(function (o) {
				nTotal += Number(o.Bytes || 0);
				return { name: o.RepoId + (mNames && mNames[o.RepoId] ? " · " + mNames[o.RepoId] : ""),
					value: Math.round(Number(o.Bytes || 0) / GB) };
			});
			return { items: aItems, totalTb: decimal(nTotal / (1024 * GB), 2) };
		},

		/**
		 * Sektör × belge türü (bin belge); sektörler ada göre, türler toplama göre azalan.
		 * @param {object[]} aRows ZC_DH_RptSector {SectorId, SectorText, Doctype, DocCount}
		 * @param {object} mTypeNames tür kodu → ad
		 * @returns {{categories: string[], series: object[]}} yatay chartOptions.stackedBar girdisi
		 */
		sectorMatrix: function (aRows, mTypeNames) {
			var mSector = {}, mCell = sumBy(aRows, function (o) { return o.SectorId + "|" + o.Doctype; }, "DocCount"),
				mType = sumBy(aRows, function (o) { return o.Doctype; }, "DocCount");
			aRows.forEach(function (o) {
				mSector[o.SectorId] = o.SectorText || o.SectorId;
			});
			var aSectors = Object.keys(mSector).sort(function (a, b) {
				return mSector[a].localeCompare(mSector[b]);
			});
			return {
				categories: aSectors.map(function (s) { return mSector[s]; }),
				series: Object.keys(mType).sort(function (a, b) {
					return mType[b] - mType[a];
				}).map(function (sType) {
					return { name: (mTypeNames && mTypeNames[sType]) || sType, data: aSectors.map(function (s) {
						return round1((mCell[s + "|" + sType] || 0) / 1000);
					}) };
				})
			};
		},

		/**
		 * Son etkinlik listesi: en yeni 6 kayıt.
		 * @param {object[]} aRows ZC_DH_RecentActivity
		 * @param {function} fnText i18n (act_<EYLEM>; bilinmeyen eylem kodun kendisi)
		 * @returns {object[]} {id, icon, title, sub, time}
		 */
		activity: function (aRows, fnText) {
			var oTime = DateFormat.getTimeInstance({ pattern: "HH:mm" });
			return (aRows || []).slice().sort(function (a, b) {
				return a.Ts < b.Ts ? 1 : -1;
			}).slice(0, 6).map(function (o) {
				var sAction = ICONS[o.Action] ? fnText("act_" + o.Action) : o.Action;
				return { id: o.LogId, docId: o.DocId, icon: ICONS[o.Action] || "sap-icon://show",
					title: (o.ActorName || o.Actor) + " · " + sAction, sub: o.Title || "",
					time: oTime.format(new Date(o.Ts)) };
			});
		}
	};
	return DashModel;
});
