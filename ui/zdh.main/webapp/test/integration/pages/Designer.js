sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function nodes(oCanvas) {
		var o = oCanvas.getDomRef();
		return o ? o.querySelectorAll("[data-node]").length : 0;
	}
	var iBefore = 0;
	var sSaved = null;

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
				},
				iEnterValue: function (sId, sText) {
					return this.waitFor({
						id: new RegExp(sId + "$"),
						actions: new EnterText({ text: sText }),
						errorMessage: "Giriş alanı yok: " + sId
					});
				},
				iEnterAssignLine: function (iIndex, sText) {
					return this.waitFor({
						controlType: "sap.m.Input",
						matchers: function (o) { return /dsAssignLine/.test(o.getId()); },
						check: function (a) { return a.length > iIndex; },
						success: function (a) {
							new EnterText({ text: sText }).executeOn(a[iIndex]);
						},
						errorMessage: "Atama satırı yok: " + iIndex
					});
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
				iSeeText: function (sId, sText) {
					return this.waitFor({
						id: new RegExp(sId + "$"),
						check: function (a) { return a[0].getText() === sText && a[0].getVisible(); },
						success: function () { Opa5.assert.ok(true, sId + ": " + sText); },
						errorMessage: sId + " metni " + sText + " değil"
					});
				},
				iSeeParamChoices: function (sId, aKeys) {
					return this.waitFor({
						controlType: "sap.m.Select",
						matchers: function (o) { return new RegExp(sId).test(o.getId()); },
						check: function (a) {
							return JSON.stringify(a[0].getItems().map(function (i) { return i.getKey(); })) === JSON.stringify(aKeys);
						},
						success: function () { Opa5.assert.ok(true, "parametreler: " + aKeys.join(", ")); },
						errorMessage: "Parametre seçenekleri " + aKeys.join(", ") + " değil"
					});
				},
				iSeeTryRow: function (sSection, sName, sValue) {
					return this.waitFor({
						id: /tryTable$/,
						check: function (a) {
							return a[0].getItems().some(function (oItem) {
								var o = oItem.getBindingContext("ds").getObject();
								return o.section === sSection && o.name === sName && o.value === sValue;
							});
						},
						success: function () { Opa5.assert.ok(true, "deneme satırı: " + sSection + " " + sName + " = " + sValue); },
						errorMessage: "Deneme satırı yok: " + sSection + " " + sName + " = " + sValue
					});
				},
				iSeeStepKind: function (sKind) {
					return this.waitFor({
						id: /dsStepKind$/,
						check: function (a) { return a[0].getText() === sKind; },
						success: function () { Opa5.assert.ok(true, "özellik paneli: " + sKind); },
						errorMessage: "Özellik paneli " + sKind + " değil"
					});
				},
				/** Kaydedilen grafiği sahte servisten (getGraph) okur; metinlerin hepsi içinde olmalı. */
				iSeeSavedGraphWith: function (sFlow, iVer, aTexts) {
					sSaved = null;
					return this.waitFor({
						id: /dsCanvas$/,
						success: function (a) {
							var oModel = a[0].getModel("wf");
							var oGet = oModel.bindContext("/Flow(FlowId='" + sFlow + "',Ver=" + iVer + ")/com.sap.gateway.srvd.zui_dh_wf.v0001.getGraph(...)");
							// UI5 1.108'de invoke( ) yok; execute( ) tek yol.
							// ui5lint-disable-next-line no-deprecated-api
							oGet.execute().then(function () {
								sSaved = oGet.getBoundContext().getProperty("Graph");
							});
							return this.waitFor({
								check: function () { return sSaved !== null; },
								success: function () {
									aTexts.forEach(function (s) {
										Opa5.assert.ok(sSaved.indexOf(s) >= 0, "kaydedilen grafikte: " + s);
									});
								},
								errorMessage: "getGraph yanıtı yok"
							});
						},
						errorMessage: "Tuval yok"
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
