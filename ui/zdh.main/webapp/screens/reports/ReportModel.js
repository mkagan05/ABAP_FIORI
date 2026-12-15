sap.ui.define([
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/ui/core/format/NumberFormat",
	"sap/ui/core/format/DateFormat",
	"zdh/lib/chartOptions",
	"zdh/main/screens/dash/DashModel"
], function (Filter, FilterOperator, NumberFormat, DateFormat, chartOptions, DashModel) {
	"use strict";

	var GB = Math.pow(1024, 3);

	/**
	 * Raporlar (prototip "reports"): sıra, başlık/ipucu anahtarları, abonelik kodu (ZDH_RPT_SUB-REPORT,
	 * ZCL_DH_MAIL), okunan varlık kümeleri. admin: arka uç yalnız ZDH_APP 02 yetkilisine veri döndürür.
	 */
	var REPORTS = [
		{ key: "vol", code: "VOLUME", sets: ["RptVolume", "RptRepo"] },
		{ key: "stor", code: "REPO", sets: ["KpiSnap", "RptRepo"] },
		{ key: "unit", code: "UNIT", sets: ["RptUnit"] },
		{ key: "act", code: "ACTIVITY", sets: ["RptActivity", "RptActivityUser"], admin: true },
		{ key: "sla", code: "", sets: ["RptSla"] },
		{ key: "qual", code: "QUALITY", sets: ["RptQuality"] },
		{ key: "ret", code: "RETENTION", sets: ["RptRetention"] },
		{ key: "sec", code: "SECURITY", sets: ["RptSecurity"], admin: true }
	].map(function (r) {
		var sCap = r.key.charAt(0).toUpperCase() + r.key.slice(1);
		r.title = "rpt" + sCap;
		r.hint = "rpt" + sCap + "Hint";
		return r;
	});

	function find(sKey) {
		return REPORTS.filter(function (r) { return r.key === sKey; })[0];
	}
	function num(v) {
		return Number(v || 0);
	}
	function round1(n) {
		return Math.round(n * 10) / 10;
	}
	function sumBy(aRows, fnKey, fnValue) {
		var m = {};
		aRows.forEach(function (o) {
			var k = fnKey(o);
			m[k] = (m[k] || 0) + fnValue(o);
		});
		return m;
	}
	function typeName(oCtx, s) {
		return (oCtx.typeNames && oCtx.typeNames[s]) || s;
	}
	function monthLabel(sYyyymm) {
		return DateFormat.getDateInstance({ pattern: "MMM yyyy" }).format(new Date(+sYyyymm.slice(0, 4), +sYyyymm.slice(4) - 1, 1));
	}
	/** @returns {object[]} bugünden sonraki n ay {key, label} */
	function nextMonths(sToday, n) {
		var oFormat = DateFormat.getDateInstance({ pattern: "MMM" }), a = [], i, d;
		for (i = 1; i <= n; i++) {
			d = new Date(+sToday.slice(0, 4), +sToday.slice(5, 7) - 1 + i, 1);
			a.push({ key: "", label: oFormat.format(d) });
		}
		return a;
	}
	function years(oData) {
		var m = {};
		(oData.RptRetention || []).forEach(function (o) { m[o.CalYear] = true; });
		return Object.keys(m).sort();
	}
	function storageGb(oData, aMonths) {
		var mLast = {};
		(oData.KpiSnap || []).filter(function (o) { return o.Kpi === "BYTES"; }).sort(function (a, b) {
			return a.SnapDate < b.SnapDate ? -1 : 1;
		}).forEach(function (o) {
			mLast[o.SnapDate.slice(0, 4) + o.SnapDate.slice(5, 7)] = Math.round(num(o.Value) / GB);
		});
		return aMonths.map(function (m) { return m.key in mLast ? mLast[m.key] : null; });
	}

	var COLUMNS = {
		vol: [["repo", "rptColRepo", "string"], ["docs", "rptColDocs", "number"], ["gb", "rptColGb", "number"],
			["growth", "rptColGrowth", "percent"]],
		unit: [["unit", "rptColUnit", "string"], ["docs", "rptColDocs", "number"], ["month", "rptColMonth", "number"]],
		act: [["user", "rptColUser", "string"], ["views", "rptColViews", "number"], ["downloads", "rptColDownloads", "number"],
			["uploads", "rptColUploads", "number"]],
		qual: [["type", "rptColType", "string"], ["docs", "rptColDocs", "number"], ["missing", "rptColMissing", "number"],
			["ratio", "rptColRatio", "percent"]],
		sec: [["month", "rptColPeriod", "string"], ["denied", "rptColDenied", "number"]],
		sla: [["step", "rptColStep", "string"], ["avg", "rptColAvgH", "number"], ["sla", "rptColSlaH", "number"],
			["late", "rptColLate", "percent"]]
	};
	COLUMNS.stor = COLUMNS.vol;

	var ReportModel = {
		REPORTS: REPORTS,

		/** @returns {object[]} kullanıcının görebileceği raporlar */
		visible: function (bAdmin) {
			return REPORTS.filter(function (r) { return bAdmin || !r.admin; });
		},

		/** @returns {string} karmadaki r= değeri (ekran anahtarı ya da abonelik kodu) → rapor; bilinmiyorsa "vol" */
		/**
		 * Depolama grafiği için KPI görüntülerinin alt sınırı: içinde bulunulan aydan 11 ay önceki ayın ilk günü.
		 * @param {string} sToday YYYY-MM-DD
		 * @returns {string} YYYY-MM-DD
		 */
		snapFrom: function (sToday) {
			var iMonth = Number(sToday.slice(0, 4)) * 12 + Number(sToday.slice(5, 7)) - 1 - 11;
			return String(Math.floor(iMonth / 12)) + "-" + String(iMonth % 12 + 1).padStart(2, "0") + "-01";
		},

		keyFromParam: function (s) {
			var o = REPORTS.filter(function (r) { return r.key === s || (r.code && r.code === s); })[0];
			return o ? o.key : "vol";
		},

		sets: function (sKey) {
			return find(sKey).sets.slice();
		},

		/**
		 * Aylık bileşik büyümeyle tahmin: ilk pozitif değerden son değere.
		 * @param {number[]} aActual gerçekleşen (null olabilir)
		 * @param {number} nAhead tahmin edilecek ay
		 * @returns {number[]} tahminler; iki pozitif nokta yoksa []
		 */
		forecast: function (aActual, nAhead) {
			var a = (aActual || []).map(function (v, i) { return { i: i, v: v }; }).filter(function (o) { return o.v > 0; });
			if (a.length < 2) {
				return [];
			}
			var oFirst = a[0], oLast = a[a.length - 1],
				g = Math.pow(oLast.v / oFirst.v, 1 / (oLast.i - oFirst.i)), aOut = [], i;
			for (i = 1; i <= nAhead; i++) {
				aOut.push(Math.round(oLast.v * Math.pow(g, i)));
			}
			return aOut;
		},

		/**
		 * Süzgeç çubuğu → OData süzgeçleri (yalnız eq). Dönem "12" arka ucun varsayılanıdır (bu ay dahil
		 * son 12 ay) ve gönderilmez; "6" son 6 ay, "y" bu yıl.
		 * @param {object} oUi {period, sector, repo, doctype}
		 * @param {string} sToday YYYY-MM-DD
		 * @returns {sap.ui.model.Filter[]} süzgeçler
		 */
		filterFor: function (oUi, sToday) {
			var a = [], sTo = sToday.slice(0, 4) + sToday.slice(5, 7), sFrom;
			if (oUi.period === "6") {
				sFrom = DashModel.months(sToday)[6].key;
			} else if (oUi.period === "y") {
				sFrom = sToday.slice(0, 4) + "01";
			}
			if (sFrom) {
				a.push(new Filter("FromMonth", FilterOperator.EQ, sFrom), new Filter("ToMonth", FilterOperator.EQ, sTo));
			}
			[["sector", "SectorId"], ["repo", "RepoId"], ["doctype", "Doctype"]].forEach(function (p) {
				if (oUi[p[0]]) {
					a.push(new Filter(p[1], FilterOperator.EQ, oUi[p[0]]));
				}
			});
			return a;
		},

		/** @returns {object[]} tablo sütunları {key, label, type: string|number|percent} */
		columns: function (sKey, oData, fnText) {
			if (sKey === "ret") {
				return [{ key: "type", label: fnText("rptColType"), type: "string" }].concat(years(oData).map(function (y) {
					return { key: "y" + y, label: y, type: "number" };
				}));
			}
			return (COLUMNS[sKey] || []).map(function (c) {
				return { key: c[0], label: fnText(c[1]), type: c[2] };
			});
		},

		/** @returns {object[]} tablo satırları (ham değerler; biçim format() ile) */
		rows: function (sKey, oData, oCtx) {
			switch (sKey) {
				case "vol":
				case "stor":
					return (oData.RptRepo || []).map(function (o) {
						return { repo: o.RepoId + (oCtx.repoNames && oCtx.repoNames[o.RepoId] ? " " + oCtx.repoNames[o.RepoId] : ""),
							docs: num(o.DocCount), gb: round1(num(o.Bytes) / GB), growth: num(o.GrowthPct) };
					});
				case "unit":
					return (oData.RptUnit || []).map(function (o) {
						return { unit: (o.SectorText || "") + " / " + (o.OrgText || ""), docs: num(o.DocCount), month: num(o.MonthCount) };
					});
				case "act":
					return (oData.RptActivityUser || []).map(function (o) {
						return { user: o.Name || o.Uname, views: num(o.Views), downloads: num(o.Downloads), uploads: num(o.Uploads) };
					});
				case "qual":
					return (oData.RptQuality || []).map(function (o) {
						return { type: typeName(oCtx, o.Doctype), docs: num(o.DocCount), missing: num(o.Missing), ratio: num(o.Ratio) };
					});
				case "sla":
					return (oData.RptSla || []).map(function (o) {
						return { step: o.StepName, avg: num(o.AvgHours), sla: num(o.SlaHours), late: num(o.LatePct) };
					});
				case "ret":
					var mRow = {};
					(oData.RptRetention || []).forEach(function (o) {
						var r = mRow[o.Doctype] = mRow[o.Doctype] || { type: typeName(oCtx, o.Doctype) };
						r["y" + o.CalYear] = (r["y" + o.CalYear] || 0) + num(o.Destroy) + num(o.Review);
					});
					return Object.keys(mRow).map(function (k) { return mRow[k]; });
				case "sec":
					return (oData.RptSecurity || []).slice().sort(function (a, b) {
						return a.YearMonth < b.YearMonth ? -1 : 1;
					}).map(function (o) {
						return { month: monthLabel(o.YearMonth), denied: num(o.Denied) };
					});
				default:
					return [];
			}
		},

		/** Hücre biçimi: number binlik ayraçlı, percent iki ondalık ("%" yerel konumda). */
		format: function (v, sType) {
			if (v === undefined || v === null || v === "") {
				return "";
			}
			if (sType === "percent") {
				return NumberFormat.getPercentInstance({ minFractionDigits: 2, maxFractionDigits: 2 }).format(v / 100);
			}
			if (sType === "number") {
				return NumberFormat.getFloatInstance({ groupingEnabled: true, maxFractionDigits: 1 }).format(v);
			}
			return String(v);
		},

		/**
		 * @param {string} sKey rapor
		 * @param {object} oData küme adı → satırlar
		 * @param {function} fnText i18n
		 * @param {object} oCtx {today, typeNames, repoNames, capGb}
		 * @returns {object|null} ECharts seçeneği; bilinmeyen rapor için null
		 */
		option: function (sKey, oData, fnText, oCtx) {
			var aMonths = DashModel.months(oCtx.today), aLabels = aMonths.map(function (m) { return m.label; });
			switch (sKey) {
				case "vol":
					var mCell = sumBy(oData.RptVolume || [], function (o) { return o.Doctype + "|" + o.YearMonth; }, function (o) { return num(o.DocCount); }),
						mType = sumBy(oData.RptVolume || [], function (o) { return o.Doctype; }, function (o) { return num(o.DocCount); });
					return chartOptions.stackedBar(aLabels, Object.keys(mType).sort(function (a, b) {
						return mType[b] - mType[a];
					}).map(function (t) {
						return { name: typeName(oCtx, t), data: aMonths.map(function (m) { return round1((mCell[t + "|" + m.key] || 0) / 1000); }) };
					}), { unit: fnText("rptUnitThousand") });
				case "stor":
					var aActual = storageGb(oData, aMonths), aAhead = nextMonths(oCtx.today, 6),
						aFc = ReportModel.forecast(aActual, 6), aSeries;
					aSeries = [{ name: fnText("rptActual"), data: aActual.concat([null, null, null, null, null, null]), area: true },
						{ name: fnText("rptForecast"), dashed: true,
							data: aFc.length ? aActual.map(function (v, i) { return i === 11 ? v : null; }).concat(aFc) : [] }];
					if (oCtx.capGb) {
						aSeries.push({ name: fnText("rptCapacity"), dotted: true, color: "#D20A0A",
							data: aLabels.concat(aAhead).map(function () { return oCtx.capGb; }) });
					}
					return chartOptions.line(aLabels.concat(aAhead.map(function (m) { return m.label; })), aSeries, { unit: "GB" });
				case "unit":
					var mSector = {};
					(oData.RptUnit || []).forEach(function (o) {
						var n = mSector[o.SectorId] = mSector[o.SectorId] || { name: o.SectorText || "", value: 0, children: [] };
						n.value += num(o.DocCount);
						n.children.push({ name: o.OrgText || "", value: num(o.DocCount) });
					});
					return chartOptions.treemap(Object.keys(mSector).map(function (k) { return mSector[k]; }));
				case "act":
					var oDay = DateFormat.getDateInstance({ pattern: "EEE" }), aDays = [], nMax = 1, aCells;
					for (var d = 0; d < 7; d++) {
						aDays.push(oDay.format(new Date(2024, 0, 1 + d)));   // 01.01.2024 Pazartesi
					}
					aCells = (oData.RptActivity || []).map(function (o) {
						var v = num(o.Views) + num(o.Downloads);
						nMax = Math.max(nMax, v);
						return [num(o.HourOfDay), num(o.Weekday) - 1, v];
					});
					return chartOptions.heatmap(Array.from({ length: 24 }, function (x, h) { return String(h); }), aDays, aCells, nMax);
				case "qual":
					var aQ = oData.RptQuality || [];
					return chartOptions.stackedBar(aQ.map(function (o) { return typeName(oCtx, o.Doctype); }),
						[{ name: fnText("rptColRatio"), data: aQ.map(function (o) { return num(o.Ratio); }) }], { horizontal: true, unit: "%" });
				case "ret":
					var aYears = years(oData), mD = {}, mR = {};
					(oData.RptRetention || []).forEach(function (o) {
						mD[o.CalYear] = (mD[o.CalYear] || 0) + num(o.Destroy);
						mR[o.CalYear] = (mR[o.CalYear] || 0) + num(o.Review);
					});
					return chartOptions.stackedBar(aYears, [
						{ name: fnText("rptDestroy"), data: aYears.map(function (y) { return mD[y]; }) },
						{ name: fnText("rptReview"), data: aYears.map(function (y) { return mR[y]; }) }]);
				case "sla":
					var aS = oData.RptSla || [], aHi = [];
					aS.forEach(function (o, i) {
						if (num(o.SlaHours) && num(o.AvgHours) > num(o.SlaHours)) {
							aHi.push(i);
						}
					});
					return chartOptions.barWithStepLine(aS.map(function (o) { return o.StepName; }),
						{ name: fnText("rptColAvgH"), data: aS.map(function (o) { return num(o.AvgHours); }), highlight: aHi },
						{ name: fnText("rptColSlaH"), data: aS.map(function (o) { return num(o.SlaHours); }) }, { unit: fnText("rptUnitHour") });
				case "sec":
					var mDen = {};
					(oData.RptSecurity || []).forEach(function (o) { mDen[o.YearMonth] = num(o.Denied); });
					return chartOptions.line(aLabels, [{ name: fnText("rptColDenied"), area: true, color: "#D20A0A",
						data: aMonths.map(function (m) { return mDen[m.key] || 0; }) }]);
				default:
					return null;
			}
		}
	};
	return ReportModel;
});
