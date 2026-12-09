sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	Opa5.createPageObjects({
		onTheReports: {
			actions: {
				iSelectReport: function (sKey) {
					return this.waitFor({
						controlType: "sap.m.StandardListItem",
						matchers: function (oItem) {
							return oItem.data("report") === sKey && !!oItem.getDomRef();
						},
						actions: new Press(),
						errorMessage: "Rapor yok: " + sKey
					});
				},
				iOpenHash: function (sHash) {
					return this.waitFor({
						success: function () {
							Opa5.getWindow().location.hash = sHash;
						}
					});
				},
				iSubscribe: function () {
					this.waitFor({
						id: /reportSubscribe$/,
						actions: new Press(),
						errorMessage: "Abone ol düğmesi yok"
					});
					return this.waitFor({
						id: /subSave$/,
						searchOpenDialogs: true,
						actions: new Press(),
						errorMessage: "Abonelik penceresi açılmadı"
					});
				}
			},
			assertions: {
				iSeeReport: function (sKey) {
					return this.waitFor({
						id: /reportList$/,
						check: function (aLists) {
							var oSel = aLists[0].getSelectedItem();
							return !!oSel && oSel.data("report") === sKey;
						},
						success: function () {
							Opa5.assert.ok(true, "seçili rapor " + sKey);
						},
						errorMessage: "Seçili rapor " + sKey + " değil"
					});
				},
				iSeeChart: function () {
					return this.waitFor({
						id: /reportChart$/,
						check: function (aCharts) {
							var o = aCharts[0].getOption();
							return !!o && o.series.length > 0 && !!aCharts[0].getDomRef();
						},
						success: function () {
							Opa5.assert.ok(true, "grafik çizildi");
						},
						errorMessage: "Rapor grafiği yok"
					});
				},
				iSeeSeriesCount: function (iCount) {
					return this.waitFor({
						id: /reportChart$/,
						check: function (aCharts) {
							var o = aCharts[0].getOption();
							return !!o && o.series.length === iCount;
						},
						success: function () {
							Opa5.assert.ok(true, iCount + " seri");
						},
						errorMessage: "Grafikte " + iCount + " seri yok"
					});
				},
				iSeeSubscriptions: function (sReport, iCount) {
					var iFound = -1;
					return this.waitFor({
						id: /reportsPage$/,
						check: function (aPages) {
							aPages[0].getModel("rpt").bindList("/ReportSub", null, null, null, { $$groupId: "$direct" })
								.requestContexts(0, 100).then(function (aCtx) {
									iFound = aCtx.filter(function (c) { return c.getProperty("Report") === sReport; }).length;
								});
							return iFound === iCount;
						},
						success: function () {
							Opa5.assert.ok(true, sReport + " için " + iCount + " abonelik");
						},
						errorMessage: sReport + " için " + iCount + " abonelik yok"
					});
				},
				iSeeTableRows: function (iMin, sFirstColumn) {
					return this.waitFor({
						id: /reportTable$/,
						check: function (aTables) {
							var oTable = aTables[0];
							return oTable.getItems().length >= iMin &&
								(!sFirstColumn || oTable.getColumns()[0].getHeader().getText() === sFirstColumn);
						},
						success: function () {
							Opa5.assert.ok(true, "tablo en az " + iMin + " satır");
						},
						errorMessage: "Rapor tablosu beklenen gibi değil"
					});
				}
			}
		}
	});
});
