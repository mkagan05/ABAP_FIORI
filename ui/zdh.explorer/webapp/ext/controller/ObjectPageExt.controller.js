sap.ui.define([
	"sap/ui/core/mvc/ControllerExtension",
	"zdh/explorer/ext/fragment/Preview"
], function (ControllerExtension, Preview) {
	"use strict";

	/**
	 * Belge nesne sayfası uzantısı:
	 * - sayfa her bağlamda bir kez DocView okunur (KVKK türlerinde sunucu VIEW günlüğü yazar; $batch dışı);
	 * - önizleme denetimine güncel sürümün içerik adresi verilir.
	 */
	return ControllerExtension.extend("zdh.explorer.ext.controller.ObjectPageExt", {
		override: {
			routing: {
				onAfterBinding: function (oContext) {
					if (!oContext || oContext === this._oLogged) {
						return;
					}
					this._oLogged = oContext;
					var oView = this.base.getView();
					var oModel = oView.getModel();
					Promise.all([oContext.requestProperty("DocId"), oContext.requestProperty("CurVer")]).then(function (aVal) {
						var oPreview = this._findPreview(oView);
						if (oPreview) {
							oPreview.setSrc(Preview.src(oModel.getServiceUrl(), aVal[0], aVal[1]));
						}
						return oModel.bindContext("/DocView(" + aVal[0] + ")", null, { $$groupId: "$direct" }).requestObject();
					}.bind(this)).catch(function () {
						// Günlük okuması başarısızsa sayfa yine açılır; sunucu tarafı yetkiyi zaten denetler.
					});
				}
			}
		},

		_findPreview: function (oView) {
			var aFound = oView.findAggregatedObjects(true, function (oCtrl) {
				return oCtrl.isA("zdh.lib.DocPreview");
			});
			return aFound[0];
		}
	});
});
