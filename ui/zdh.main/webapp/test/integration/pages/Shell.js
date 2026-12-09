sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	function hash() {
		return Opa5.getWindow().location.hash;
	}

	Opa5.createPageObjects({
		onTheShell: {
			actions: {
				iSelectMenu: function (sKey) {
					return this.waitFor({
						controlType: "sap.tnt.NavigationListItem",
						matchers: function (oItem) {
							return oItem.getKey() === sKey && !!oItem.getDomRef();
						},
						actions: new Press(),
						errorMessage: "Menü öğesi yok: " + sKey
					});
				}
			},
			assertions: {
				iSeeMenuGroups: function (aGroups) {
					return this.waitFor({
						controlType: "sap.tnt.NavigationListItem",
						matchers: function (oItem) {
							return oItem.getKey().indexOf("grp:") === 0;
						},
						check: function (aItems) {
							return aItems.map(function (o) { return o.getKey(); }).join() === aGroups.join();
						},
						success: function () {
							Opa5.assert.ok(true, "menü grupları: " + aGroups.join());
						},
						errorMessage: "Menü grupları farklı"
					});
				},
				iSeeHash: function (rHash) {
					return this.waitFor({
						check: function () {
							return rHash.test(hash());
						},
						success: function () {
							Opa5.assert.ok(true, "karma " + hash());
						},
						error: function () {
							Opa5.assert.ok(false, "Karma eşleşmedi: " + rHash + " / gerçek: " + hash());
						}
					});
				},
				iSeeTableWithRows: function (sIdPart, iMinRows) {
					return this.waitFor({
						controlType: "sap.m.Table",
						matchers: function (oTable) {
							return oTable.getId().indexOf(sIdPart) >= 0 && !!oTable.getDomRef() &&
								oTable.getItems().length >= iMinRows;
						},
						success: function () {
							Opa5.assert.ok(true, sIdPart + " tablosu en az " + iMinRows + " satır");
						},
						errorMessage: "Tablo yok ya da boş: " + sIdPart
					});
				},
				iSeeStatusFilter: function (sValue) {
					return this.waitFor({
						controlType: "sap.ui.mdc.FilterBar",
						check: function (aBars) {
							var aCond = aBars[0].getConditions().Status || [];
							return aCond.length === 1 && aCond[0].values[0] === sValue;
						},
						success: function () {
							Opa5.assert.ok(true, "Status = " + sValue);
						},
						errorMessage: "Status süzgeci " + sValue + " değil"
					});
				}
			}
		}
	});
});
