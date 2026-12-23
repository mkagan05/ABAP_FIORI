sap.ui.define([
	"sap/ui/core/mvc/ControllerExtension",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/DateFormat",
	"zdh/explorer/ext/fragment/Preview",
	"zdh/explorer/ext/controller/DocCollab",
	"zdh/explorer/ext/controller/DocMarkup",
	"zdh/lib/i18n"
], function (ControllerExtension, JSONModel, DateFormat, Preview, DocCollab, DocMarkup, libI18n) {
	"use strict";

	/**
	 * Belge nesne sayfası uzantısı:
	 * - sayfa her bağlamda bir kez DocView okunur (KVKK türlerinde sunucu VIEW günlüğü yazar; $batch dışı);
	 * - önizleme denetimine güncel sürümün içerik adresi verilir;
	 * - işbirliği bölümleri (yorum, etiket, takip, erişim…) "doc" JSON modeline okunur (DocCollab.load);
	 * - "work" JSON modeli (M4): güncel sürümün dosya türü, başlık eylemlerinin görünürlüğü (Tarayıcıda düzenle,
	 *   İşaretle) ve işaretler (DocMarkup).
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
						this._loadWork(oView, oContext);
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
				// tk* (akış geçmişi) anahtarları zdh.lib iletilerindedir (messagebundle), ortak i18n'de değil.
				text: DocCollab.textFrom([oI18n, oLib, libI18n]),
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

		_workModel: function (oView) {
			var oWork = oView.getModel("work");
			if (!oWork) {
				oWork = new JSONModel({ markup: false, showMarks: true, marks: [], shown: [], office: false, markable: false });
				oView.setModel(oWork, "work");
			}
			return oWork;
		},

		_loadWork: function (oView, oContext) {
			var oWork = this._workModel(oView);
			var oComponent = this.base.getAppComponent ? this.base.getAppComponent() : null;
			var oCollab = oView.getModel("collab") || (oComponent && oComponent.getModel("collab"));
			var oMain = oView.getModel();
			return Promise.all([oContext.requestProperty("DocId"), oContext.requestProperty("CurVer")]).then(function (a) {
				var sDocId = a[0], iVer = a[1];
				if (!sDocId || !iVer) {
					return null;
				}
				if (oWork.getProperty("/docId") !== sDocId) {
					oWork.setData({ docId: sDocId, verNo: iVer, markup: false, showMarks: true, marks: [], shown: [],
						office: false, markable: false });
				}
				oWork.setProperty("/verNo", iVer);
				var pWork = oCollab.bindContext("/DocWork(" + sDocId + ")").requestObject().catch(function () {
					return null;
				});
				var pVer = oMain.bindContext("/DocVersion(DocId=" + sDocId + ",VerNo=" + iVer + ")").requestObject().catch(function () {
					return null;
				});
				return Promise.all([pWork, pVer]).then(function (b) {
					if (oWork.getProperty("/docId") !== sDocId || oWork.getProperty("/verNo") !== iVer) {
						return null;
					}
					var oFlags = DocMarkup.flags(b[0]);
					oWork.setProperty("/office", oFlags.office);
					oWork.setProperty("/markable", oFlags.markable);
					oWork.setProperty("/docx", !!b[0] && b[0].FileKind === "DOCX");
					oWork.setProperty("/fileName", b[1] ? b[1].FileName : "");
					oWork.setProperty("/mime", b[1] ? b[1].Mime : "");
					return oFlags.markable ? DocMarkup.load(oCollab, oWork) : null;
				});
			}).catch(function () {
				// Çalışma durumu okunamazsa düğmeler gizli kalır.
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
