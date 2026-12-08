sap.ui.define([
	"sap/m/Dialog",
	"sap/m/TextArea",
	"sap/m/Button",
	"sap/m/Label",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"zdh/lib/ODataHttp",
	"zdh/explorer/ext/controller/NewVersionFlow"
], function (Dialog, TextArea, Button, Label, MessageToast, MessageBox, ODataHttp, NewVersionFlow) {
	"use strict";

	function askReason(oBundle) {
		return new Promise(function (resolve) {
			var oText = new TextArea({ width: "100%", rows: 3, liveChange: function () {
				oOk.setEnabled(!!oText.getValue().trim());
			} });
			var oOk = new Button({ text: oBundle.getText("newVersionContinue"), type: "Emphasized", enabled: false,
				press: function () {
					resolve(oText.getValue().trim());
					oDialog.close();
				} });
			var oDialog = new Dialog({
				title: oBundle.getText("newVersionReasonTitle"),
				type: "Message",
				state: "Warning",
				content: [new Label({ text: oBundle.getText("newVersionReason"), labelFor: oText, wrapping: true }), oText],
				beginButton: oOk,
				endButton: new Button({ text: oBundle.getText("cancel"), press: function () {
					resolve(null);
					oDialog.close();
				} }),
				afterClose: function () {
					oDialog.destroy();
				}
			});
			oDialog.open();
		});
	}

	/**
	 * Nesne sayfası başlık eylemi "Yeni sürüm" (manifest: content.header.actions.newVersion).
	 * FE eylem işleyicisi: this = ExtensionAPI, ilk bağımsız değişken sayfanın bağlamı.
	 */
	var NewVersion = {
		/** Dosya seçtirir; testte değiştirilebilir. @returns {Promise<File|null>} */
		pickFile: function () {
			return new Promise(function (resolve) {
				var oInput = document.createElement("input");
				oInput.type = "file";
				oInput.addEventListener("change", function () {
					resolve(oInput.files[0] || null);
				});
				oInput.click();
			});
		},

		onPress: function (oContext) {
			var oBundle = this.getModel("i18n").getResourceBundle();
			var oModel = oContext.getModel();
			return NewVersion.pickFile().then(function (oFile) {
				if (!oFile) {
					return null;
				}
				return oContext.requestProperty("DocId").then(function (sDocId) {
					return NewVersionFlow.run(oFile, sDocId, {
						http: new ODataHttp(oModel.getServiceUrl()),
						base64: ODataHttp.base64,
						askReason: askReason.bind(null, oBundle)
					});
				}).then(function (oResult) {
					if (oResult.status === "ok") {
						MessageToast.show(oBundle.getText("newVersionDone"));
						// Sürüm tablosu ve önizleme (CurVer dinleyicisi, ObjectPageExt) yeni sürümü gösterir.
						oContext.refresh();
					}
				});
			}).catch(function (oError) {
				MessageBox.error(oBundle.getText("newVersionFailed", [oError.message || String(oError)]));
			});
		}
	};
	return NewVersion;
});
