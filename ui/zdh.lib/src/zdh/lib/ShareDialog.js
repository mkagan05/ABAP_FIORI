sap.ui.define([
	"sap/m/Dialog",
	"sap/m/Button",
	"sap/m/Text",
	"sap/m/Label",
	"sap/m/Input",
	"sap/m/TextArea",
	"sap/m/Select",
	"sap/m/ComboBox",
	"sap/m/CheckBox",
	"sap/m/DatePicker",
	"sap/m/VBox",
	"sap/m/HBox",
	"sap/m/IconTabBar",
	"sap/m/IconTabFilter",
	"sap/m/MessageStrip",
	"sap/m/MessageToast",
	"sap/ui/core/Item",
	"sap/ui/model/json/JSONModel",
	"./i18n"
], function (Dialog, Button, Text, Label, Input, TextArea, Select, ComboBox, CheckBox, DatePicker, VBox, HBox, IconTabBar,
	IconTabFilter, MessageStrip, MessageToast, Item, JSONModel, i18n) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_collab.v0001.";
	var HOURS = { "1h": 1, "24h": 24, "7d": 168, "30d": 720 };
	var EXPIRY_TEXT = { "1h": "SHARE_EXP_1H", "24h": "SHARE_EXP_24H", "7d": "SHARE_EXP_7D", "30d": "SHARE_EXP_30D", custom: "SHARE_EXP_CUSTOM" };
	var EMAIL = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
	var oOpen = null;

	function t(sKey, aArgs) {
		return i18n.getText(sKey, aArgs);
	}
	function list(sTo) {
		return String(sTo || "").split(/[;,\s]+/).map(function (s) { return s.trim(); }).filter(Boolean);
	}
	function endOfDay(vDate) {
		var s = vDate instanceof Date ? vDate.toISOString().slice(0, 10) : String(vDate || "");
		return /^\d{4}-\d{2}-\d{2}$/.test(s) ? new Date(s + "T23:59:59Z") : null;
	}
	function domainAllowed(sMail, sDomains) {
		var sHost = sMail.split("@")[1].toLowerCase();
		var aList = String(sDomains || "").split(",").map(function (s) { return s.trim().toLowerCase(); }).filter(Boolean);
		return !aList.length || aList.some(function (d) {
			return d.indexOf("*.") === 0 ? sHost === d.slice(2) || sHost.slice(-(d.length - 1)) === d.slice(1) : sHost === d;
		});
	}

	/**
	 * Paylaşım penceresi (e-posta, süreli bağlantı, kişi). Kurallar arka uçta da (ZCL_DH_SHARE) denetlenir;
	 * buradaki ön denetim yalnız kullanıcıya erken söylemek içindir.
	 * @namespace zdh.lib.ShareDialog
	 * @public
	 */
	var ShareDialog = {
		/**
		 * Sekmenin ilk değerleri (envanterdeki varsayılanlar).
		 * @param {"mail"|"link"|"int"} sTab sekme
		 * @param {string} sTitle belge başlığı (e-posta konusu)
		 * @param {Date} [oNow] şimdi
		 * @param {number} [nDays] ayardaki varsayılan süre (gün, SHARE_DEFAULT_DAYS); 1/7/30 hazır seçeneğe,
		 *   diğerleri bugün+N özel tarihe çevrilir; yoksa 7 gün
		 * @returns {object} form
		 */
		defaults: function (sTab, sTitle, oNow, nDays) {
			var oDate = oNow || new Date();
			var oExp = ShareDialog._expiry(oDate, nDays, sTab);
			if (sTab === "mail") {
				return { to: "", subject: sTitle || "", message: t("SHARE_MESSAGE_DEFAULT"), how: "link", expiry: oExp.expiry,
					customDate: oExp.customDate, watermark: true, notifyRead: false };
			}
			if (sTab === "link") {
				return { perm: "V", expiry: oExp.expiry, customDate: oExp.customDate, password: "", maxViews: 10,
					watermark: true, otp: true };
			}
			return { user: "", perm: "V", until: oDate.getUTCFullYear() + "-12-31" };
		},

		/**
		 * Gün sayısını süre seçeneğine çevirir.
		 * @param {Date} oNow şimdi
		 * @param {number} [nDays] gün
		 * @param {string} [sTab] sekme; bağlantı sekmesinde 30 gün seçeneği yok (özel tarih olur)
		 * @returns {{expiry: string, customDate: string}} seçenek
		 * @private
		 */
		_expiry: function (oNow, nDays, sTab) {
			var n = parseInt(nDays, 10);
			var mPreset = sTab === "link" ? { 1: "24h", 7: "7d" } : { 1: "24h", 7: "7d", 30: "30d" };
			if (!(n > 0) || mPreset[n]) {
				return { expiry: mPreset[n] || "7d", customDate: "" };
			}
			return { expiry: "custom", customDate: new Date(oNow.getTime() + n * 86400000).toISOString().slice(0, 10) };
		},

		/**
		 * Formu createShare parametrelerine çevirir.
		 * @param {"mail"|"link"|"int"} sTab sekme
		 * @param {object} oForm form (docId dahil)
		 * @param {Date} [oNow] şimdi
		 * @returns {object} createShare parametreleri
		 */
		request: function (sTab, oForm, oNow) {
			var nNow = (oNow || new Date()).getTime();
			var oExp;
			if (sTab === "int") {
				oExp = endOfDay(oForm.until);
			} else if (oForm.expiry === "custom") {
				oExp = endOfDay(oForm.customDate);
			} else {
				oExp = new Date(nNow + (HOURS[oForm.expiry] || 168) * 3600000);
			}
			var o = { DocId: oForm.docId, Kind: "E", Recipients: "", Perm: "V", ExpiresAt: oExp ? oExp.toISOString() : null,
				Password: "", MaxViews: 0, Watermark: false, OtpReq: false, NotifyRead: false, Subject: "", Message: "" };
			if (sTab === "mail") {
				return Object.assign(o, { Recipients: list(oForm.to).join(","), Watermark: !!oForm.watermark,
					NotifyRead: !!oForm.notifyRead, Subject: oForm.subject || "", Message: oForm.message || "" });
			}
			if (sTab === "link") {
				return Object.assign(o, { Kind: "L", Perm: oForm.perm, Password: oForm.password || "",
					MaxViews: parseInt(oForm.maxViews, 10) || 0, Watermark: !!oForm.watermark, OtpReq: !!oForm.otp });
			}
			return Object.assign(o, { Kind: "I", Recipients: String(oForm.user || "").trim(), Perm: oForm.perm });
		},

		/**
		 * İstemci ön denetimi; boş dizi = gönderilebilir.
		 * @param {"mail"|"link"|"int"} sTab sekme
		 * @param {object} oForm form (conf: belgenin gizlilik seviyesi)
		 * @param {object} oRules ShareRules satırı
		 * @param {Date} [oNow] şimdi
		 * @returns {string[]} iletiler
		 */
		validate: function (sTab, oForm, oRules, oNow) {
			var a = [];
			var oReq = ShareDialog.request(sTab, Object.assign({ docId: "" }, oForm), oNow);
			var bExternal = sTab !== "int";
			var nConf = Number(oForm.conf) || 0;
			var mRules = oRules || {};
			if (bExternal && mRules.LinksActive === false) {
				a.push(t("SHARE_ERR_LINKS"));
			}
			if (bExternal && mRules.ExtMaxConf !== undefined && nConf > mRules.ExtMaxConf) {
				a.push(t("SHARE_ERR_CONF"));
				return a;
			}
			if (sTab === "mail" || sTab === "int") {
				var aTo = list(sTab === "mail" ? oForm.to : oForm.user);
				if (!aTo.length) {
					a.push(t("SHARE_ERR_RECIPIENT"));
				}
				if (sTab === "mail") {
					aTo.forEach(function (m) {
						if (!EMAIL.test(m)) {
							a.push(t("SHARE_ERR_EMAIL", [m]));
						} else if (!domainAllowed(m, mRules.Domains)) {
							a.push(t("SHARE_ERR_DOMAIN", [m.split("@")[1], mRules.Domains]));
						}
					});
				}
			}
			var nSeconds = oReq.ExpiresAt ? (Date.parse(oReq.ExpiresAt) - (oNow || new Date()).getTime()) / 1000 : -1;
			if (nSeconds <= 0) {
				a.push(t("SHARE_ERR_PAST"));
			} else if (bExternal && mRules.MaxDays && nSeconds > mRules.MaxDays * 86400 + 60) {
				a.push(t("SHARE_ERR_DAYS", [mRules.MaxDays]));
			}
			if (sTab === "link" && mRules.NoPwMaxConf !== undefined && nConf > mRules.NoPwMaxConf && !oForm.password) {
				a.push(t("SHARE_ERR_PASSWORD"));
			}
			return a;
		},

		/**
		 * Pencereyi açar.
		 * @param {{owner: sap.ui.core.Control, model: sap.ui.model.odata.v4.ODataModel, docId: string, title: string,
		 *   tab: string, conf: number, rules: object, now: Date}} mSettings ayarlar (rules verilmezse modelden okunur)
		 * @returns {Promise<null|{kind: string, url: string, status: string}>} kapanınca; vazgeçilirse null
		 */
		open: function (mSettings) {
			ShareDialog._close();
			return new Promise(function (resolve) {
				var m = mSettings || {};
				var oNow = m.now || new Date();
				var oState = new JSONModel({
					tab: m.tab || "mail",
					mail: ShareDialog.defaults("mail", m.title, oNow, m.rules && m.rules.DefaultDays),
					link: ShareDialog.defaults("link", m.title, oNow, m.rules && m.rules.DefaultDays),
					int: ShareDialog.defaults("int", m.title, oNow),
					rules: m.rules || null,
					error: "",
					busy: false,
					result: null
				});
				var oResult = null;
				var oDialog = new Dialog({
					title: t("SHARE_TITLE"),
					contentWidth: "40rem",
					resizable: true,
					draggable: true,
					afterClose: function () {
						oDialog.destroy();
						if (oOpen === oDialog) {
							oOpen = null;
						}
						resolve(oResult);
					}
				});
				var sId = oDialog.getId() + "--";
				oDialog.setModel(oState, "share");
				if (m.owner) {
					m.owner.addDependent(oDialog);
				}
				oOpen = oDialog;

				function lbl(sKey, sFor) {
					return new Label({ text: t(sKey), labelFor: sFor }).addStyleClass("sapUiTinyMarginTop");
				}
				function check(sKey, sPath) {
					return new CheckBox({ text: t(sKey), selected: "{share>" + sPath + "}" });
				}
				// PDF sunucuda damgalanır (C9, ZCL_DH_PDF_STAMP); diğer dosyalarda filigran yalnız görüntüleyici katmanıdır.
				function wmNote(sIdPart, sPath) {
					return new Text(sId + sIdPart, { text: t("SHARE_WATERMARK_NOTE"), visible: "{share>" + sPath + "}" })
						.addStyleClass("sapUiTinyMarginBegin zdhHint");
				}
				function expirySelect(sIdPart, sPath, aKeys) {
					return new Select(sId + sIdPart, {
						selectedKey: "{share>" + sPath + "}",
						items: aKeys.map(function (k) { return new Item({ key: k, text: t(EXPIRY_TEXT[k]) }); })
					});
				}

				var oUser = new ComboBox(sId + "user", { selectedKey: "{share>/int/user}", width: "100%",
					showSecondaryValues: true, placeholder: t("SHARE_USER") });
				if (m.model) {
					oUser.setModel(m.model);
					oUser.bindItems({ path: "/UserName", length: 1000, template: new Item({ key: "{Uname}", text: "{Name}" }) });
				}
				var oHow = new Select(sId + "how", { selectedKey: "{share>/mail/how}", items: [
					new Item({ key: "link", text: t("SHARE_HOW_LINK") }),
					// Eklenen dosya filigran ve açılış günlüğü dışında kayıtsız kopya bırakır: planlandı.
					new Item({ key: "att", text: t("SHARE_HOW_ATT"), enabled: false })
				] });

				var oMail = new VBox({ items: [
					lbl("SHARE_TO", sId + "to"),
					new Input(sId + "to", { value: "{share>/mail/to}", placeholder: t("SHARE_TO_PH"), type: "Email" }),
					new Text({ text: t("SHARE_TO_HELP") }).addStyleClass("sapUiTinyMarginTop zdhHint"),
					lbl("SHARE_SUBJECT", sId + "subject"),
					new Input(sId + "subject", { value: "{share>/mail/subject}" }),
					lbl("SHARE_MESSAGE", sId + "message"),
					new TextArea(sId + "message", { value: "{share>/mail/message}", width: "100%", rows: 3 }),
					lbl("SHARE_HOW", sId + "how"), oHow,
					lbl("SHARE_LINK_EXPIRY", sId + "mailExp"), expirySelect("mailExp", "/mail/expiry", ["24h", "7d", "30d", "custom"]),
					new DatePicker(sId + "mailDate", { value: "{share>/mail/customDate}", valueFormat: "yyyy-MM-dd",
						visible: "{= ${share>/mail/expiry} === 'custom' }" }),
					check("SHARE_WATERMARK_MAIL", "/mail/watermark"),
					wmNote("wmNoteMail", "/mail/watermark"),
					check("SHARE_NOTIFY_READ", "/mail/notifyRead")
				] });
				var oLink = new VBox({ items: [
					lbl("SHARE_PERM", sId + "linkPerm"),
					new Select(sId + "linkPerm", { selectedKey: "{share>/link/perm}", items: [
						new Item({ key: "V", text: t("SHARE_PERM_VIEW_BROWSER") }), new Item({ key: "D", text: t("SHARE_PERM_DOWNLOAD") })] }),
					lbl("SHARE_VALIDITY", sId + "linkExp"), expirySelect("linkExp", "/link/expiry", ["1h", "24h", "7d", "custom"]),
					new DatePicker(sId + "linkDate", { value: "{share>/link/customDate}", valueFormat: "yyyy-MM-dd",
						visible: "{= ${share>/link/expiry} === 'custom' }" }),
					lbl("SHARE_PASSWORD", sId + "password"),
					new Input(sId + "password", { value: "{share>/link/password}", placeholder: t("SHARE_PASSWORD_PH") }),
					lbl("SHARE_MAX_VIEWS", sId + "maxViews"),
					new Input(sId + "maxViews", { value: "{share>/link/maxViews}", type: "Number", width: "8rem" }),
					check("SHARE_WATERMARK_LINK", "/link/watermark"),
					wmNote("wmNoteLink", "/link/watermark"),
					check("SHARE_OTP", "/link/otp"),
					new MessageStrip(sId + "ready", { type: "Success", showIcon: true,
						visible: "{= !!${share>/result} && ${share>/result/Status} !== 'P' }",
						text: "{share>/result/text}" }).addStyleClass("sapUiSmallMarginTop"),
					new HBox({ visible: "{= !!${share>/result/Url} }", alignItems: "Center", items: [
						new Text(sId + "url", { text: "{share>/result/Url}", wrapping: true }).addStyleClass("zdhMono sapUiTinyMarginEnd"),
						new Button(sId + "copy", { text: t("SHARE_COPY"), press: function () {
							var sUrl = oState.getProperty("/result/Url");
							if (window.navigator.clipboard) {
								window.navigator.clipboard.writeText(sUrl).catch(function () { return null; });
							}
							MessageToast.show(t("SHARE_COPIED"));
						} })] })
				] });
				var oInt = new VBox({ items: [
					lbl("SHARE_USER", sId + "user"), oUser,
					lbl("SHARE_PERM", sId + "intPerm"),
					new Select(sId + "intPerm", { selectedKey: "{share>/int/perm}", items: [
						new Item({ key: "V", text: t("SHARE_PERM_VIEW") }), new Item({ key: "D", text: t("SHARE_PERM_DOWNLOAD") }),
						new Item({ key: "E", text: t("SHARE_PERM_EDIT") })] }),
					lbl("SHARE_UNTIL", sId + "until"),
					new DatePicker(sId + "until", { value: "{share>/int/until}", valueFormat: "yyyy-MM-dd" }),
					new Text({ text: t("SHARE_INT_HINT") }).addStyleClass("sapUiSmallMarginTop zdhHint")
				] });
				var oBar = new IconTabBar(sId + "tabs", {
					selectedKey: "{share>/tab}",
					expandable: false,
					applyContentPadding: true,
					select: function () { oState.setProperty("/error", ""); },
					items: [
						new IconTabFilter({ key: "mail", text: t("SHARE_TAB_MAIL"), content: [oMail] }),
						new IconTabFilter({ key: "link", text: t("SHARE_TAB_LINK"), content: [oLink] }),
						new IconTabFilter({ key: "int", text: t("SHARE_TAB_INT"), content: [oInt] })
					]
				});
				oDialog.addContent(new Text({ text: m.title || "" }).addStyleClass("sapUiSmallMarginBeginEnd sapUiTinyMarginTop"));
				oDialog.addContent(oBar);
				oDialog.addContent(new MessageStrip(sId + "error", { type: "Error", showIcon: true, text: "{share>/error}",
					visible: "{= !!${share>/error} }" }).addStyleClass("sapUiSmallMargin"));
				oDialog.addContent(new MessageStrip(sId + "pending", { type: "Warning", showIcon: true, text: t("SHARE_PENDING"),
					visible: "{= ${share>/result/Status} === 'P' }" }).addStyleClass("sapUiSmallMargin"));

				function submit() {
					var sTab = oState.getProperty("/tab");
					var oForm = Object.assign({ docId: m.docId, conf: m.conf }, oState.getProperty("/" + sTab));
					var aErr = ShareDialog.validate(sTab, oForm, oState.getProperty("/rules"), new Date());
					if (aErr.length) {
						oState.setProperty("/error", aErr.join("\n"));
						return;
					}
					if (!m.model) {
						return;
					}
					var oReq = ShareDialog.request(sTab, oForm, new Date());
					var oAction = m.model.bindContext("/Share/" + NS + "createShare(...)", null, { $$groupId: "$direct" });
					Object.keys(oReq).forEach(function (k) { oAction.setParameter(k, oReq[k]); });
					oState.setProperty("/error", "");
					oDialog.setBusy(true);
					// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
					oAction.execute().then(function () {
						var aRows = oAction.getBoundContext().getObject().value || [];
						var oFirst = aRows[0] || {};
						var sExp = t(EXPIRY_TEXT[oForm.expiry] || "SHARE_EXP_7D");
						oResult = { kind: oReq.Kind, url: oFirst.Url || "", status: oFirst.Status || "" };
						if (sTab === "link") {
							oState.setProperty("/result", Object.assign({}, oFirst, {
								text: t("SHARE_LINK_READY") + " · " + t("SHARE_LINK_HINT", [sExp, oReq.MaxViews]) }));
							return;
						}
						MessageToast.show(sTab === "mail" ? t("SHARE_SENT", [aRows.length, sExp]) : t("SHARE_INT_DONE"));
						if (oFirst.Status === "P") {
							oState.setProperty("/result", oFirst);
							return;
						}
						oDialog.close();
					}, function (oError) {
						oState.setProperty("/error", oError.message);
					}).finally(function () {
						oDialog.setBusy(false);
					});
				}
				var oGo = new Button(sId + "go", { type: "Emphasized", press: submit,
					text: { path: "share>/tab", formatter: function (sTab) {
						return t(sTab === "mail" ? "SHARE_SEND" : sTab === "link" ? "SHARE_CREATE_LINK" : "SHARE_DO");
					} },
					enabled: "{= !${share>/result} }" });
				oDialog.setBeginButton(oGo);
				oDialog.setEndButton(new Button(sId + "close", { text: t("SHARE_CLOSE"), press: function () { oDialog.close(); } }));

				if (!m.rules && m.model) {
					m.model.bindList("/ShareRules").requestContexts(0, 1).then(function (a) {
						var oRules = a[0] ? a[0].getObject() : null;
						oState.setProperty("/rules", oRules);
						// Ayardaki varsayılan süre yalnız kullanıcı süreye dokunmadıysa uygulanır.
						["mail", "link"].forEach(function (sTab) {
							var oUntouched = ShareDialog._expiry(oNow);
							if (oRules && oRules.DefaultDays && oState.getProperty("/" + sTab + "/expiry") === oUntouched.expiry) {
								var oExp = ShareDialog._expiry(oNow, oRules.DefaultDays, sTab);
								oState.setProperty("/" + sTab + "/expiry", oExp.expiry);
								oState.setProperty("/" + sTab + "/customDate", oExp.customDate);
							}
						});
					}, function () { return null; });
				}
				oDialog.open();
			});
		},

		/** @private test ve yeniden açma için */
		_dialog: function () {
			return oOpen;
		},

		/** @private */
		_close: function () {
			if (oOpen) {
				var o = oOpen;
				oOpen = null;
				o.destroy();
			}
		}
	};
	return ShareDialog;
});
