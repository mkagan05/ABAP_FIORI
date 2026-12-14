sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function byId(sId) {
		return new RegExp("--" + sId + "$");
	}
	// Pencere denetimleri statik alanda: kayıtlı arama (exSs…), kabinet pencereleri (cbDlg…).
	function inDialog(sId) {
		return /^(exSs|cbDlg)[A-Z]/.test(sId);
	}
	function ctx(o) {
		return o.getBindingContext("ex") || o.getBindingContext("cb");
	}
	function rowsOf(oTable) {
		return oTable.getItems().filter(function (i) { return i.getVisible(); });
	}

	Opa5.createPageObjects({
		onTheContent: {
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
				/** Tablodaki görünür satır düğmesine bas (şablon kimliği sId, ilk görünen). */
				iPressRowButton: function (sId) {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (o) { return new RegExp("--" + sId + "-").test(o.getId()); },
						actions: new Press(),
						errorMessage: "satır düğmesi yok: " + sId
					});
				},
				/** Açık iletideki (MessageBox) düğmeye metniyle bas. */
				/** Liste şablonundaki ilk kopyaya bas (ör. ilk alt klasör kartının bağlantısı). */
				iPressFirst: function (sId) {
					return this.waitFor({
						id: new RegExp("--" + sId + "-.*-0$"),
						actions: new Press(),
						errorMessage: "ilk öğe yok: " + sId
					});
				},
				iConfirm: function (sText) {
					return this.waitFor({
						controlType: "sap.m.Button",
						searchOpenDialogs: true,
						matchers: function (o) { return o.getText() === sText; },
						actions: new Press(),
						errorMessage: "ileti düğmesi yok: " + sText
					});
				},
				/** Tablonun görünür satır sayısını sonraki iSeeRowsDelta için sakla. */
				iRememberRows: function (sTableId) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) { return !a[0].getBusy(); },
						success: function (a) { Opa5.getContext()[sTableId] = rowsOf(a[0]).length; },
						errorMessage: "tablo yok: " + sTableId
					});
				},
				iEnterText: function (sId, sText, bEnter) {
					return this.waitFor({ id: byId(sId), searchOpenDialogs: inDialog(sId),
						actions: new EnterText({ text: sText, pressEnterKey: !!bEnter }), errorMessage: "alan yok: " + sId });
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
				/** Gezgin: iIndex'inci koşul satırını doldur (alan, işleç, değer). */
				iSetCondition: function (iIndex, sField, sOp, sLow) {
					return this.waitFor({
						id: byId("exConds"),
						visible: false,
						check: function (a) { return a[0].getItems().length > iIndex; },
						success: function (a) {
							var oCtx = a[0].getItems()[iIndex].getBindingContext("ex");
							var oModel = oCtx.getModel();
							oModel.setProperty(oCtx.getPath() + "/field", sField);
							oModel.setProperty(oCtx.getPath() + "/op", sOp);
							oModel.setProperty(oCtx.getPath() + "/low", sLow);
						},
						errorMessage: "koşul satırı yok: " + iIndex
					});
				},
				/** Gezgin: adı sName olan kayıtlı arama çipine bas. */
				iPressChip: function (sName) {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (o) { return o.getId().indexOf("--exChip-") >= 0 && o.getText() === sName; },
						actions: new Press(),
						errorMessage: "çip yok: " + sName
					});
				},
				/** Kabinet ağacında başlığı sTitle olan ilk görünür düğüme bas. */
				iPressTreeItem: function (sTitle) {
					return this.waitFor({
						controlType: "sap.m.StandardTreeItem",
						matchers: function (o) { return /--cbNode-/.test(o.getId()) && o.getTitle() === sTitle; },
						success: function (a) { new Press().executeOn(a[0]); },
						errorMessage: "ağaçta düğüm yok: " + sTitle
					});
				},
				/** Alt klasör penceresinin üst veri alanlarını doldur ({alan: değer}). */
				iFillOpenFields: function (mValues) {
					return this.waitFor({
						id: byId("cbDlgOpenFields"),
						searchOpenDialogs: true,
						check: function (a) { return a[0].getItems().length > 0; },
						success: function (a) {
							a[0].getItems().forEach(function (oRow) {
								var oCtx = oRow.getBindingContext("cb");
								var sKey = oCtx.getProperty("key");
								if (mValues[sKey] !== undefined) { oCtx.getModel().setProperty(oCtx.getPath() + "/value", mValues[sKey]); }
							});
						},
						errorMessage: "alt klasör penceresi yok"
					});
				},
				iPressRow: function (sTableId, iIndex) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) { return rowsOf(a[0]).length > iIndex && !a[0].getBusy(); },
						success: function (a) { new Press().executeOn(rowsOf(a[0])[iIndex]); },
						errorMessage: "satır yok: " + sTableId + " " + iIndex
					});
				}
			},
			assertions: {
				iSeeText: function (sId, sText) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getText() === sText; },
						success: function () { Opa5.assert.ok(true, sId + " = " + sText); },
						errorMessage: sId + " metni " + sText + " değil"
					});
				},
				iSeeValue: function (sId, sValue) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						check: function (a) { return (a[0].isA("sap.m.Select") ? a[0].getSelectedKey() : a[0].getValue()) === sValue; },
						success: function () { Opa5.assert.ok(true, sId + " = " + sValue); },
						errorMessage: sId + " değeri " + sValue + " değil"
					});
				},
				iSeeRowsDelta: function (sTableId, iDelta) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) { return !a[0].getBusy() && rowsOf(a[0]).length === Opa5.getContext()[sTableId] + iDelta; },
						success: function () { Opa5.assert.ok(true, sTableId + " " + iDelta + " satır değişti"); },
						errorMessage: sTableId + " satır sayısı " + iDelta + " değişmedi"
					});
				},
				/** Liste şablonundan çoğalan denetimlerden görünenlerin sayısı (ör. kilit çipi). */
				iSeeVisibleCopies: function (sId, iCount) {
					return this.waitFor({
						controlType: "sap.m.ObjectStatus",
						visible: false,
						matchers: function (o) { return new RegExp("--" + sId + "-").test(o.getId()); },
						check: function (a) { return a.filter(function (o) { return o.getVisible(); }).length === iCount; },
						success: function () { Opa5.assert.ok(true, sId + ": " + iCount + " görünür"); },
						errorMessage: sId + " görünür sayısı " + iCount + " değil"
					});
				},
				iSeeRows: function (sTableId, iCount) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) { return !a[0].getBusy() && rowsOf(a[0]).length === iCount; },
						success: function () { Opa5.assert.ok(true, sTableId + " " + iCount + " satır"); },
						errorMessage: sTableId + " satır sayısı " + iCount + " değil"
					});
				},
				iSeeFirstCell: function (sTableId, sPath, sValue) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) {
							var aRows = rowsOf(a[0]);
							return !a[0].getBusy() && aRows.length > 0 && ctx(aRows[0]).getProperty(sPath) === sValue;
						},
						success: function () { Opa5.assert.ok(true, "ilk satır " + sPath + " = " + sValue); },
						errorMessage: "ilk satır " + sPath + " " + sValue + " değil"
					});
				},
				/** Gezgin: kayıtlı arama çipleri (silinebilir olanların sayısıyla). */
				iSeeChips: function (iCount, iOwn) {
					return this.waitFor({
						id: byId("exChipList"),
						check: function (a) {
							var aBoxes = a[0].getItems();
							var nOwn = aBoxes.filter(function (b) { return b.getItems()[1].getVisible(); }).length;
							return aBoxes.length === iCount && nOwn === iOwn;
						},
						success: function () { Opa5.assert.ok(true, iCount + " çip, " + iOwn + " silinebilir"); },
						errorMessage: "çip sayısı " + iCount + " / " + iOwn + " değil"
					});
				}
			}
		}
	});
});
