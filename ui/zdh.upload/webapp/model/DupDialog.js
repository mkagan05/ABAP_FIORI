sap.ui.define([
	"sap/m/Dialog",
	"sap/m/Button",
	"sap/m/Link",
	"sap/m/Text",
	"sap/m/TextArea",
	"sap/m/VBox",
	"sap/m/library",
	"zdh/lib/AppNav"
], function (Dialog, Button, Link, Text, TextArea, VBox, mobileLibrary, AppNav) {
	"use strict";

	/**
	 * Mükerrer isabet iletişim kutusu. Görünür isabet belge sayfasına bağlantı verir; görünmeyen isabet
	 * için yalnız genel metin (msg.dupHidden) gösterilir, belge kimliği/başlığı sızmaz.
	 * Devam etmek için gerekçe zorunludur (sunucuda sürüm DupReason alanına yazılır).
	 */
	return {
		/**
		 * @param {{Kind: string, Visible: boolean, DocId: string, Title: string}[]} aHits checkDuplicate sonucu
		 * @param {module:sap/base/i18n/ResourceBundle} oBundle zdh.lib metinleri
		 * @param {string} sFileName dosya adı (başlıkta)
		 * @returns {{dialog: sap.m.Dialog, result: Promise<{proceed: boolean, reason: string}>}} kutu ve sonuç
		 */
		create: function (aHits, oBundle, sFileName) {
			var fnResolve;
			var oResult = new Promise(function (resolve) {
				fnResolve = resolve;
			});
			var aItems = [new Text({ text: oBundle.getText("msg.dupFound") })];
			var bHidden = false;
			aHits.forEach(function (oHit) {
				if (oHit.Visible && oHit.DocId) {
					aItems.push(new Link({ text: oHit.Title || oHit.DocId, href: AppNav.documentHref(oHit.DocId), target: "_blank" }));
				} else {
					bHidden = true;
				}
			});
			if (bHidden) {
				aItems.push(new Text({ text: oBundle.getText("msg.dupHidden") }));
			}
			var oReason = new TextArea({ width: "100%", rows: 3, placeholder: oBundle.getText("msg.dupReason"), required: true });
			aItems.push(oReason);

			var oDialog = new Dialog({
				title: sFileName,
				type: mobileLibrary.DialogType.Message,
				state: "Warning",
				content: [new VBox({ items: aItems }).addStyleClass("sapUiSmallMargin")],
				beginButton: new Button({
					text: oBundle.getText("common.upload"),
					type: "Emphasized",
					enabled: false,
					press: function () {
						fnResolve({ proceed: true, reason: oReason.getValue().trim() });
						oDialog.close();
					}
				}),
				endButton: new Button({
					text: oBundle.getText("common.cancel"),
					press: function () {
						fnResolve({ proceed: false, reason: "" });
						oDialog.close();
					}
				}),
				afterClose: function () {
					fnResolve({ proceed: false, reason: "" });
				}
			});
			oReason.attachLiveChange(function () {
				oDialog.getBeginButton().setEnabled(!!oReason.getValue().trim());
			});
			return { dialog: oDialog, result: oResult };
		}
	};
});
