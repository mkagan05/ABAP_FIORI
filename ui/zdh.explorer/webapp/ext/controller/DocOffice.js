sap.ui.define([
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"sap/m/Dialog",
	"sap/m/Button",
	"zdh/lib/OfficeEditor"
], function (MessageToast, MessageBox, Dialog, Button, OfficeEditor) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	// Kilit ve sürüm alanları düzenleme sonrası yeniden okunur.
	var SIDE_EFFECTS = ["CheckedOutBy", "CheckedOutByName", "CheckedOutAt", "CheckedOutByMe", "CurVer"];

	function showError(oError) {
		MessageBox.error(oError.message || String(oError));
	}
	function action(oContext, sName, mParams) {
		var oOp = oContext.getModel().bindContext(NS + sName + "(...)", oContext, { $$groupId: "$direct" });
		Object.keys(mParams || {}).forEach(function (k) {
			oOp.setParameter(k, mParams[k]);
		});
		// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
		return oOp.execute().then(function () {
			return oOp.getBoundContext().getObject();
		});
	}

	/**
	 * "Tarayıcıda düzenle" (M4, Ruling 5: belge sayfasından kip T, değişiklik izlemeli).
	 * Sunucu editOnline ile imzalı OnlyOffice yapılandırmasını verir; tam ekran pencerede OfficeEditor açılır.
	 * Kaydetmeyi OnlyOffice geri çağrısı yapar: kapatınca kilit ve güncel sürüm yeniden okunur.
	 * @namespace zdh.explorer.ext.controller.DocOffice
	 */
	var DocOffice = {
		/**
		 * @param {{Config:string, ApiUrl:string, SessionId:string}} oResult editOnline yanıtı
		 * @returns {{apiUrl:string, config:object, sessionId:string}} düzenleyici ayarı
		 */
		editorSettings: function (oResult) {
			if (!oResult || !oResult.ApiUrl) {
				throw new Error("OnlyOffice API URL missing");
			}
			return { apiUrl: oResult.ApiUrl, config: JSON.parse(oResult.Config), sessionId: oResult.SessionId };
		},

		/** Başlık eylemi (this = ExtensionAPI, ilk bağımsız değişken sayfa bağlamı). */
		onEditOnline: function (oContext) {
			var oBundle = this.getModel("i18n").getResourceBundle();
			return Promise.all([action(oContext, "editOnline", { EditMode: "T" }), oContext.requestProperty("Title")]).then(function (a) {
				DocOffice.open(oContext, DocOffice.editorSettings(a[0]), a[1], oBundle);
			}).catch(showError);
		},

		open: function (oContext, oSettings, sTitle, oBundle) {
			var oEditor = new OfficeEditor({ apiUrl: oSettings.apiUrl, config: oSettings.config, height: "100%" });
			oEditor.attachError(function (oEvt) {
				MessageBox.error(oEvt.getParameter("message"));
			});
			var oDialog = new Dialog({
				title: oBundle.getText("ooTitle", [sTitle]),
				stretch: true,
				contentHeight: "100%",
				verticalScrolling: false,
				content: [oEditor],
				buttons: [
					new Button({
						id: "zdhOffice--officeSave",
						text: oBundle.getText("ooSave"),
						press: function () {
							action(oContext, "forceSave").then(function () {
								MessageToast.show(oBundle.getText("ooSaved"));
							}, showError);
						}
					}),
					new Button({
						id: "zdhOffice--officeClose",
						text: oBundle.getText("ooClose"),
						type: "Emphasized",
						press: function () {
							oDialog.close();
						}
					})
				],
				afterOpen: function () {
					oEditor.open().catch(function () {
						// error olayı iletiyi gösterir
					});
				},
				beforeClose: function () {
					oEditor.close();
				},
				afterClose: function () {
					oDialog.destroy();
					oContext.requestSideEffects(SIDE_EFFECTS).catch(function () {
						// bağlam bu arada değiştiyse yenileme gereksiz
					});
				}
			});
			oEditor.attachRequestClose(function () {
				oDialog.close();
			});
			oDialog.open();
			return oDialog;
		}
	};
	return DocOffice;
});
