sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	Opa5.createPageObjects({
		onTheDashboard: {
			actions: {
				iPressKpi: function (sKpi) {
					return this.waitFor({
						id: new RegExp("kpi" + sKpi + "$"),
						actions: new Press(),
						errorMessage: "KPI kutucuğu yok: " + sKpi
					});
				},
				iPressMyTask: function (iIndex) {
					return this.waitFor({
						id: /dashTaskList$/,
						check: function (aLists) {
							return aLists[0].getItems().length > iIndex;
						},
						success: function (aLists) {
							aLists[0].getItems()[iIndex].firePress();
						},
						errorMessage: "Bekleyen işlerim listesinde satır yok"
					});
				},
				iSaveLayout: function () {
					return this.waitFor({
						id: /dashSave$/,
						actions: new Press(),
						errorMessage: "Düzeni kaydet düğmesi yok"
					});
				}
			},
			assertions: {
				iSeeDashboard: function () {
					return this.waitFor({
						id: /dashTitle$/,
						success: function () {
							Opa5.assert.ok(true, "gösterge paneli açık");
						},
						errorMessage: "Gösterge paneli açılmadı"
					});
				},
				iSeeKpiTilesWithValues: function (iCount) {
					return this.waitFor({
						controlType: "zdh.lib.KpiTile",
						check: function (aTiles) {
							return aTiles.length === iCount && aTiles.every(function (o) { return !!o.getValue(); });
						},
						success: function () {
							Opa5.assert.ok(true, iCount + " KPI kutucuğu değerleriyle");
						},
						errorMessage: iCount + " dolu KPI kutucuğu yok"
					});
				},
				iSeeCharts: function (iCount) {
					return this.waitFor({
						controlType: "zdh.lib.EChart",
						matchers: function (oChart) {
							return oChart.getId().indexOf("dashChart") >= 0 && !!oChart.getOption() && !!oChart.getDomRef();
						},
						check: function (aCharts) {
							return aCharts.length === iCount;
						},
						success: function () {
							Opa5.assert.ok(true, iCount + " grafik kartı");
						},
						errorMessage: iCount + " grafik yok"
					});
				},
				iSeeKpiValue: function (sKpi, sValue) {
					return this.waitFor({
						id: new RegExp("kpi" + sKpi + "$"),
						check: function (aTiles) {
							return aTiles[0].getValue() === sValue;
						},
						success: function () {
							Opa5.assert.ok(true, sKpi + " = " + sValue);
						},
						errorMessage: sKpi + " kutucuğu " + sValue + " değil"
					});
				},
				iSeeMyTasks: function (iCount) {
					return this.waitFor({
						id: /dashTaskList$/,
						check: function (aLists) {
							return aLists[0].getItems().length === iCount;
						},
						success: function () {
							Opa5.assert.ok(true, iCount + " bekleyen iş");
						},
						errorMessage: "Bekleyen işlerim " + iCount + " satır değil"
					});
				},
				iSeeActivityItems: function (iMin) {
					return this.waitFor({
						id: /dashActivityList$/,
						check: function (aLists) {
							return aLists[0].getItems().length >= iMin;
						},
						success: function () {
							Opa5.assert.ok(true, "son etkinlik listesi dolu");
						},
						errorMessage: "Son etkinlik listesi boş"
					});
				},
				iSeeToast: function (sText) {
					return this.waitFor({
						// Bildirim 3 sn görünür: otomatik bekleme (grafik zamanlayıcıları) onu kaçırmasın.
						autoWait: false,
						pollingInterval: 100,
						check: function () {
							return Opa5.getJQuery()(".sapMMessageToast").text().indexOf(sText) >= 0;
						},
						success: function () {
							Opa5.assert.ok(true, "bildirim: " + sText);
						},
						errorMessage: "Bildirim yok: " + sText
					});
				}
			}
		}
	});
});
