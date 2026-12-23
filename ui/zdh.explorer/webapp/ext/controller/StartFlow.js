sap.ui.define([
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"zdh/lib/ODataHttp"
], function (MessageToast, MessageBox, ODataHttp) {
	"use strict";

	/**
	 * Nesne sayfası başlık eylemi "Akış başlat" (manifest: content.header.actions.startFlow; belge türünde
	 * WfId varsa görünür). Akış servisinin (ZUI_DH_WF) FlowInstance.startFlow toplu eylemini çağırır; açık
	 * akışı olan belgede sunucu 089 iletisini döndürür, ileti olduğu gibi gösterilir.
	 */
	var StartFlow = {
		ACTION: "FlowInstance/com.sap.gateway.srvd.zui_dh_wf.v0001.startFlow",

		/** @returns {Promise<object|null>} akış atanmamışsa null (istek yok) */
		run: function (oHttp, sDocId, sFlowId) {
			if (!sFlowId) {
				return Promise.resolve(null);
			}
			return oHttp.post(StartFlow.ACTION, { DocId: sDocId, FlowId: sFlowId });
		},

		/** FE eylem işleyicisi: this = ExtensionAPI, ilk bağımsız değişken sayfanın bağlamı. */
		onPress: function (oContext) {
			var oBundle = this.getModel("i18n").getResourceBundle(),
				oHttp = new ODataHttp(this.getModel("cfg").getProperty("/wfUrl"));
			return Promise.all([oContext.requestProperty("DocId"), oContext.requestProperty("WfId")]).then(function (a) {
				return StartFlow.run(oHttp, a[0], a[1]);
			}).then(function (v) {
				if (v) {
					MessageToast.show(oBundle.getText("startFlowDone"));
				}
			}, function (oError) {
				MessageBox.error(oError.message || String(oError));
			});
		}
	};
	return StartFlow;
});
