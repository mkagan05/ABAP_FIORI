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
					// Önizleme güncel sürümü izler: "Yeni sürüm" sonrası bağlam yenilenince CurVer değişir.
					if (this._oCurVer) {
						this._oCurVer.destroy();
					}
					this._oCurVer = oModel.bindProperty("CurVer", oContext);
					this._oCurVer.attachChange(function () {
						this._updatePreview(oView, oContext);
					}.bind(this));
					this._oCurVer.initialize();
					oContext.requestProperty("DocId").then(function (sDocId) {
						return oModel.bindContext("/DocView(" + sDocId + ")", null, { $$groupId: "$direct" }).requestObject();
					}).catch(function () {
						// Günlük okuması başarısızsa sayfa yine açılır; sunucu tarafı yetkiyi zaten denetler.
					});
				}
			}
		},

		_updatePreview: function (oView, oContext) {
			Promise.all([oContext.requestProperty("DocId"), oContext.requestProperty("CurVer")]).then(function (aVal) {
				var oPreview = this._findPreview(oView);
				if (oPreview && aVal[0] && aVal[1]) {
					oPreview.setSrc(Preview.src(oView.getModel().getServiceUrl(), aVal[0], aVal[1]));
				}
			}.bind(this)).catch(function () {
				// Bağlam bu arada değiştiyse önizleme yeni bağlamla güncellenir.
			});
		},

		_findPreview: function (oView) {
			var aFound = oView.findAggregatedObjects(true, function (oCtrl) {
				return oCtrl.isA("zdh.lib.DocPreview");
			});
			return aFound[0];
		}
	});
});
