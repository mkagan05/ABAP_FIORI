sap.ui.define([
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"sap/ui/model/Filter",
	"zdh/lib/markupPdf",
	"zdh/lib/i18n",
	"zdh/explorer/ext/fragment/Preview",
	"zdh/explorer/ext/controller/CollabPost"
], function (MessageToast, MessageBox, Filter, markupPdf, libI18n, Preview, CollabPost) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var OFFICE = ["DOCX", "XLSX", "PPTX"];
	var MARKABLE = ["PDF", "IMAGE"];

	function viewOf(oControl) {
		var o = oControl;
		while (o && !o.isA("sap.ui.core.mvc.View")) {
			o = o.getParent();
		}
		return o;
	}
	function text(oControl, sKey, aArgs) {
		return oControl.getModel("i18n").getResourceBundle().getText(sKey, aArgs);
	}
	function showError(oError) {
		MessageBox.error(oError.message || String(oError));
	}

	/**
	 * Belge sayfasında işaretleme (M4): işaretler ZUI_DH_COLLAB Markup kümesinde, sürüme bağlı.
	 * "work" JSON modeli (ObjectPageExt kurar): docId, verNo, fileName, mime, markup (açık mı), showMarks,
	 * marks (tümü), shown (katmana giden), office, markable.
	 * @namespace zdh.explorer.ext.controller.DocMarkup
	 */
	var DocMarkup = {
		/**
		 * @param {object} oMark katmanın create olayındaki işaret
		 * @param {string} sDocId belge
		 * @param {number} iVer sürüm
		 * @returns {object} Markup oluşturma yükü
		 */
		payload: function (oMark, sDocId, iVer) {
			return { DocId: sDocId, VerNo: iVer, PageNo: oMark.PageNo, Kind: oMark.Kind, Geom: oMark.Geom, Color: oMark.Color,
				Text: oMark.Text || "", Stamp: oMark.Stamp || "" };
		},

		/** @returns {boolean} yalnız kendi işareti silinebilir (sunucu 131 ile yine denetler) */
		canDelete: function (oMark) {
			return !!(oMark && oMark.IsMine === true);
		},

		/** @returns {object[]} katmana gidecek işaretler */
		shown: function (aMarks, bShow) {
			return bShow ? aMarks : [];
		},

		/**
		 * @param {object} oWork DocWork satırı
		 * @returns {{office:boolean, markable:boolean}} başlık eylemlerinin görünürlüğü
		 */
		flags: function (oWork) {
			var o = oWork || {};
			return {
				office: OFFICE.indexOf(o.FileKind) >= 0 && o.CanEdit === true && !o.FinalLocked,
				markable: MARKABLE.indexOf(o.FileKind) >= 0
			};
		},

		/** @returns {string} indirilecek dosyanın adı */
		markedName: function (sFileName) {
			var s = String(sFileName || "").replace(/\.[^.]+$/, "");
			return (s || "document") + "-marked.pdf";
		},

		/** @returns {string} markupPdf türü (pdf | image | tiff); desteklenmiyorsa "" */
		kindOf: function (sMime) {
			var s = String(sMime || "").toLowerCase().split(";")[0].trim();
			if (s === "application/pdf") {
				return "pdf";
			}
			if (s === "image/tiff" || s === "image/tif") {
				return "tiff";
			}
			return /^image\//.test(s) ? "image" : "";
		},

		/**
		 * Güncel sürümün işaretlerini "work" modeline okur.
		 * @param {sap.ui.model.odata.v4.ODataModel} oCollab işbirliği modeli
		 * @param {sap.ui.model.json.JSONModel} oWork work modeli
		 * @returns {Promise} okuma
		 */
		load: function (oCollab, oWork) {
			var sDocId = oWork.getProperty("/docId"), iVer = oWork.getProperty("/verNo");
			if (!sDocId || !iVer) {
				return Promise.resolve();
			}
			return oCollab.bindList("/Markup", null, null, [new Filter("DocId", "EQ", sDocId), new Filter("VerNo", "EQ", iVer)])
				.requestContexts(0, 2000).then(function (aCtx) {
					if (oWork.getProperty("/docId") !== sDocId || oWork.getProperty("/verNo") !== iVer) {
						return;
					}
					var aMarks = aCtx.map(function (c) { return c.getObject(); });
					oWork.setProperty("/marks", aMarks);
					oWork.setProperty("/shown", DocMarkup.shown(aMarks, oWork.getProperty("/showMarks")));
				});
		},

		/** Başlık eylemi "İşaretle": araç çubuğunu açar/kapatır (this = ExtensionAPI). */
		onToggle: function () {
			var oWork = this.getModel("work");
			oWork.setProperty("/markup", !oWork.getProperty("/markup"));
		},

		onDone: function (oEvent) {
			oEvent.getSource().getModel("work").setProperty("/markup", false);
		},

		onShowChange: function (oEvent) {
			var oWork = oEvent.getSource().getModel("work");
			oWork.setProperty("/shown", DocMarkup.shown(oWork.getProperty("/marks") || [], oEvent.getParameter("selected")));
		},

		onCreate: function (oEvent) {
			var oLayer = oEvent.getSource(), oWork = oLayer.getModel("work"), oCollab = oLayer.getModel("collab");
			var oData = DocMarkup.payload(oEvent.getParameter("mark"), oWork.getProperty("/docId"), oWork.getProperty("/verNo"));
			var oHttp = CollabPost.http(oLayer.getModel("cfg").getProperty("/collabUrl"));
			return CollabPost.create(oHttp, "Markup", oData).then(function () {
				MessageToast.show(text(oLayer, "mkAdded"));
				return DocMarkup.load(oCollab, oWork);
			}, showError);
		},

		onRemove: function (oEvent) {
			var oLayer = oEvent.getSource(), oWork = oLayer.getModel("work"), oCollab = oLayer.getModel("collab");
			var sId = oEvent.getParameter("markId");
			var oMark = (oWork.getProperty("/marks") || []).filter(function (m) { return m.MarkId === sId; })[0];
			if (!DocMarkup.canDelete(oMark)) {
				MessageToast.show(text(oLayer, "mkNotYours"));
				return Promise.resolve();
			}
			var oCtx = oCollab.bindContext("/Markup(" + sId + ")", null, { $$groupId: "$direct" });
			return oCtx.requestObject().then(function () {
				return oCtx.getBoundContext().delete("$direct");
			}).then(function () {
				MessageToast.show(text(oLayer, "mkRemoved"));
				return DocMarkup.load(oCollab, oWork);
			}, showError);
		},

		/**
		 * İşaretli PDF: güncel sürüm okunur, işaretler istemcide yakılır (pdf-lib), indirme sunucuda MPDF olarak günlüğe yazılır.
		 */
		onDownloadPdf: function (oEvent) {
			var oSource = oEvent.getSource(), oView = viewOf(oSource), oWork = oSource.getModel("work");
			var oMain = oView.getModel(), oContext = oView.getBindingContext();
			var iVer = oWork.getProperty("/verNo"), sName = DocMarkup.markedName(oWork.getProperty("/fileName"));
			var sUrl = Preview.src(oMain.getServiceUrl(), oWork.getProperty("/docId"), iVer);
			return fetch(sUrl, { credentials: "same-origin" }).then(function (oResp) {
				if (!oResp.ok) {
					throw new Error("HTTP " + oResp.status);
				}
				var sKind = DocMarkup.kindOf(oResp.headers.get("Content-Type")) || DocMarkup.kindOf(oWork.getProperty("/mime"));
				return oResp.arrayBuffer().then(function (oBuf) {
					return markupPdf.build({ bytes: new Uint8Array(oBuf), kind: sKind || "pdf", marks: oWork.getProperty("/marks") || [],
						fnText: function (sKey) { return libI18n.getText(sKey); } });
				});
			}).then(function (aPdf) {
				var oAction = oMain.bindContext(NS + "logMarkedPdf(...)", oContext, { $$groupId: "$direct" });
				oAction.setParameter("VerNo", iVer);
				// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
				return oAction.execute().then(function () {
					DocMarkup.save(aPdf, sName);
					MessageToast.show(text(oSource, "mkPdfDone"));
				});
			}).catch(function (oError) {
				MessageBox.error(text(oSource, "mkPdfFail", [oError.message || String(oError)]));
			});
		},

		/** Tarayıcı indirmesi (testte değiştirilir). */
		save: function (aBytes, sName) {
			var sUrl = URL.createObjectURL(new Blob([aBytes], { type: "application/pdf" }));
			var oLink = document.createElement("a");
			oLink.href = sUrl;
			oLink.download = sName;
			document.body.appendChild(oLink);
			oLink.click();
			oLink.remove();
			setTimeout(function () { URL.revokeObjectURL(sUrl); }, 1000);
		}
	};
	return DocMarkup;
});
