sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function byId(sId) {
		return new RegExp(sId + "$");
	}
	// Havale ve kabinet pencereleri statik alanda; ekran denetimleri değil.
	function inDialog(sId) {
		return /^rg(Route|File)[A-Z]/.test(sId);
	}
	function table(a) {
		return a.filter(function (o) { return /rgTable$/.test(o.getId()); })[0];
	}

	Opa5.createPageObjects({
		onTheRegistry: {
			actions: {
				iPress: function (sId) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						matchers: function (o) { return o.getEnabled ? o.getEnabled() : true; },
						actions: new Press(),
						errorMessage: "düğme yok: " + sId
					});
				},
				iPressRow: function (iIndex) {
					return this.waitFor({
						id: /rgTable$/,
						check: function (a) { return !a[0].getBusy() && a[0].getItems().length > iIndex; },
						success: function (a) {
							new Press().executeOn(a[0].getItems()[iIndex]);
						},
						errorMessage: "evrak satırı yok: " + iIndex
					});
				},
				iSelectTab: function (sKey) {
					return this.waitFor({
						id: /rgTabs$/,
						success: function (a) {
							a[0].setSelectedKey(sKey);
							a[0].fireSelectionChange({ item: a[0].getItems().filter(function (i) { return i.getKey() === sKey; })[0] });
						},
						errorMessage: "sekmeler yok"
					});
				},
				iEnterText: function (sId, sText) {
					return this.waitFor({ id: byId(sId), searchOpenDialogs: inDialog(sId), actions: new EnterText({ text: sText }),
						errorMessage: "alan yok: " + sId });
				},
				iSelectKey: function (sId, sKey) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						check: function (a) { return a[0].getItems().some(function (i) { return i.getKey() === sKey; }); },
						success: function (a) {
							a[0].setSelectedKey(sKey);
							a[0].fireChange({ selectedItem: a[0].getSelectedItem() });
						},
						errorMessage: "seçim yok: " + sId + " = " + sKey
					});
				},
				iStubPrintWindow: function () {
					return this.waitFor({
						success: function () {
							var oWin = Opa5.getWindow();
							oWin.__zdhLabel = "";
							oWin.open = function () {
								return {
									document: { open: function () {}, write: function (s) { oWin.__zdhLabel += s; }, close: function () {} },
									focus: function () {}, print: function () {}, close: function () {}
								};
							};
						}
					});
				}
			},
			assertions: {
				iSeeRegistry: function (iRows, iKpis) {
					return this.waitFor({
						id: /rgTable$/,
						check: function (a) {
							var aKpi = Opa5.getPlugin().getMatchingControls({ controlType: "zdh.lib.KpiTile" }).filter(function (o) {
								return /rgKpi/.test(o.getId()) && o.getValue();
							});
							return !a[0].getBusy() && a[0].getItems().length === iRows && aKpi.length === iKpis;
						},
						success: function () {
							Opa5.assert.ok(true, iRows + " evrak, " + iKpis + " KPI");
						},
						errorMessage: iRows + " evrak satırı ya da " + iKpis + " KPI yok"
					});
				},
				iSeeRowNo: function (iIndex, sNo) {
					return this.waitFor({
						controlType: "sap.m.Table",
						check: function (a) {
							var oRow = table(a) && table(a).getItems()[iIndex];
							return !!oRow && oRow.getCells().some(function (c) {
								return c.getItems && c.getItems().some(function (x) { return x.getText && x.getText() === sNo; });
							});
						},
						success: function () {
							Opa5.assert.ok(true, "satır " + iIndex + ": " + sNo);
						},
						errorMessage: "satır " + iIndex + " numarası " + sNo + " değil"
					});
				},
				iSeeText: function (sId, sText) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) {
							var s = a[0].getText ? a[0].getText() : a[0].getValue();
							return sText instanceof RegExp ? sText.test(s) : s === sText;
						},
						success: function () {
							Opa5.assert.ok(true, sId + ": " + sText);
						},
						errorMessage: sId + " metni " + sText + " değil"
					});
				},
				iSeeTimeline: function (aStates) {
					return this.waitFor({
						id: /rgTimeline$/,
						check: function (a) {
							var aItems = a[0].getItems();
							return aItems.length === aStates.length && aItems.every(function (i, n) { return i.getState() === aStates[n]; });
						},
						success: function () {
							Opa5.assert.ok(true, "zaman çizelgesi: " + aStates.join(","));
						},
						errorMessage: "zaman çizelgesi " + aStates.join(",") + " değil"
					});
				},
				iSeeFieldError: function (sId) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getValueState() === "Error"; },
						success: function () {
							Opa5.assert.ok(true, sId + " alan hatası");
						},
						errorMessage: sId + " alanında hata yok"
					});
				},
				iSeeLabelPrinted: function (sNo) {
					return this.waitFor({
						check: function () {
							var s = Opa5.getWindow().__zdhLabel || "";
							return s.indexOf("<svg") >= 0 && s.indexOf(sNo) >= 0;
						},
						success: function () {
							Opa5.assert.ok(true, "barkod etiketi: " + sNo);
						},
						errorMessage: "barkod etiketi yazdırılmadı: " + sNo
					});
				}
			}
		}
	});
});
