sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	var iBefore = 0;

	function list(fnCheck, sMsg) {
		return {
			id: /taskList$/,
			check: function (aLists) {
				var oList = aLists[0];
				return !oList.getBusy() && oList.getItems().length > 0 && fnCheck(oList);
			},
			errorMessage: sMsg
		};
	}

	Opa5.createPageObjects({
		onTheTasks: {
			actions: {
				iPress: function (sId) {
					return this.waitFor({ id: new RegExp(sId + "$"), actions: new Press(), errorMessage: "Düğme yok: " + sId });
				},
				iRememberTaskCount: function () {
					return this.waitFor(Object.assign(list(function (oList) {
						iBefore = oList.getItems().length;
						return true;
					}, "Görev listesi boş")));
				},
				iEnterNote: function (sText) {
					return this.waitFor({ id: /taskNote$/, actions: new EnterText({ text: sText }), errorMessage: "Açıklama alanı yok" });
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
				},
				iChooseSubstitute: function (sUser) {
					return this.waitFor({
						id: /substUser$/,
						check: function (a) { return a[0].getItems().length > 0; },
						actions: function (oCombo) { oCombo.setSelectedKey(sUser); },
						errorMessage: "Vekil seçimi yok"
					});
				}
			},
			assertions: {
				iSeeErrorBox: function (sText) {
					return this.waitFor({
						controlType: "sap.m.Dialog",
						searchOpenDialogs: true,
						matchers: function (o) { return o.getType && o.getType() === "Message" && o.$().text().indexOf(sText) >= 0; },
						success: function () { Opa5.assert.ok(true, "hata iletisi: " + sText); },
						errorMessage: "hata iletisi yok: " + sText
					});
				},
				iSeeTasksWithFirstSelected: function (iCount) {
					return this.waitFor(Object.assign(list(function (oList) {
						return oList.getItems().length === iCount && oList.getSelectedItem() === oList.getItems()[0];
					}, iCount + " görev ve ilk seçili değil"), {
						success: function (aLists) {
							var oItem = aLists[0].getSelectedItem();
							Opa5.assert.ok(true, iCount + " görev; seçili: " + oItem.getBindingContext("tk").getProperty("title"));
						}
					}));
				},
				iSeeDetailOf: function (sStep) {
					return this.waitFor({
						id: /taskHeader$/,
						check: function (a) { return a[0].getTitle() === sStep; },
						success: function () { Opa5.assert.ok(true, "ayrıntı: " + sStep); },
						errorMessage: "Ayrıntı başlığı " + sStep + " değil"
					});
				},
				iSeeTimeline: function () {
					return this.waitFor({
						id: /taskTimeline$/,
						check: function (a) {
							var aItems = a[0].getItems();
							return aItems.length > 1 && aItems.some(function (o) { return o.getState() === "current"; });
						},
						success: function () { Opa5.assert.ok(true, "akış geçmişinde bekleyen adım"); },
						errorMessage: "Akış geçmişi boş"
					});
				},
				iSeeOneTaskLess: function () {
					return this.waitFor(Object.assign(list(function (oList) {
						return oList.getItems().length === iBefore - 1;
					}, "görev listeden düşmedi"), {
						success: function () { Opa5.assert.ok(true, "görev listeden düştü: " + (iBefore - 1)); }
					}));
				},
				iSeeNoteError: function () {
					return this.waitFor({
						id: /taskNote$/,
						check: function (a) { return a[0].getValueState() === "Error"; },
						success: function () { Opa5.assert.ok(true, "açıklama alanı hatalı"); },
						errorMessage: "Açıklama alanı hata durumunda değil"
					});
				}
			}
		}
	});
});
