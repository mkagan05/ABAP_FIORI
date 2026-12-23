sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function table(sId, fnCheck, sMsg) {
		return {
			id: new RegExp(sId + "$"),
			check: function (a) { return !a[0].getBusy() && fnCheck(a[0].getItems()); },
			errorMessage: sMsg
		};
	}

	/** Satır bağlamı ("fl" ya da "ff" modeli) sAttr = vValue olan düğme; satır kopyasının kimliği "<sId>-…" olur. */
	function rowButton(sId, sModel, sAttr, vValue, bDialog) {
		return {
			controlType: "sap.m.Button",
			searchOpenDialogs: !!bDialog,
			matchers: function (o) {
				var oCtx = o.getBindingContext(sModel);
				return new RegExp("--" + sId + "(-|$)").test(o.getId()) && !!oCtx && oCtx.getProperty(sAttr) === vValue && o.getVisible();
			},
			actions: new Press(),
			errorMessage: "Satır düğmesi yok: " + sId + " " + sAttr + "=" + vValue
		};
	}

	function rows(sId, sModel, fnCheck, sMsg, bDialog) {
		return {
			id: new RegExp(sId + "$"),
			searchOpenDialogs: !!bDialog,
			check: function (a) {
				return !a[0].getBusy() && fnCheck(a[0].getItems().map(function (oItem) {
					return oItem.getBindingContext(sModel).getObject();
				}));
			},
			success: function () { Opa5.assert.ok(true, sMsg); },
			errorMessage: "Olmadı: " + sMsg
		};
	}

	Opa5.createPageObjects({
		onTheFlows: {
			actions: {
				iRemindLate: function () {
					return this.waitFor({ id: /flowsRemind$/, actions: new Press(), errorMessage: "Hatırlatma düğmesi yok" });
				},
				/** Pencere ("fl…") içindeki ya da ekrandaki ("ff…") denetime bas. */
				iPress: function (sId) {
					return this.waitFor({ id: new RegExp(sId + "$"), searchOpenDialogs: /^fl[A-Z]/.test(sId), actions: new Press(),
						errorMessage: "Düğme yok: " + sId });
				},
				iOpenInstanceDetail: function (sInstId) {
					return this.waitFor(rowButton("flowsInstDetail", "fl", "InstId", sInstId));
				},
				iPressQueueAction: function (sId, sStepId) {
					return this.waitFor(rowButton(sId, "fl", "StepId", sStepId, true));
				},
				/** Yalnız ileti kutusunun (MessageBox) düğmesi: arkadaki pencerenin "Kapat"ı da aynı metni taşır. */
				iCloseMessageBox: function () {
					return this.waitFor({
						controlType: "sap.m.Button",
						searchOpenDialogs: true,
						matchers: function (o) {
							var oParent = o.getParent();
							return !!oParent && oParent.isA("sap.m.Dialog") && oParent.getType() === "Message";
						},
						actions: new Press(),
						errorMessage: "İleti kutusu düğmesi yok"
					});
				},
				iEnterSkipReason: function (sText) {
					return this.waitFor({ id: /flSkipReason$/, searchOpenDialogs: true, actions: new EnterText({ text: sText }),
						errorMessage: "Gerekçe alanı yok" });
				},
				iEnterAllowName: function (sId, sText) {
					return this.waitFor({ id: new RegExp(sId + "$"), actions: new EnterText({ text: sText }),
						errorMessage: "Ad alanı yok: " + sId });
				},
				iToggleAllowRow: function (sTable, sKey, sValue) {
					return this.waitFor({
						controlType: "sap.m.Switch",
						matchers: function (o) {
							var oCtx = o.getBindingContext("ff");
							return new RegExp("--" + sTable + "Active(-|$)").test(o.getId()) && !!oCtx && oCtx.getProperty(sKey) === sValue;
						},
						actions: new Press(),
						errorMessage: "Etkin anahtarı yok: " + sValue
					});
				},
				iDeleteAllowRow: function (sTable, sKey, sValue) {
					return this.waitFor(rowButton(sTable + "Delete", "ff", sKey, sValue));
				},
				iOpenDesignerOf: function (sFlowId) {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (oButton) {
							var oCtx = oButton.getBindingContext("fl");
							return /flowsDefOpenDesigner/.test(oButton.getId()) && !!oCtx && oCtx.getProperty("id") === sFlowId;
						},
						actions: new Press(),
						errorMessage: "Tasarımcı düğmesi yok: " + sFlowId
					});
				}
			},
			assertions: {
				iSeeQueue: function (aExpected) {
					return this.waitFor(rows("flQueueTable", "fl", function (a) {
						return a.map(function (o) { return o.StepId + ":" + o.statusText; }).join("|") === aExpected.join("|");
					}, "sistem adımları: " + aExpected.join(", "), true));
				},
				iSeeVars: function (aNames) {
					return this.waitFor(rows("flVarTable", "fl", function (a) {
						return a.map(function (o) { return o.Name; }).join(",") === aNames.join(",");
					}, "değişkenler: " + aNames.join(", "), true));
				},
				iSeeAllowRows: function (sTable, sKey, aExpected) {
					return this.waitFor(rows(sTable, "ff", function (a) {
						return a.map(function (o) { return o[sKey] + (o.Active ? "" : "(-)"); }).join(",") === aExpected.join(",");
					}, sTable + ": " + aExpected.join(", ")));
				},
				iSeeTables: function (iFlows, iMinInst) {
					return this.waitFor(Object.assign(table("flowsDefs", function (a) { return a.length === iFlows; },
						iFlows + " akış satırı yok"), {
						success: function () {
							Opa5.assert.ok(true, iFlows + " akış tanımı");
							return this.waitFor(Object.assign(table("flowsInst", function (a) { return a.length >= iMinInst; },
								"açık örnek yok"), {
								success: function (a) { Opa5.assert.ok(true, a[0].getItems().length + " açık örnek"); }
							}));
						}
					}));
				},
				iSeeKpis: function () {
					return this.waitFor({
						controlType: "zdh.lib.KpiTile",
						check: function (a) {
							return a.filter(function (o) { return /flowsKpi/.test(o.getId()) && o.getValue(); }).length === 4;
						},
						success: function () { Opa5.assert.ok(true, "4 KPI dolu"); },
						errorMessage: "Akış KPI'ları boş"
					});
				}
			}
		}
	});
});
