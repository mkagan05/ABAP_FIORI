sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	function nodes(oCanvas) {
		var o = oCanvas.getDomRef();
		return o ? o.querySelectorAll("[data-node]").length : 0;
	}
	var iBefore = 0;

	Opa5.createPageObjects({
		onTheDesigner: {
			actions: {
				iClickStep: function (sId) {
					return this.waitFor({
						id: /dsCanvas$/,
						check: function (a) { return !!a[0].getDomRef() && !!a[0].getDomRef().querySelector("[data-node=\"" + sId + "\"]"); },
						actions: function (oCanvas) {
							iBefore = nodes(oCanvas);
							oCanvas.getDomRef().querySelector("[data-node=\"" + sId + "\"] text")
								.dispatchEvent(new MouseEvent("click", { bubbles: true }));
						},
						errorMessage: "Tuvalde adım yok: " + sId
					});
				},
				iPressPalette: function (sKind) {
					return this.waitFor({
						controlType: "sap.m.CustomListItem",
						matchers: function (oItem) {
							var oCtx = oItem.getBindingContext("ds");
							return /dsPaletteItem/.test(oItem.getId()) && !!oCtx && oCtx.getProperty("key") === sKind;
						},
						actions: new Press(),
						errorMessage: "Palette öğe yok: " + sKind
					});
				},
				iPress: function (sId) {
					return this.waitFor({ id: new RegExp(sId + "$"), actions: new Press(), errorMessage: "Düğme yok: " + sId });
				}
			},
			assertions: {
				iSeeSteps: function (iCount) {
					return this.waitFor({
						id: /dsCanvas$/,
						check: function (a) { return nodes(a[0]) === iCount; },
						success: function () { Opa5.assert.ok(true, iCount + " adım çizildi"); },
						errorMessage: iCount + " adım yok"
					});
				},
				iSeeOneStepMore: function () {
					return this.waitFor({
						id: /dsCanvas$/,
						check: function (a) { return nodes(a[0]) === iBefore + 1; },
						success: function () { Opa5.assert.ok(true, "adım eklendi: " + (iBefore + 1)); },
						errorMessage: "adım eklenmedi"
					});
				},
				iSeePanelFor: function (sKind, iOuts) {
					return this.waitFor({
						id: /dsStepKind$/,
						check: function (a) { return a[0].getText() === sKind; },
						success: function () {
							Opa5.assert.ok(true, "özellik paneli: " + sKind);
							return this.waitFor({
								id: /dsOuts$/,
								check: function (a) { return a[0].getItems().length === iOuts; },
								success: function () { Opa5.assert.ok(true, iOuts + " dal"); },
								errorMessage: iOuts + " dal yok"
							});
						},
						errorMessage: "Özellik paneli " + sKind + " değil"
					});
				},
				iSeeVersion: function (sText) {
					return this.waitFor({
						id: /dsVer$/,
						check: function (a) { return a[0].getText() === sText; },
						success: function () { Opa5.assert.ok(true, "sürüm: " + sText); },
						errorMessage: "Sürüm çipi " + sText + " değil"
					});
				}
			}
		}
	});
});
