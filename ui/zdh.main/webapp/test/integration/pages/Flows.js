sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	function table(sId, fnCheck, sMsg) {
		return {
			id: new RegExp(sId + "$"),
			check: function (a) { return !a[0].getBusy() && fnCheck(a[0].getItems()); },
			errorMessage: sMsg
		};
	}

	Opa5.createPageObjects({
		onTheFlows: {
			actions: {
				iRemindLate: function () {
					return this.waitFor({ id: /flowsRemind$/, actions: new Press(), errorMessage: "Hatırlatma düğmesi yok" });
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
