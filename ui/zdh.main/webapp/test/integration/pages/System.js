sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function byId(sId) {
		return new RegExp("--" + sId + "$");
	}
	// Pencere denetimleri statik alanda: entegrasyon yapılandırması (inCfg…), sunucu (rpSv…).
	function inDialog(sId) {
		return /^(inCfg|rpSv)[A-Z]/.test(sId);
	}
	/** Liste/ızgara/tablo öğelerinden "sys" bağlamında sProp = vValue olan. */
	function itemOf(oList, sProp, vValue) {
		return (oList.getItems ? oList.getItems() : []).filter(function (i) {
			var c = i.getBindingContext("sys");
			return c && c.getProperty(sProp) === vValue;
		})[0];
	}
	/** Öğenin içinde kimliği sId ile başlayan şablon kopyası (ör. "<görünüm>--inTest-<görünüm>--inCards-1"). */
	function inside(oItem, sId) {
		var oFound;
		(function walk(o) {
			if (oFound || !o) { return; }
			if (o.getId().indexOf("--" + sId + "-") >= 0) {
				oFound = o;
				return;
			}
			o.findAggregatedObjects(false).forEach(walk);
		})(oItem);
		return oFound;
	}

	Opa5.createPageObjects({
		onTheSystem: {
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
				/** Kart/satır içindeki düğmeye bas (öğe "sys" bağlamında sProp = vValue). */
				iPressIn: function (sListId, sProp, vValue, sId) {
					return this.waitFor({
						id: byId(sListId),
						check: function (a) { return !!inside(itemOf(a[0], sProp, vValue), sId); },
						success: function (a) { new Press().executeOn(inside(itemOf(a[0], sProp, vValue), sId)); },
						errorMessage: sListId + " içinde " + sId + " yok: " + vValue
					});
				},
				iEnterText: function (sId, sText) {
					return this.waitFor({ id: byId(sId), searchOpenDialogs: inDialog(sId), actions: new EnterText({ text: sText }),
						errorMessage: "alan yok: " + sId });
				},
				iSelectKey: function (sId, sKey) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getItems().some(function (i) { return i.getKey() === sKey; }); },
						success: function (a) {
							a[0].setSelectedKey(sKey);
							a[0].fireChange({ selectedItem: a[0].getSelectedItem() });
						},
						errorMessage: "seçim yok: " + sId + " = " + sKey
					});
				},
				/** Çok seçimli tabloda "sys" bağlamında sProp = vValue olan satırı seç. */
				iSelectRow: function (sTableId, iIndex) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) { return a[0].getItems().length > iIndex; },
						success: function (a) {
							var oItem = a[0].getItems()[iIndex];
							a[0].setSelectedItem(oItem, true, true);
						},
						errorMessage: sTableId + " satırı yok: " + iIndex
					});
				},
				iSelectTab: function (sId, sKey) {
					return this.waitFor({
						id: byId(sId),
						success: function (a) {
							a[0].setSelectedKey(sKey);
							a[0].fireSelect({ key: sKey, selectedKey: sKey });
						},
						errorMessage: "sekme yok: " + sId
					});
				},
				/** Açık iletideki (MessageBox) düğmeye metniyle bas. */
				iConfirm: function (sText) {
					return this.waitFor({
						controlType: "sap.m.Button",
						searchOpenDialogs: true,
						matchers: function (o) { return o.getText() === sText; },
						actions: new Press(),
						errorMessage: "ileti düğmesi yok: " + sText
					});
				}
			},
			assertions: {
				/** Tablo/ızgara/listede tam iCount öğe (meşgul değilken). */
				iSeeItems: function (sId, iCount) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) {
							return !(a[0].getBusy && a[0].getBusy()) && a[0].getItems().length === iCount;
						},
						success: function () { Opa5.assert.ok(true, sId + ": " + iCount + " öğe"); },
						errorMessage: sId + " öğe sayısı " + iCount + " değil"
					});
				},
				iSeeAtLeast: function (sId, iCount) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getItems().length >= iCount; },
						success: function () { Opa5.assert.ok(true, sId + ": en az " + iCount + " öğe"); },
						errorMessage: sId + " öğe sayısı " + iCount + " altında"
					});
				},
				iSeeNoData: function (sId, sText) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) {
							var o = a[0];
							return o.getItems().length === 0 && o.getNoDataText() === sText && !!o.getDomRef() &&
								o.getDomRef().textContent.indexOf(sText) >= 0;
						},
						success: function () { Opa5.assert.ok(true, sId + ": " + sText); },
						errorMessage: sId + " boş değil ya da metin farklı"
					});
				},
				/** Kimliği sPrefix içeren, seçeneği dolu ve çizilmiş grafik sayısı. */
				iSeeCharts: function (sPrefix, iCount) {
					return this.waitFor({
						controlType: "zdh.lib.EChart",
						matchers: function (o) { return o.getId().indexOf(sPrefix) >= 0 && !!o.getOption() && !!o.getDomRef(); },
						check: function (a) { return a.length === iCount; },
						success: function () { Opa5.assert.ok(true, sPrefix + ": " + iCount + " grafik"); },
						errorMessage: sPrefix + ": " + iCount + " grafik yok"
					});
				},
				iSeeVisible: function (sId) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getVisible() && !!a[0].getDomRef(); },
						success: function () { Opa5.assert.ok(true, sId + " görünür"); },
						errorMessage: sId + " görünmüyor"
					});
				},
				iSeeDialogValue: function (sId, sValue) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						check: function (a) { return a[0].getValue() === sValue; },
						success: function () { Opa5.assert.ok(true, sId + " = " + sValue); },
						errorMessage: sId + " değeri " + sValue + " değil"
					});
				},
				iSeeSelectedText: function (sId, sText) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getSelectedItem() && a[0].getSelectedItem().getText() === sText; },
						success: function () { Opa5.assert.ok(true, sId + " = " + sText); },
						errorMessage: sId + " seçimi " + sText + " değil"
					});
				}
			}
		}
	});
});
