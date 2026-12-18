sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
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
				},
				iSelectTab: function (sKey) {
					return this.waitFor({
						controlType: "sap.m.IconTabFilter",
						matchers: function (oTab) {
							return oTab.getKey() === sKey;
						},
						success: function (aTabs) {
							var oHeader = aTabs[0].getParent();
							oHeader.setSelectedKey(sKey);
							oHeader.fireSelect({ key: sKey, item: aTabs[0], selectedKey: sKey });
						},
						errorMessage: "Sekme yok: " + sKey
					});
				},
				iSearchGlobally: function (sText) {
					return this.waitFor({
						id: /globalSearch$/,
						actions: new EnterText({ text: sText, pressEnterKey: true }),
						errorMessage: "Genel arama alanı yok"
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
				iSeeTaskBadge: function (sCount) {
					return this.waitFor({
						controlType: "sap.tnt.NavigationListItem",
						matchers: function (oItem) { return oItem.getKey() === "tasks"; },
						check: function (aItems) {
							var oLi = aItems[0].getDomRef();
							var oBtn = Opa5.getJQuery()("[id$='tasksButton']")[0];
							return !!oLi && oLi.getAttribute("data-zdh-badge") === sCount &&
								!!oBtn && oBtn.getAttribute("data-zdh-badge") === sCount;
						},
						success: function () {
							Opa5.assert.ok(true, "görev rozeti ve üst çubuk: " + sCount);
						},
						errorMessage: "Görev rozeti " + sCount + " değil"
					});
				},
				iSeeMenuSelected: function (sKey) {
					return this.waitFor({
						controlType: "sap.tnt.SideNavigation",
						check: function (aNavs) {
							return aNavs[0].getSelectedKey() === sKey;
						},
						success: function () {
							Opa5.assert.ok(true, "seçili menü " + sKey);
						},
						errorMessage: "Seçili menü " + sKey + " değil"
					});
				},
				iSeeSoonTitle: function (sText) {
					return this.waitFor({
						controlType: "sap.m.Title",
						matchers: function (oTitle) {
							return /soonHeading$/.test(oTitle.getId()) && oTitle.getText() === sText;
						},
						success: function () {
							Opa5.assert.ok(true, "yer tutucu: " + sText);
						},
						errorMessage: "Yer tutucu başlığı yok: " + sText
					});
				},
				iSeeBasicSearch: function (sText) {
					return this.waitFor({
						controlType: "sap.ui.mdc.FilterBar",
						check: function (aBars) {
							return aBars[0].getSearch() === sText;
						},
						success: function () {
							Opa5.assert.ok(true, "arama: " + sText);
						},
						errorMessage: "Filtre çubuğunda arama metni yok: " + sText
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
