sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function byId(sId) {
		return new RegExp("--" + sId + "$");
	}
	// Pencere denetimleri statik alanda: yeni belge türü (dtNt…), yeni alan (dtNf…), şablon pencereleri (ctNt…).
	function inDialog(sId) {
		return /^(dtNt|dtNf|ctNt)[A-Z]/.test(sId);
	}
	/** Liste/tabloda "dt" (belge türleri) ya da "ct" (şablonlar) bağlamında sProp = vValue olan öğe. */
	function ctx(o) {
		return o.getBindingContext("dt") || o.getBindingContext("ct");
	}
	function itemOf(oList, sProp, vValue) {
		return oList.getItems().filter(function (i) {
			var c = ctx(i);
			return c && c.getProperty(sProp) === vValue;
		})[0];
	}

	Opa5.createPageObjects({
		onTheTypes: {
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
				/** bEnter: ardından Enter (ör. üst veri alanı çipi eklemek için). */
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
				/** Listede "dt" bağlamında sProp = vValue olan öğeyi seç (selectionChange). */
				iPressItem: function (sListId, sProp, vValue) {
					return this.waitFor({
						id: byId(sListId),
						check: function (a) { return !!itemOf(a[0], sProp, vValue); },
						success: function (a) {
							var oItem = itemOf(a[0], sProp, vValue);
							a[0].setSelectedItem(oItem, true, true);
						},
						errorMessage: sListId + " öğesi yok: " + vValue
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
				/** Listenin seçili öğesi "dt" bağlamında sProp = vValue. */
				iSeeSelected: function (sId, sProp, vValue) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) {
							var o = a[0].getSelectedItem();
							return !!o && ctx(o).getProperty(sProp) === vValue;
						},
						success: function () { Opa5.assert.ok(true, sId + " seçili: " + vValue); },
						errorMessage: sId + " seçili öğe " + vValue + " değil"
					});
				},
				/** KPI kutucukları: etiket → değer. */
				iSeeKpis: function (sId, mValues) {
					return this.waitFor({
						controlType: "zdh.lib.KpiTile",
						matchers: function (o) { return o.getId().indexOf("--" + sId + "-") >= 0; },
						check: function (a) {
							var m = {};
							a.forEach(function (o) { m[o.getLabel()] = o.getValue(); });
							return a.length === Object.keys(mValues).length && Object.keys(mValues).every(function (k) {
								return m[k] === mValues[k];
							});
						},
						success: function () { Opa5.assert.ok(true, sId + ": " + JSON.stringify(mValues)); },
						errorMessage: sId + " değerleri " + JSON.stringify(mValues) + " değil"
					});
				},
				iSeeValue: function (sId, sValue) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						check: function (a) {
							var o = a[0];
							var v = o.isA("sap.m.Select") ? o.getSelectedKey() : o.getValue ? o.getValue() : o.getText();
							return v === sValue;
						},
						success: function () { Opa5.assert.ok(true, sId + " = " + sValue); },
						errorMessage: sId + " değeri " + sValue + " değil"
					});
				},
				iSeeText: function (sId, sText) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getText() === sText; },
						success: function () { Opa5.assert.ok(true, sId + " = " + sText); },
						errorMessage: sId + " metni " + sText + " değil"
					});
				},
				/** Listede metni sText içeren bir öğe var. */
				iSeeItemText: function (sId, sText) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) {
							return a[0].getItems().some(function (i) { return i.$().text().indexOf(sText) >= 0; });
						},
						success: function () { Opa5.assert.ok(true, sId + " içinde: " + sText); },
						errorMessage: sId + " içinde yok: " + sText
					});
				},
				iSeeErrorBox: function (sText) {
					return this.waitFor({
						controlType: "sap.m.Dialog",
						searchOpenDialogs: true,
						matchers: function (o) { return o.getType && o.getType() === "Message" && o.$().text().indexOf(sText) >= 0; },
						success: function () { Opa5.assert.ok(true, "hata iletisi: " + sText); },
						errorMessage: "hata iletisi yok: " + sText
					});
				}
			}
		}
	});
});
