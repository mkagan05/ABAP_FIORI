sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function byId(sId) {
		return new RegExp(sId + "$");
	}
	// Pencereler (onay, yürürlüğe al, yeni kayıt, kaldırma, dağıtım) statik alanda; ekran denetimleri değil.
	function inDialog(sId) {
		return /^(qpAck[A-Z]|qd(Rel|New|Wd|Dist)[A-Z]|qcNew[A-Z])/.test(sId) && !/^qdDist(Add|Del|Table)/.test(sId);
	}
	function texts(oRow) {
		var a = [];
		(function walk(o) {
			if (o.getText) {
				a.push(o.getText());
			}
			(o.getItems ? o.getItems() : []).forEach(walk);
		})({ getItems: function () { return oRow.getCells(); } });
		return a;
	}
	function rowIndex(oTable, sCode) {
		var n = -1;
		oTable.getItems().forEach(function (oRow, i) {
			if (n < 0 && texts(oRow).indexOf(sCode) >= 0) {
				n = i;
			}
		});
		return n;
	}

	Opa5.createPageObjects({
		onTheQuality: {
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
				iPressRowButton: function (sTable, iIndex, sButton) {
					return this.waitFor({
						id: byId(sTable),
						check: function (a) { return !a[0].getBusy() && a[0].getItems().length > iIndex; },
						success: function (a) {
							var oBtn = a[0].getItems()[iIndex].findAggregatedObjects(true, function (o) {
								return o.isA("sap.m.Button") && o.getId().indexOf("--" + sButton + "-") >= 0;
							})[0];
							new Press().executeOn(oBtn);
						},
						errorMessage: sTable + " satırında " + sButton + " yok"
					});
				},
				iPressRow: function (sTable, iIndex) {
					return this.waitFor({
						id: byId(sTable),
						check: function (a) { return !a[0].getBusy() && a[0].getItems().length > iIndex; },
						success: function (a) {
							new Press().executeOn(a[0].getItems()[iIndex]);
						},
						errorMessage: sTable + " satırı yok: " + iIndex
					});
				},
				iPressCode: function (sCode) {
					return this.waitFor({
						id: /qdTable$/,
						check: function (a) { return !a[0].getBusy() && rowIndex(a[0], sCode) >= 0; },
						success: function (a) {
							new Press().executeOn(a[0].getItems()[rowIndex(a[0], sCode)]);
						},
						errorMessage: "kontrollü doküman yok: " + sCode
					});
				},
				iSelectSegment: function (sId, sKey) {
					return this.waitFor({
						id: byId(sId),
						success: function (a) {
							a[0].setSelectedKey(sKey);
							a[0].fireSelectionChange({ item: a[0].getItems().filter(function (i) { return i.getKey() === sKey; })[0] });
						},
						errorMessage: "sekmeler yok: " + sId
					});
				},
				iEnterText: function (sId, sText) {
					return this.waitFor({ id: byId(sId), searchOpenDialogs: inDialog(sId), actions: new EnterText({ text: sText }),
						errorMessage: "alan yok: " + sId });
				},
				iStubSpreadsheet: function () {
					var bDone = false;
					return this.waitFor({
						check: function () {
							if (!bDone) {
								Opa5.getWindow().sap.ui.require(["sap/ui/export/Spreadsheet"], function (Spreadsheet) {
									Spreadsheet.prototype.build = function () {
										// ExportBase dizi kaynağını {type: "array", data} biçiminde saklar.
										var oSource = this._mSettings.dataSource || {};
										Opa5.getWindow().__zdhSheetRows = (oSource.data || oSource).length;
										return Promise.resolve();
									};
									bDone = true;
								});
								return false;
							}
							return true;
						},
						success: function () {
							Opa5.getWindow().__zdhSheetRows = -1;
						},
						errorMessage: "Spreadsheet saplanamadı"
					});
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
				}
			},
			assertions: {
				iSeeKpis: function (sPrefix, iCount, mValues) {
					return this.waitFor({
						check: function () {
							var aKpi = Opa5.getPlugin().getMatchingControls({ controlType: "zdh.lib.KpiTile" }).filter(function (o) {
								return o.getId().indexOf("--" + sPrefix + "-") >= 0 && o.getValue();
							});
							return aKpi.length === iCount && Object.keys(mValues || {}).every(function (sLabel) {
								return aKpi.some(function (o) { return o.getLabel() === sLabel && o.getValue() === mValues[sLabel]; });
							});
						},
						success: function () {
							Opa5.assert.ok(true, sPrefix + ": " + iCount + " KPI " + JSON.stringify(mValues || {}));
						},
						errorMessage: sPrefix + " " + iCount + " KPI ya da değerler " + JSON.stringify(mValues || {}) + " yok"
					});
				},
				iSeeCharts: function (aIds) {
					return this.waitFor({
						controlType: "zdh.lib.EChart",
						check: function (a) {
							return aIds.every(function (sId) {
								return a.some(function (o) { return byId(sId).test(o.getId()) && !!o.getOption(); });
							});
						},
						success: function () {
							Opa5.assert.ok(true, "grafikler: " + aIds.join(","));
						},
						errorMessage: "grafikler yok: " + aIds.join(",")
					});
				},
				iSeeDialogOpen: function (sId) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: true,
						success: function () {
							Opa5.assert.ok(true, "pencere açık: " + sId);
						},
						errorMessage: "pencere açık değil: " + sId
					});
				},
				iSeeSpreadsheetBuilt: function (iRows) {
					return this.waitFor({
						check: function () { return Opa5.getWindow().__zdhSheetRows === iRows; },
						success: function () {
							Opa5.assert.ok(true, "Excel: " + iRows + " satır");
						},
						errorMessage: "Excel " + iRows + " satırla oluşturulmadı"
					});
				},
				iSeePanel: function (iKpis, sAck, iMine) {
					return this.waitFor({
						id: /qpMine$/,
						check: function (a) {
							var aKpi = Opa5.getPlugin().getMatchingControls({ controlType: "zdh.lib.KpiTile" }).filter(function (o) {
								return /qpKpi/.test(o.getId()) && o.getValue();
							});
							return !a[0].getBusy() && a[0].getItems().length === iMine && aKpi.length === iKpis &&
								aKpi.some(function (o) { return o.getValue() === sAck; });
						},
						success: function () {
							Opa5.assert.ok(true, iKpis + " KPI, onay " + sAck + ", " + iMine + " bekleyen");
						},
						errorMessage: "panel: " + iKpis + " KPI / " + sAck + " / " + iMine + " bekleyen değil"
					});
				},
				iSeeRows: function (sTable, iRows) {
					return this.waitFor({
						id: byId(sTable),
						check: function (a) { return !a[0].getBusy() && a[0].getItems().length === iRows; },
						success: function () {
							Opa5.assert.ok(true, sTable + ": " + iRows + " satır");
						},
						errorMessage: sTable + " " + iRows + " satır değil"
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
				iSeeFieldError: function (sId) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						check: function (a) { return a[0].getValueState() === "Error"; },
						success: function () {
							Opa5.assert.ok(true, sId + " alan hatası");
						},
						errorMessage: sId + " alanında hata yok"
					});
				},
				iSeeMenuBadge: function (sKey, sCount) {
					return this.waitFor({
						controlType: "sap.tnt.NavigationListItem",
						matchers: function (oItem) { return oItem.getKey() === sKey; },
						check: function (a) {
							var oLi = a[0].getDomRef();
							return !!oLi && (oLi.getAttribute("data-zdh-badge") || "") === sCount;
						},
						success: function () {
							Opa5.assert.ok(true, sKey + " rozeti: '" + sCount + "'");
						},
						errorMessage: sKey + " rozeti '" + sCount + "' değil"
					});
				}
			}
		}
	});
});
