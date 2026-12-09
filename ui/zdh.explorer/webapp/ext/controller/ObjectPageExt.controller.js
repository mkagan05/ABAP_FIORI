sap.ui.define([
	"sap/ui/core/mvc/ControllerExtension",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/DateFormat",
	"zdh/explorer/ext/fragment/Preview",
	"zdh/explorer/ext/controller/DocCollab"
], function (ControllerExtension, JSONModel, DateFormat, Preview, DocCollab) {
	"use strict";

	/**
	 * Belge nesne sayfası uzantısı:
	 * - sayfa her bağlamda bir kez DocView okunur (KVKK türlerinde sunucu VIEW günlüğü yazar; $batch dışı);
	 * - önizleme denetimine güncel sürümün içerik adresi verilir;
	 * - işbirliği bölümleri (yorum, etiket, takip, erişim…) "doc" JSON modeline okunur (DocCollab.load).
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
						this._loadCollab(oView, sDocId);
						return sDocId;
					}.bind(this)).then(function (sDocId) {
						return oModel.bindContext("/DocView(" + sDocId + ")", null, { $$groupId: "$direct" }).requestObject();
					}).catch(function () {
						// Günlük okuması başarısızsa sayfa yine açılır; sunucu tarafı yetkiyi zaten denetler.
					});
				}
			}
		},

		_loadCollab: function (oView, sDocId) {
			var oDoc = oView.getModel("doc");
			if (!oDoc) {
				oDoc = new JSONModel({});
				oView.setModel(oDoc, "doc");
			}
			oDoc.setData({ docId: sDocId, busy: true, users: oDoc.getProperty("/users") || [] });
			var oComponent = this.base.getAppComponent ? this.base.getAppComponent() : null;
			var fGet = function (sName) {
				return oView.getModel(sName) || (oComponent && oComponent.getModel(sName));
			};
			var oI18n = fGet("i18n").getResourceBundle(), oLib = fGet("dh").getResourceBundle();
			var oDT = DateFormat.getDateTimeInstance({ style: "medium" }), oD = DateFormat.getDateInstance({ style: "medium" }),
				oT = DateFormat.getTimeInstance({ style: "short" });
			var oFmt = {
				text: function (sKey, aArgs) {
					var s = oI18n.getText(sKey, aArgs, true);
					return s === undefined ? oLib.getText(sKey, aArgs) : s;
				},
				dateTime: function (o) { return oDT.format(o); },
				date: function (o) { return oD.format(o); },
				time: function (o) { return oT.format(o); }
			};
			var fLoad = function () {
				var aUsers = oDoc.getProperty("/users") || [];
				var pUsers = aUsers.length ? Promise.resolve(aUsers) : fGet("collab").bindList("/UserName").requestContexts(0, 1000)
					.then(function (a) { return a.map(function (c) { return c.getObject(); }); }, function () { return []; });
				return Promise.all([pUsers, DocCollab.load({ collab: fGet("collab"), main: oView.getModel(), wf: fGet("wf"),
					docId: sDocId, fmt: oFmt })]).then(function (a) {
					if (oDoc.getProperty("/docId") !== sDocId) {
						return;
					}
					oDoc.setData(Object.assign(a[1], { users: a[0], busy: false }));
					// Prototip sekmesi "Yorumlar (n)"
					oView.findAggregatedObjects(true, function (o) {
						return o.isA(["sap.uxap.ObjectPageSection", "sap.uxap.ObjectPageSubSection"]) &&
							/Custom(Sub)?Section::Comments$/.test(o.getId());
					}).forEach(function (o) {
						o.setTitle(oI18n.getText("secCommentsN", [a[1].comments.length]));
					});
				});
			};
			oView.data("zdhReload", fLoad);
			return fLoad().catch(function () {
				oDoc.setProperty("/busy", false);
			});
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
