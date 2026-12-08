sap.ui.define(["sap/ui/core/mvc/ControllerExtension"], function (ControllerExtension) {
	"use strict";

	/**
	 * Belge nesne sayfası uzantısı: sayfa her açılışta bir kez DocView okunur
	 * (KVKK türlerinde sunucu erişim günlüğüne VIEW yazar). İstek toplu işe ($batch) girmez.
	 */
	return ControllerExtension.extend("zdh.explorer.ext.controller.ObjectPageExt", {
		override: {
			routing: {
				onAfterBinding: function (oContext) {
					if (!oContext || oContext === this._oLogged) {
						return;
					}
					this._oLogged = oContext;
					var oModel = this.base.getView().getModel();
					oContext.requestProperty("DocId").then(function (sDocId) {
						return oModel.bindContext("/DocView(" + sDocId + ")", null, { $$groupId: "$direct" }).requestObject();
					}).catch(function () {
						// Günlük okuması başarısızsa sayfa yine açılır; sunucu tarafı yetkiyi zaten denetler.
					});
				}
			}
		}
	});
});
