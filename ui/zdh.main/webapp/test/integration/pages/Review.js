sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	function changeList(fnCheck, sMsg) {
		return {
			id: /rvChangeList$/,
			check: function (a) { return !a[0].getBusy() && fnCheck(a[0]); },
			errorMessage: sMsg
		};
	}

	function decide(iIndex, sId) {
		var rId = new RegExp(sId + "$"), rIdx = new RegExp("--" + sId + "-");
		return this.waitFor(Object.assign(changeList(function (oList) {
			return oList.getItems().length > iIndex;
		}, "değişiklik yok"), {
			actions: function (oList) {
				var oBtn = oList.getItems()[iIndex].findAggregatedObjects(true, function (o) {
					return rId.test(o.getId().split("-").slice(0, -1).join("-")) || rIdx.test(o.getId());
				})[0];
				new Press().executeOn(oBtn);
			}
		}));
	}

	Opa5.createPageObjects({
		onTheReview: {
			actions: {
				iPress: function (sId) {
					return this.waitFor({ id: new RegExp(sId + "$"), actions: new Press(), errorMessage: "Düğme yok: " + sId });
				},
				iOpenHash: function (sHash) {
					return this.waitFor({
						success: function () { Opa5.getWindow().location.hash = "#" + sHash; }
					});
				},
				iPressReviewTask: function (iIndex) {
					return this.waitFor({
						id: /rvTaskList$/,
						check: function (a) { return a[0].getItems().length > iIndex; },
						actions: function (oList) { new Press().executeOn(oList.getItems()[iIndex]); },
						errorMessage: "İnceleme görevi yok"
					});
				},
				iAcceptChange: function (iIndex) {
					return decide.call(this, iIndex, "rvAccept");
				},
				iRejectChange: function (iIndex) {
					return decide.call(this, iIndex, "rvReject");
				},
				iCompare: function (iA, iB) {
					return this.waitFor({
						id: /rvCmpA$/,
						check: function (a) { return a[0].getItems().length >= 2; },
						success: function (a) {
							a[0].setSelectedKey(String(iA));
							Opa5.getWindow().sap.ui.getCore().byId(a[0].getId().replace(/rvCmpA$/, "rvCmpB")).setSelectedKey(String(iB));
						},
						errorMessage: "Karşılaştırma seçimleri yok"
					}).and.iPress("rvCompare");
				}
			},
			assertions: {
				iSeeReviewTasks: function (iCount) {
					return this.waitFor({
						id: /rvTaskList$/,
						check: function (a) { return a[0].getItems().length === iCount; },
						success: function () { Opa5.assert.ok(true, iCount + " inceleme görevi"); },
						errorMessage: iCount + " inceleme görevi yok"
					});
				},
				iSeeSteps: function (aLabels, sCurrent) {
					var sGot = "";
					return this.waitFor({
						id: /rvSteps$/,
						check: function (a) {
							var aItems = a[0].getItems();
							sGot = aItems.map(function (o) { return o.data("label") + (o.data("state") === "current" ? "*" : ""); }).join(",");
							return sGot === aLabels.map(function (s) { return s === sCurrent ? s + "*" : s; }).join(",");
						},
						success: function () { Opa5.assert.ok(true, "adımlar: " + sGot); },
						error: function () { Opa5.assert.ok(false, "adımlar: " + sGot); }
					});
				},
				iSeeChanges: function (iCount) {
					return this.waitFor(Object.assign(changeList(function (oList) {
						return oList.getItems().length === iCount;
					}, iCount + " değişiklik yok"), {
						success: function () { Opa5.assert.ok(true, iCount + " değişiklik"); }
					}));
				},
				iSeePending: function (sText) {
					return this.waitFor({
						id: /rvPendingChip$/,
						check: function (a) { return a[0].getText() === sText; },
						success: function () { Opa5.assert.ok(true, sText); },
						errorMessage: "sayaç " + sText + " değil"
					});
				},
				iSeeChangeState: function (iIndex, sText) {
					return this.waitFor(Object.assign(changeList(function (oList) {
						var oItem = oList.getItems()[iIndex];
						return oItem && oItem.findAggregatedObjects(true, function (o) {
							return o.isA("sap.m.ObjectStatus") && o.getVisible() && o.getText() === sText;
						}).length === 1;
					}, "değişiklik durumu " + sText + " değil"), {
						success: function () { Opa5.assert.ok(true, "durum: " + sText); }
					}));
				},
				iSeeDiffInsert: function (sText) {
					return this.waitFor({
						searchOpenDialogs: true,
						id: /rvDiffText$/,
						check: function (a) {
							var oDom = a[0].getDomRef();
							return !!oDom && Array.prototype.some.call(oDom.querySelectorAll(".zdhDiffIns"), function (o) {
								return o.textContent === sText;
							});
						},
						success: function () { Opa5.assert.ok(true, "eklenen: " + sText); },
						errorMessage: "karşılaştırmada eklenen yok: " + sText
					});
				}
			}
		}
	});
});
