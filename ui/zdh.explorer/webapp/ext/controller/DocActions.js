sap.ui.define([
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"sap/m/Dialog",
	"sap/m/Input",
	"sap/m/TextArea",
	"sap/m/Button",
	"sap/m/SelectDialog",
	"sap/m/StandardListItem",
	"sap/m/library",
	"sap/ui/model/Filter",
	"zdh/lib/ShareDialog",
	"zdh/explorer/ext/controller/DocCollab",
	"zdh/explorer/ext/controller/NewVersion",
	"zdh/explorer/ext/controller/CollabPost"
], function (MessageToast, MessageBox, Dialog, Input, TextArea, Button, SelectDialog, StandardListItem, mobileLibrary, Filter, ShareDialog,
	DocCollab, NewVersion, CollabPost) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";

	/** Denetimden belge sayfasının görünümü (doc ve collab modelleri, sayfa bağlamı). */
	function viewOf(oControl) {
		var o = oControl;
		while (o && !o.isA("sap.ui.core.mvc.View")) {
			o = o.getParent();
		}
		return o;
	}
	function bundleOf(oView) {
		return oView.getModel("i18n").getResourceBundle();
	}
	function showError(oError) {
		MessageBox.error(oError.message || String(oError));
	}
	/** Görünümdeki doc modelini yeniden okur (ObjectPageExt görünüme "zdhReload" olarak bırakır). */
	function reload(oView) {
		var fReload = oView.data("zdhReload");
		return fReload ? fReload() : Promise.resolve();
	}
	/** İşbirliği servisine tek kayıt; sunucu reddederse iletisiyle reddedilir (bkz. CollabPost). */
	function collabHttp(oView) {
		return CollabPost.http(oView.getModel("cfg").getProperty("/collabUrl"));
	}
	function create(oView, sSet, oData) {
		return CollabPost.create(collabHttp(oView), sSet, oData);
	}
	function bound(oContext, sAction) {
		var oOp = oContext.getModel().bindContext(NS + sAction + "(...)", oContext, { $$groupId: "$direct" });
		// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
		return oOp.execute().then(function () {
			return oContext.requestSideEffects(["CheckedOutBy", "CheckedOutByName", "CheckedOutAt", "CheckedOutByMe"]);
		});
	}
	function openShare(oModel, oContext, sTab) {
		return Promise.all([oContext.requestProperty("DocId"), oContext.requestProperty("Title"),
			oContext.requestProperty("ConfLevel")]).then(function (a) {
			return ShareDialog.open({ model: oModel, docId: a[0], title: a[1], tab: sTab, conf: a[2] });
		});
	}

	/**
	 * Belge detayı eylemleri. Başlık eylemleri FE işleyicisidir (this = ExtensionAPI, ilk bağımsız değişken sayfa
	 * bağlamı); bölüm işleyicileri olay kaynağından görünüme ulaşır.
	 * @namespace zdh.explorer.ext.controller.DocActions
	 */
	/** placeHold / releaseHold: gerekçe sorulur, bağlı eylem çalışır, başlık alanları yenilenir. */
	function hold(oApi, oContext, sAction, sTitleKey, sDoneKey) {
		var oBundle = oApi.getModel("i18n").getResourceBundle();
		return DocActions.holdDialog(oApi, sTitleKey).then(function (sReason) {
			if (sReason === null) {
				return undefined;
			}
			var oOp = oContext.getModel().bindContext(NS + sAction + "(...)", oContext, { $$groupId: "$direct" });
			oOp.setParameter("Reason", sReason);
			// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
			return oOp.execute().then(function () {
				MessageToast.show(oBundle.getText(sDoneKey));
				return oContext.requestSideEffects(["Hold", "HoldReason", "HoldBy", "HoldByName", "HoldAt"]);
			}, showError);
		});
	}

	var DocActions = {
		/**
		 * DocHub ana uygulamasındaki "Belge inceleme" ekranının adresi (M4 Ruling 11).
		 * @param {string} sDocId belge
		 * @param {number} [iCompare] karşılaştırılacak sürüm (güncelle)
		 * @returns {string} kabuk karması ("#" olmadan)
		 */
		reviewHash: function (sDocId, iCompare) {
			return "DocHub-manage&/review?d=" + encodeURIComponent(sDocId) + (iCompare ? "&cmp=" + iCompare : "");
		},

		/**
		 * Yetki analizi ekranının adresi; ekran belgeyi test kutusuna yazıp testi çalıştırır (M7d Ruling 14).
		 * @param {string} sDocId belge
		 * @returns {string} kabuk karması ("#" olmadan)
		 */
		effectiveHash: function (sDocId) {
			return "DocHub-manage&/effective?doc=" + encodeURIComponent(sDocId);
		},

		/** Kimler erişebilir: "Yetki analizinde aç". */
		onOpenEffective: function (oEvent) {
			var oContext = viewOf(oEvent.getSource()).getBindingContext();
			return oContext.requestProperty("DocId").then(function (sDocId) {
				DocActions.navigate(DocActions.effectiveHash(sDocId));
			});
		},

		/** Arşivle: taslak (D) belge arşivlenir; türün akışı otomatikse sunucu başlatır (this = ExtensionAPI). */
		onArchive: function (oContext) {
			var oBundle = this.getModel("i18n").getResourceBundle();
			var oOp = oContext.getModel().bindContext(NS + "archive(...)", oContext, { $$groupId: "$direct" });
			// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
			return oOp.execute().then(function () {
				MessageToast.show(oBundle.getText("archived"));
				return oContext.requestSideEffects(["Status", "ChangedBy", "ChangedAt"]);
			}, showError);
		},

		/**
		 * Hukuki kilit gerekçesi penceresi (en çok 120 karakter, zorunlu).
		 * @param {object} oHost addDependent ve i18n modeli olan nesne (ExtensionAPI ya da görünüm)
		 * @param {string} sTitleKey pencere başlığı i18n anahtarı
		 * @returns {Promise<string|null>} gerekçe; vazgeçilirse null
		 */
		holdDialog: function (oHost, sTitleKey) {
			var oBundle = oHost.getModel("i18n").getResourceBundle();
			return new Promise(function (resolve) {
				var sReason = null;
				var oText = new TextArea("holdReason", { width: "100%", rows: 3, maxLength: 120, placeholder: oBundle.getText("holdReasonPh"),
					liveChange: function () { oText.setValueState("None"); } });
				var oDialog = new Dialog("holdDialog", {
					title: oBundle.getText(sTitleKey),
					contentWidth: "26rem",
					content: [oText],
					beginButton: new Button("holdOk", { text: oBundle.getText(sTitleKey), type: "Emphasized", press: function () {
						var s = oText.getValue().trim();
						if (!s) {
							oText.setValueState("Error");
							oText.setValueStateText(oBundle.getText("holdReasonReq"));
							return;
						}
						sReason = s;
						oDialog.close();
					} }),
					endButton: new Button("holdCancel", { text: oBundle.getText("cancel"), press: function () { oDialog.close(); } }),
					afterClose: function () {
						oDialog.destroy();
						resolve(sReason);
					}
				}).addStyleClass("sapUiContentPadding");
				oHost.addDependent(oDialog);
				oDialog.open();
			});
		},

		/** Başlık eylemi: hukuki kilit koy (this = ExtensionAPI). */
		onPlaceHold: function (oContext) {
			return hold(this, oContext, "placeHold", "holdPlace", "holdPlaced");
		},

		/** Başlık eylemi: hukuki kilidi kaldır (this = ExtensionAPI). */
		onReleaseHold: function (oContext) {
			return hold(this, oContext, "releaseHold", "holdRelease", "holdReleased");
		},

		/** Uygulamalar arası gezinme (testte değiştirilir). */
		navigate: function (sHash) {
			mobileLibrary.URLHelper.redirect("#" + sHash, false);
		},

		/** Sürümler tablosu: "Değişiklikleri incele" (this = ExtensionAPI). */
		onReviewChanges: function (oContext) {
			return oContext.requestProperty("DocId").then(function (sDocId) {
				DocActions.navigate(DocActions.reviewHash(sDocId));
			});
		},

		/** Sürümler tablosu: seçili sürüm güncel sürümle karşılaştırılır. */
		onCompare: function (oContext, aSelected) {
			var oRow = aSelected && aSelected[0];
			if (!oRow) {
				return Promise.resolve();
			}
			return Promise.all([oContext.requestProperty("DocId"), oRow.requestProperty("VerNo")]).then(function (a) {
				DocActions.navigate(DocActions.reviewHash(a[0], a[1]));
			});
		},

		/** İndir: güncel sürüm, Download=true (sunucu DOWNLOAD günlüğü yazar). */
		onDownload: function (oContext) {
			return Promise.all([oContext.requestProperty("DocId"), oContext.requestProperty("CurVer")]).then(function (a) {
				mobileLibrary.URLHelper.redirect(oContext.getModel().getServiceUrl() + "VersionContent(DocId=" + a[0] +
					",VerNo=" + a[1] + ",Download=true)/Content", true);
			});
		},

		/** Teslim al: belge kilitlenir, başkaları yeni sürüm yükleyemez. */
		onCheckOut: function (oContext) {
			var oBundle = this.getModel("i18n").getResourceBundle();
			return bound(oContext, "checkOut").then(function () {
				MessageToast.show(oBundle.getText("coDone"));
			}, showError);
		},

		/** Teslim et: yeni sürüm penceresi; kilit sahibinin yüklemesi kilidi kaldırır (arka uç). */
		onCheckIn: function (oContext) {
			// upload() başarıda bağlamı yeniler: kilit alanları da yeniden okunur.
			return NewVersion.upload(this, oContext, "ciDone");
		},

		/** Kilidi bırak: yeni sürüm yüklemeden kilit kalkar. */
		onRelease: function (oContext) {
			var oBundle = this.getModel("i18n").getResourceBundle();
			return bound(oContext, "checkIn").then(function () {
				MessageToast.show(oBundle.getText("releaseDone"));
			}, showError);
		},

		onMail: function (oContext) {
			return openShare(this.getModel("collab"), oContext, "mail");
		},

		onLink: function (oContext) {
			return openShare(this.getModel("collab"), oContext, "link");
		},

		onSign: function () {
			MessageToast.show(this.getModel("i18n").getResourceBundle().getText("signPlanned"));
		},

		/** Favori aç/kapa (yalnız kendi favorisi). */
		onFavorite: function (oEvent) {
			var oView = viewOf(oEvent.getSource()), oDoc = oView.getModel("doc"), oCollab = oView.getModel("collab");
			var sDocId = oDoc.getProperty("/docId"), bOn = oDoc.getProperty("/favorite");
			var p = bOn ? oCollab.bindList("/Favorite", null, null, [new Filter("DocId", "EQ", sDocId)])
				.requestContexts(0, 1).then(function (a) { return a[0] && a[0].delete("$auto"); })
				: CollabPost.favorite(CollabPost.http(oView.getModel("cfg").getProperty("/mainUrl")), collabHttp(oView), sDocId);
			return p.then(function () {
				MessageToast.show(bundleOf(oView).getText(bOn ? "favRemoved" : "favAdded"));
				return reload(oView);
			}, showError);
		},

		/** Etiket ekle: küçük harf, # ve boşluk yok, en çok 20 (sunucu 011/110 iletileri). */
		onAddTag: function (oEvent) {
			var oView = viewOf(oEvent.getSource()), oBundle = bundleOf(oView);
			var sId = oView.createId("tagDialog");
			var oInput = new Input(oView.createId("tagInput"), { placeholder: oBundle.getText("tagPh"), submit: go });
			var oDialog = new Dialog(sId, {
				title: oBundle.getText("tagAdd"),
				content: [oInput],
				beginButton: new Button({ text: oBundle.getText("tagAdd"), type: "Emphasized", press: go }),
				endButton: new Button({ text: oBundle.getText("cancel"), press: function () { oDialog.close(); } }),
				afterClose: function () { oDialog.destroy(); }
			}).addStyleClass("sapUiContentPadding");
			oView.addDependent(oDialog);
			function go() {
				var sTag = oInput.getValue().trim().toLocaleLowerCase().replace(/^#/, "");
				if (!sTag) {
					return;
				}
				oDialog.close();
				create(oView, "Tag", { DocId: oView.getModel("doc").getProperty("/docId"), Tag: sTag }).then(function () {
					MessageToast.show(oBundle.getText("tagDone"));
					return reload(oView);
				}, showError);
			}
			oDialog.open();
		},

		/** Yorum gönder; @bahsetmeler sunucuya Mentions ile gider, kişiye bildirim gider. */
		onPostComment: function (oEvent) {
			var oView = viewOf(oEvent.getSource()), oBundle = bundleOf(oView), oDoc = oView.getModel("doc");
			var oText = oEvent.getSource().getParent().getItems().filter(function (o) { return o.isA("sap.m.TextArea"); })[0];
			var sText = oText.getValue().trim();
			if (!sText) {
				return null;
			}
			var aUsers = oDoc.getProperty("/users") || [];
			var sMentions = DocCollab.mentions(sText, aUsers);
			return create(oView, "Comment", { DocId: oDoc.getProperty("/docId"), Text: sText, Mentions: sMentions })
				.then(function () {
					oText.setValue("");
					var aNames = sMentions ? sMentions.split(",").map(function (u) {
						var o = aUsers.filter(function (x) { return x.Uname === u; })[0];
						return o ? o.Name : u;
					}) : [];
					MessageToast.show(aNames.length ? oBundle.getText("commentDoneNotify", [aNames.join(", ")]) : oBundle.getText("commentDone"));
					return reload(oView);
				}, showError);
		},

		/** İlişki ekle: belge seçme penceresi (arama sonuçları), DocRelation kaydı. */
		onAddRelation: function (oEvent) {
			var oView = viewOf(oEvent.getSource()), oBundle = bundleOf(oView);
			var sDocId = oView.getModel("doc").getProperty("/docId");
			var oDialog = new SelectDialog(oView.createId("relDialog"), {
				title: oBundle.getText("relAdd"),
				items: { path: "/SearchResult", template: new StandardListItem({ title: "{Title}", description: "{DocTypeText}" }) },
				search: function (e) {
					e.getParameter("itemsBinding").changeParameters({ $search: e.getParameter("value") || undefined });
				},
				confirm: function (e) {
					var oItem = e.getParameter("selectedItem");
					var sRel = oItem && oItem.getBindingContext().getProperty("DocId");
					if (!sRel || sRel === sDocId) {
						return;
					}
					create(oView, "DocRelation", { DocId: sDocId, RelDocId: sRel, RelKind: oBundle.getText("relDefault") })
						.then(function () {
							MessageToast.show(oBundle.getText("relDone"));
							return reload(oView);
						}, showError);
				},
				afterClose: function () { oDialog.destroy(); }
			});
			oView.addDependent(oDialog);
			oDialog.open();
		},

		/** Belgeye özel erişim ver: paylaşım penceresinin kişiye sekmesi. */
		onGrant: function (oEvent) {
			var oView = viewOf(oEvent.getSource());
			var oContext = oView.getBindingContext();
			return openShare(oView.getModel("collab"), oContext, "int").then(function (oResult) {
				// Bildirimi paylaşım penceresi gösterir ("Paylaşıldı, kişiye bildirim gitti").
				if (oResult) {
					return reload(oView);
				}
				return null;
			});
		}
	};
	return DocActions;
});
