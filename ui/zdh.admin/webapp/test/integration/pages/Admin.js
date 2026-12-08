sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	function tableFor(sSuffix) {
		return function (oTable) {
			return oTable.getId().indexOf("fe::table::" + sSuffix + "::LineItem-innerTable") >= 0;
		};
	}

	Opa5.createPageObjects({
		onTheAdmin: {
			actions: {
				iPressCard: function (sKey) {
					return this.waitFor({
						controlType: "sap.m.GenericTile",
						matchers: function (oTile) {
							return oTile.data("route") === sKey + "List";
						},
						actions: new Press(),
						errorMessage: "kart yok: " + sKey
					});
				},
				iPressRow: function (sEntity, sText) {
					return this.waitFor({
						controlType: "sap.m.ColumnListItem",
						matchers: function (oItem) {
							return oItem.getId().indexOf("fe::table::" + sEntity + "::LineItem") >= 0 &&
								oItem.getCells().some(function (c) { return c.getText && c.getText() === sText; });
						},
						actions: new Press(),
						errorMessage: "satır yok: " + sText
					});
				},
				iGoToSection: function (sKey) {
					return this.waitFor({
						controlType: "sap.uxap.ObjectPageLayout",
						matchers: function (oLayout) {
							return oLayout.getSections().some(function (o) { return o.getId().indexOf("FacetSection::" + sKey) > 0; });
						},
						success: function (aLayouts) {
							var oSection = aLayouts[0].getSections().filter(function (o) { return o.getId().indexOf("FacetSection::" + sKey) > 0; })[0];
							aLayouts[0].scrollToSection(oSection.getId(), 0);
						},
						errorMessage: "bölüm yok: " + sKey
					});
				},
				iPressEdit: function () {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (oButton) {
							return /fe::StandardAction::Edit$/.test(oButton.getId()) && oButton.getVisible() && oButton.getEnabled();
						},
						actions: new Press(),
						errorMessage: "Düzenle düğmesi yok"
					});
				},
				iNavigateTo: function (sHash) {
					return this.waitFor({
						success: function () {
							Opa5.getWindow().location.hash = "#DocHubAdmin-manage&/" + sHash;
						}
					});
				}
			},
			assertions: {
				iSeeCards: function (iCount) {
					return this.waitFor({
						controlType: "sap.m.GenericTile",
						check: function (aTiles) {
							return aTiles.length === iCount;
						},
						success: function (aTiles) {
							Opa5.assert.strictEqual(aTiles.length, iCount, iCount + " kart");
						},
						errorMessage: "kart sayısı " + iCount + " değil"
					});
				},
				iSeeTableRows: function (sSuffix, iRows) {
					return this.waitFor({
						controlType: "sap.m.Table",
						matchers: tableFor(sSuffix),
						check: function (aTables) {
							return aTables[0].getItems().length === iRows;
						},
						success: function () {
							Opa5.assert.ok(true, sSuffix + ": " + iRows + " satır");
						},
						errorMessage: "tablo satırları yok: " + sSuffix
					});
				},
				iSeeValueHelpFor: function (sSuffix, sProperty) {
					return this.waitFor({
						id: new RegExp("TableValueHelp::" + sSuffix + "::" + sProperty + "$"),
						visible: false, // ValueHelp bağımsız bir öğedir, açılana kadar çizilmez
						success: function (aHelps) {
							Opa5.assert.ok(aHelps.length > 0, sProperty + " değer yardımı var");
						},
						errorMessage: "değer yardımı yok: " + sProperty
					});
				},
				iSeeStorageWarning: function (bVisible) {
					return this.waitFor({
						controlType: "sap.m.MessageStrip",
						visible: false,
						matchers: function (oStrip) {
							return oStrip.getId().indexOf("repoStorageWarning") >= 0;
						},
						check: function (aStrips) {
							var oCtx = aStrips[0].getBindingContext();
							return !!oCtx && aStrips[0].getVisible() === bVisible && !!aStrips[0].getDomRef() === bVisible;
						},
						success: function () {
							Opa5.assert.ok(true, "DB uyarısı görünür: " + bVisible);
						},
						errorMessage: "DB uyarısı beklenen durumda değil: " + bVisible
					});
				},
				iSeeNoWriteActions: function (sEntity) {
					return this.waitFor({
						controlType: "sap.m.Table",
						matchers: tableFor(sEntity),
						success: function () {
							var aWrite = Opa5.getPlugin().getMatchingControls({ controlType: "sap.m.Button" }).filter(function (o) {
								return o.getId().indexOf("fe::table::" + sEntity) >= 0 &&
									/StandardAction::(Create|Delete)$/.test(o.getId()) && o.getVisible();
							});
							Opa5.assert.strictEqual(aWrite.length, 0, "oluştur/sil düğmesi yok");
						}
					});
				}
			}
		}
	});
});
