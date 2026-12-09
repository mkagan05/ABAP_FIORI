sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press"
], function (Opa5, Press) {
	"use strict";

	function bellBadge() {
		var oBtn = Opa5.getJQuery()("[id$='notificationsButton']")[0];
		return oBtn ? oBtn.getAttribute("data-zdh-badge") || "" : null;
	}

	Opa5.createPageObjects({
		onTheShares: {
			actions: {
				iRevokeRow: function (iIndex) {
					return this.waitFor({
						id: /sharesTable$/,
						check: function (a) { return a[0].getItems().length > iIndex; },
						success: function (a) {
							var oBtn = a[0].getItems()[iIndex].findAggregatedObjects(true, function (c) {
								return /sharesRevoke/.test(c.getId());
							})[0];
							new Press().executeOn(oBtn);
						},
						errorMessage: "paylaşım satırı yok: " + iIndex
					});
				},
				iConfirm: function () {
					return this.waitFor({
						controlType: "sap.m.Button",
						searchOpenDialogs: true,
						matchers: function (o) { return o.getType() === "Emphasized" || o.getText() === "OK"; },
						actions: new Press(),
						errorMessage: "onay düğmesi yok"
					});
				},
				iOpenBell: function () {
					return this.waitFor({ id: /notificationsButton$/, actions: new Press(), errorMessage: "zil yok" });
				},
				iPressNotification: function (sTextPart) {
					return this.waitFor({
						controlType: "sap.m.StandardListItem",
						searchOpenDialogs: true,
						matchers: function (o) { return /notifItem/.test(o.getId()) && o.getTitle().indexOf(sTextPart) >= 0; },
						actions: new Press(),
						errorMessage: "bildirim yok: " + sTextPart
					});
				}
			},
			assertions: {
				iSeeShares: function (iRows, iKpis) {
					return this.waitFor({
						id: /sharesTable$/,
						check: function (a) {
							var aKpi = Opa5.getPlugin().getMatchingControls({ controlType: "zdh.lib.KpiTile" }).filter(function (o) {
								return /sharesKpi/.test(o.getId()) && o.getValue();
							});
							return !a[0].getBusy() && a[0].getItems().length === iRows && aKpi.length === iKpis;
						},
						success: function () {
							Opa5.assert.ok(true, iRows + " paylaşım, " + iKpis + " KPI");
						},
						errorMessage: iRows + " paylaşım satırı ya da " + iKpis + " KPI yok"
					});
				},
				iSeeRowStatus: function (iIndex, sText) {
					return this.waitFor({
						id: /sharesTable$/,
						check: function (a) {
							var oRow = a[0].getItems()[iIndex];
							return !!oRow && oRow.getCells().some(function (c) {
								return /sharesStatus/.test(c.getId()) && c.getText() === sText;
							});
						},
						success: function () {
							Opa5.assert.ok(true, "satır " + iIndex + ": " + sText);
						},
						errorMessage: "satır " + iIndex + " durumu " + sText + " değil"
					});
				},
				iSeeBellCount: function (sCount) {
					return this.waitFor({
						check: function () { return bellBadge() === sCount; },
						success: function () {
							Opa5.assert.ok(true, "zil: " + sCount);
						},
						errorMessage: "zil sayısı " + sCount + " değil"
					});
				},
				iSeeBoldNotifications: function (iCount) {
					return this.waitFor({
						controlType: "sap.m.StandardListItem",
						searchOpenDialogs: true,
						check: function (a) {
							return a.filter(function (o) { return /notifItem/.test(o.getId()) && o.data("zdh-unread") === "true"; })
								.length === iCount;
						},
						success: function () {
							Opa5.assert.ok(true, iCount + " okunmamış bildirim kalın");
						},
						errorMessage: iCount + " okunmamış bildirim görünmüyor"
					});
				}
			}
		}
	});
});
