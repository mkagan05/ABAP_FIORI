sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"sap/m/Dialog",
	"sap/m/TextArea",
	"sap/m/Button",
	"sap/m/Label",
	"zdh/lib/ODataHttp",
	"zdh/lib/ShareDialog",
	"zdh/lib/barcode128",
	"zdh/lib/LetterFill",
	"sap/ui/core/util/File",
	"./RegistryModel",
	"zdh/main/model/Once"
], function (Controller, Fragment, JSONModel, DateFormat, MessageToast, MessageBox, Dialog, TextArea, Button, Label, ODataHttp,
	ShareDialog, barcode128, LetterFill, FileUtil, RegistryModel, Once) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_reg.v0001.";
	var MAIN_NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var VALUE_STATE = { info: "Information", warn: "Warning", good: "Success", bad: "Error", neutral: "None" };
	var TONE = { neutral: "None", warn: "Warning", bad: "Error", good: "Success", info: "Information" };
	var DATE = DateFormat.getDateInstance({ style: "medium" });
	var MONTH = DateFormat.getDateInstance({ pattern: "LLLL" });

	function guid(s) {
		var v = String(s || "");
		return /^[0-9a-f]{32}$/i.test(v) ? [v.slice(0, 8), v.slice(8, 12), v.slice(12, 16), v.slice(16, 20), v.slice(20)].join("-")
			.toLowerCase() : v;
	}
	/** Edm.Binary (base64 ya da base64url) → bayt dizisi */
	function bytes(s) {
		var sBin = window.atob(String(s || "").replace(/-/g, "+").replace(/_/g, "/"));
		var a = new Uint8Array(sBin.length);
		for (var i = 0; i < sBin.length; i++) {
			a[i] = sBin.charCodeAt(i);
		}
		return a;
	}
	function esc(s) {
		return String(s == null ? "" : s).replace(/[&<>"]/g, function (c) {
			return { "&": "&amp;", "<": "&lt;", ">": "&gt;", "\"": "&quot;" }[c];
		});
	}

	/**
	 * Gelen-giden evrak (prototip "evrak", plan M5): KPI'lar, Gelen/Giden/Tümü tablosu, ayrıntı ve havale-cevap zaman
	 * çizelgesi, iki kipli kayıt formu, havale ve kabinet pencereleri, barkod etiketi. Veri ZUI_DH_REG; dosyalar
	 * ZUI_DH_MAIN belge derin oluşturmasıyla ZEV_IN/ZEV_OUT belgesi olur ve attach ile bağlanır (Ruling 5).
	 */
	return Controller.extend("zdh.main.screens.registry.Registry", {
		onInit: function () {
			var fnText = this._text.bind(this);
			this._oState = new JSONModel({
				busy: false, saving: false, tab: "in", kpis: this._kpis(null), regs: [], rows: [], selId: "", sel: {}, selRow: {},
				selUnit: "", selConf: "", selAtt: "", docs: [], timeline: [], form: {}, err: {}, files: [], filesText: "",
				units: [], users: [], folders: [], route: {}, file: {}, tpls: [], tplOptions: [], tplNew: {},
				types: ["RY", "DL", "TB", "TK", "FT"].map(function (k) { return { key: k, text: fnText("rgType" + k) }; }),
				channels: ["K", "E", "M", "R"].map(function (k) { return { key: k, text: fnText("rgCh" + k) }; }),
				confs: [0, 1, 2, 3, 4].map(function (k) { return { key: String(k), text: fnText("conf" + k) }; }),
				dues: RegistryModel.dueOptions(fnText)
			});
			this.getView().setModel(this._oState, "rg");
			this._resetForm("I");
			this.getOwnerComponent().getRouter().getRoute("registry").attachPatternMatched(this._onMatched, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_http: function () {
			if (!this._oHttp) {
				var oComponent = this.getOwnerComponent();
				this._oHttp = new ODataHttp(oComponent.getManifestEntry("/sap.app/dataSources/regService/uri"));
				this._oMain = new ODataHttp(oComponent.getManifestEntry("/sap.app/dataSources/mainService/uri"));
			}
			return this._oHttp;
		},

		_fail: function (oError) {
			this._oState.setProperty("/busy", false);
			this._oState.setProperty("/saving", false);
			MessageBox.error((oError && oError.message) || String(oError));
		},

		_kpis: function (oKpi) {
			return RegistryModel.kpis(oKpi, this._text.bind(this)).map(function (k) {
				return Object.assign(k, { tone: TONE[k.state] });
			});
		},

		_onMatched: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			if (oQuery.tab) {
				this._oState.setProperty("/tab", oQuery.tab);
			}
			var that = this, oHttp = this._http(), oState = this._oState;
			oState.setProperty("/busy", true);
			return Promise.all([
				oHttp.get("OrgName?$top=1000&$orderby=Text"),
				oHttp.get("UserName?$top=1000&$orderby=Name"),
				oHttp.get("FolderName?$top=1000&$orderby=Text")
			]).then(function (a) {
				oState.setProperty("/units", a[0].value || []);
				oState.setProperty("/users", [{ Uname: "", Name: "" }].concat(a[1].value || []));
				oState.setProperty("/folders", a[2].value || []);
				that._loadTemplates();
				return that._refresh(guid(oQuery.id));
			}).catch(this._fail.bind(this));
		},

		/** Liste ve KPI'ları yeniden okur; sId (yoksa seçili, o da yoksa sekmenin ilk satırı) seçilir. */
		_refresh: function (sId) {
			var that = this, oHttp = this._http(), oState = this._oState;
			oState.setProperty("/busy", true);
			return Promise.all([oHttp.get(RegistryModel.LIST_PATH), oHttp.get("RegKpi")]).then(function (a) {
				var aRegs = a[0].value || [];
				// Bildirimden gelen kayıt 1000 satırın dışında kaldıysa anahtarla okunur.
				var pEntry = !sId || aRegs.some(function (r) { return r.RegId === sId; }) ? Promise.resolve(null)
					: oHttp.get("Registry(" + sId + ")").catch(function () { return null; });
				return pEntry.then(function (oEntry) {
					return [RegistryModel.withEntry(aRegs, oEntry), a[1]];
				});
			}).then(function (a) {
				oState.setProperty("/regs", a[0]);
				oState.setProperty("/kpis", that._kpis((a[1].value || [])[0] || null));
				var sSel = sId || oState.getProperty("/selId");
				var oReg = oState.getProperty("/regs").filter(function (r) { return r.RegId === sSel; })[0];
				if (oReg && sId) {
					var sTab = oState.getProperty("/tab");
					if (sTab !== "all" && (sTab === "in") !== (oReg.Dir === "I")) {
						oState.setProperty("/tab", oReg.Dir === "I" ? "in" : "out");
					}
				}
				that._rebuild();
				oState.setProperty("/busy", false);
				var aRows = oState.getProperty("/rows");
				return that._select(oReg && aRows.some(function (r) { return r.id === sSel; }) ? sSel : (aRows[0] && aRows[0].id));
			});
		},

		_rebuild: function () {
			var oState = this._oState;
			oState.setProperty("/rows", RegistryModel.rows(oState.getProperty("/regs"), oState.getProperty("/tab"),
				this._text.bind(this)).map(function (r) {
				return Object.assign(r, { valueState: VALUE_STATE[r.state] });
			}));
		},

		_date: function (s) {
			return s ? DATE.format(new Date(String(s).length <= 10 ? s + "T00:00:00" : s)) : "";
		},

		_select: function (sId) {
			var that = this, oState = this._oState, oHttp = this._http();
			var oReg = oState.getProperty("/regs").filter(function (r) { return r.RegId === sId; })[0];
			oState.setProperty("/selId", oReg ? sId : "");
			oState.setProperty("/sel", oReg || {});
			if (!oReg) {
				oState.setProperty("/selRow", {});
				oState.setProperty("/docs", []);
				oState.setProperty("/timeline", []);
				return Promise.resolve();
			}
			var oRow = RegistryModel.rows([oReg], "all", this._text.bind(this))[0];
			oRow.valueState = VALUE_STATE[oRow.state];
			oState.setProperty("/selRow", oRow);
			oState.setProperty("/selUnit", [oReg.OrgPath, oReg.RespName].filter(Boolean).join(" · "));
			oState.setProperty("/selConf", this._text("conf" + (Number(oReg.ConfLevel) || 0)));
			oState.setProperty("/selAtt", this._text("rgAttN", [oReg.AttCount || 0]));
			var iReq = this._iReq = (this._iReq || 0) + 1;
			var sFilter = "?$filter=" + encodeURIComponent("RegId eq " + sId);
			return Promise.all([
				oHttp.get("RegDoc" + sFilter),
				oHttp.get("RegLog" + sFilter + "&$orderby=LogNo")
			]).then(function (a) {
				if (iReq !== that._iReq) {
					return;
				}
				oState.setProperty("/docs", (a[0].value || []).sort(function (x, y) { return (y.IsMain ? 1 : 0) - (x.IsMain ? 1 : 0); }));
				oState.setProperty("/timeline", RegistryModel.timeline(oReg, a[1].value || [], that._text.bind(that),
					that._date.bind(that)));
			}).catch(this._fail.bind(this));
		},

		onTab: function () {
			this._rebuild();
			var aRows = this._oState.getProperty("/rows");
			this._select(aRows[0] && aRows[0].id);
		},

		onSelect: function (oEvent) {
			var oItem = oEvent.getParameter("listItem");
			this._select(oItem.getBindingContext("rg").getProperty("id"));
		},

		// ------------------------------------------------------------ form
		/** @param {string} [sETag] düzenlenen taslağın okunan ETag'i (C10; ilk kayıtta If-Match) */
		_resetForm: function (sDir, oFrom, sETag) {
			var oToday = new Date();
			var oForm = Object.assign(RegistryModel.formDefaults(sDir, oToday), { TplId: "" }, oFrom || {});
			oForm.folderText = this._text("rgFolderAuto", [String(oToday.getFullYear()), MONTH.format(oToday)]);
			this._sEditId = oFrom && oFrom.RegId || "";
			this._sEditETag = this._sEditId ? ODataHttp.etag({ "@odata.etag": sETag }) : "";
			this._oState.setProperty("/form", oForm);
			this._oState.setProperty("/err", {});
			this._oState.setProperty("/files", []);
			this._oState.setProperty("/filesText", "");
			var oUploader = this.byId("rgFiles");
			if (oUploader && oUploader.clear) {
				oUploader.clear();
			}
		},

		_focusForm: function () {
			var oParty = this.byId("rgParty");
			var oDom = this.byId("rgForm").getDomRef();
			if (oDom && oDom.scrollIntoView) {
				oDom.scrollIntoView({ block: "start" });
			}
			setTimeout(function () { oParty.focus(); }, 0);
		},

		onNewIn: function () {
			this._resetForm("I");
			this._focusForm();
		},

		onNewOut: function () {
			this._resetForm("O");
			this._focusForm();
		},

		onFieldChange: function () {
			if (Object.keys(this._oState.getProperty("/err")).length) {
				this._validate();
			}
		},

		_validate: function () {
			var o = this._oState.getProperty("/form"), oErr = {};
			["Party", "Subject", "OrgId"].forEach(function (k) {
				oErr[k] = String(o[k] || "").trim() ? "None" : "Error";
			});
			this._oState.setProperty("/err", oErr);
			return Object.keys(oErr).every(function (k) { return oErr[k] === "None"; });
		},

		_payload: function (bCreate) {
			var o = this._oState.getProperty("/form");
			var p = { Party: o.Party.trim(), Subject: o.Subject.trim(), OrgId: o.OrgId, ConfLevel: o.ConfLevel };
			if (o.Dir === "I") {
				Object.assign(p, { ExtNo: o.ExtNo, Rtype: o.Rtype, Channel: o.Channel, DueRule: o.DueRule });
			}
			if (bCreate) {
				p.Dir = o.Dir;
				if (o.RefId) {
					p.RefId = o.RefId;
				}
			}
			return p;
		},

		/** Taslak yazılır (yeni: oluşturma; cevap taslağı: güncelleme), dosyalar yüklenip bağlanır. @returns {Promise<string>} RegId */
		_saveDraft: function () {
			var that = this, oHttp = this._http(), sId = this._sEditId;
			// İlk kayıt okunan sürümü ister (başkası değiştirdiyse 412); sonrakiler yanıtın ETag'iyle ya da "*".
			var p = sId ? oHttp.patch("Registry(" + sId + ")", this._payload(false), this._sEditETag).then(function (o) {
				that._sEditETag = ODataHttp.etag(o);
				return sId;
			}) : oHttp.post("Registry", this._payload(true)).then(function (o) {
				that._sEditETag = ODataHttp.etag(o);
				return o.RegId;
			});
			return p.then(function (sRegId) {
				// Sonraki adım başarısız olursa yeniden deneme aynı taslağı günceller (ikinci taslak açılmaz).
				that._sEditId = sRegId;
				return that._upload(sRegId, that._oState.getProperty("/files"), that._oState.getProperty("/form")).then(function () {
					return sRegId;
				});
			});
		},

		/**
		 * Mükerrer gerekçesi sorusu: aynı içerik sistemde varsa (örn. yarıda kalan önceki deneme) gerekçeyle yüklenir.
		 * @returns {Promise<string|null>} gerekçe; vazgeçilirse null
		 */
		_askDupReason: function (sFileName) {
			var that = this;
			return new Promise(function (resolve) {
				var oText = new TextArea({ width: "100%", rows: 3, liveChange: function () {
					oOk.setEnabled(!!oText.getValue().trim());
				} });
				var oOk = new Button({ text: that._text("rgDupContinue"), type: "Emphasized", enabled: false, press: function () {
					resolve(oText.getValue().trim());
					oDialog.close();
				} });
				var oDialog = new Dialog({
					title: that._text("rgDupTitle"),
					type: "Message",
					state: "Warning",
					content: [new Label({ text: that._text("rgDupReason", [sFileName]), labelFor: oText, wrapping: true }), oText],
					beginButton: oOk,
					endButton: new Button({ text: that._text("rgCancel"), press: function () {
						resolve(null);
						oDialog.close();
					} }),
					afterClose: function () { oDialog.destroy(); }
				});
				oDialog.open();
			});
		},

		/** Dosyaları ZEV_IN/ZEV_OUT belgesi olarak yükler ve evraka bağlar (ilki asıl belge, zaten yoksa). */
		_upload: function (sRegId, aFiles, oForm) {
			var that = this, oHttp = this._http();
			var bMain = this._sMainFor !== sRegId
				&& !this._oState.getProperty("/regs").some(function (r) { return r.RegId === sRegId && r.MainDocId; });
			return (aFiles || []).reduce(function (p, oFile) {
				return p.then(function () {
					return ODataHttp.base64(oFile.file);
				}).then(function (sContent) {
					// Belge tek eylemle oluşur (createWithFile). İçerik sistemde varsa sunucu gerekçe ister (033).
					return RegistryModel.postWithReason(function (sReason) {
						return that._oMain.post("Document/" + MAIN_NS + "createWithFile",
							RegistryModel.docPayload(oForm, oFile, sContent, sReason));
					}, that._askDupReason.bind(that, oFile.name));
				}).then(function (oDoc) {
					return oHttp.post("Registry(" + sRegId + ")/" + NS + "attach", { DocId: oDoc.DocId, IsMain: bMain }, "*");
				}).then(function () {
					// Bağlanan dosya listeden düşer: yeniden denemede yeniden yüklenmez.
					if (bMain) {
						that._sMainFor = sRegId;
						bMain = false;
					}
					var aLeft = that._oState.getProperty("/files").filter(function (f) { return f !== oFile; });
					that._oState.setProperty("/files", aLeft);
					that._oState.setProperty("/filesText", aLeft.length ? that._text("rgFilesN", [aLeft.length]) : "");
				});
			}, Promise.resolve());
		},

		onFiles: function (oEvent) {
			var aFiles = this._oState.getProperty("/files").concat(oEvent.getParameter("files") || []);
			this._oState.setProperty("/files", aFiles);
			this._oState.setProperty("/filesText", this._text("rgFilesN", [aFiles.length]));
		},

		onFileRejected: function (oEvent) {
			MessageToast.show(oEvent.getParameter("message"));
		},

		onDraft: function () {
			if (!this._validate()) {
				return;
			}
			var that = this, sDir = this._oState.getProperty("/form/Dir");
			this._oState.setProperty("/saving", true);
			this._saveDraft().then(function (sId) {
				that._oState.setProperty("/saving", false);
				MessageToast.show(that._text("rgDraftSaved"));
				that._resetForm(sDir);
				return that._refresh(sId);
			}).catch(this._fail.bind(this));
		},

		onSave: function () {
			if (!this._validate()) {
				return;
			}
			var that = this, oForm = this._oState.getProperty("/form");
			var sTpl = oForm.Dir === "O" ? oForm.TplId : "";
			this._oState.setProperty("/saving", true);
			this._saveDraft().then(function (sId) {
				// Kayıt numarası alındıktan sonra form bu kayda bağlı kalmaz: sonraki adım başarısız olursa
				// yeniden "Kaydet" kayıtlı evrakı güncellemeye çalışmasın.
				return that._register(sId, oForm.printLabel, "*", function () {
					that._resetForm("I");
				});
			}).then(function (oReg) {
				return sTpl ? that._letter(oReg, sTpl, oForm).catch(function (oError) {
					throw new Error(that._text("rgLetterFailed", [oReg.RegNo, (oError && oError.message) || String(oError)]));
				}) : null;
			}).then(function () {
				that._oState.setProperty("/saving", false);
			}).catch(this._fail.bind(this));
		},

		/** register eylemi; numara kayıtta verilir, evrak yeniden okunur. sETag: If-Match (C10). */
		_register: function (sId, bPrint, sETag, fnRegistered) {
			var that = this, oHttp = this._http();
			return oHttp.post("Registry(" + sId + ")/" + NS + "register", {}, sETag).then(function () {
				if (fnRegistered) {
					fnRegistered();
				}
				return oHttp.get("Registry(" + sId + ")");
			}).then(function (oReg) {
				var sUnit = (oReg.OrgPath || "").split("/").pop().trim();
				MessageToast.show(oReg.Dir === "I" ? that._text("rgSavedRouted", [oReg.RegNo, sUnit])
					: that._text("rgSavedOut", [oReg.RegNo]));
				if (bPrint) {
					that._printLabel(oReg);
				}
				return that._refresh(sId).then(function () {
					return oReg;
				});
			});
		},

		// ------------------------------------------------------------ giden yazı şablonu (M8 Task 4)
		/** Şablon listesi (içeriksiz); formdaki seçenekler yalnız etkin olanlar. */
		_loadTemplates: function () {
			var oState = this._oState, that = this;
			return this._http().get("LetterTemplate?$select=TplId,Name,Descr,FileName,Active&$orderby=Name").then(function (o) {
				var aAll = o.value || [];
				oState.setProperty("/tpls", aAll);
				oState.setProperty("/tplOptions", [{ TplId: "", Name: that._text("rgTplNone") }].concat(aAll.filter(function (t) {
					return t.Active;
				})));
				var sSel = oState.getProperty("/form/TplId");
				if (sSel && !aAll.some(function (t) { return t.TplId === sSel && t.Active; })) {
					oState.setProperty("/form/TplId", "");
				}
			}).catch(this._fail.bind(this));
		},

		/**
		 * Kayıtta numara verilen giden evrak için şablon doldurulur ve "<numara> <konu>.docx" olarak evraka eklenir.
		 * @returns {Promise} yazı yüklenip evrak yeniden okununca
		 */
		_letter: function (oReg, sTplId, oForm) {
			var that = this;
			return this._http().get("LetterTemplate(" + sTplId + ")?$select=Content").then(function (oTpl) {
				return LetterFill.fill(bytes(oTpl.Content), LetterFill.values(oReg));
			}).then(function (oBlob) {
				var sName = (oReg.RegNo + " " + (oReg.Subject || "")).replace(/[\\/:*?"<>|]+/g, "-").trim().slice(0, 250) + ".docx";
				return that._upload(oReg.RegId, [{ file: oBlob, name: sName, type: LetterFill.MIME }],
					Object.assign({}, oForm, { RefNo: oReg.RefNo || oForm.RefNo }));
			}).then(function () {
				MessageToast.show(that._text("rgTplCreated", [oReg.RegNo]));
				return that._refresh(oReg.RegId);
			});
		},

		onTemplates: function () {
			this._oState.setProperty("/tplNew", { Name: "", Descr: "", file: null, errName: "None", errFile: "None" });
			this._loadTemplates();
			this._dialog("Templates").then(function (o) { o.open(); });
		},

		onTplClose: function (oEvent) {
			oEvent.getSource().getParent().close();
		},

		onTplFile: function (oEvent) {
			var aFiles = oEvent.getParameter("files") || [];
			this._oState.setProperty("/tplNew/file", aFiles[0] || null);
			this._oState.setProperty("/tplNew/errFile", "None");
		},

		onTplFileWrong: function () {
			this._oState.setProperty("/tplNew/file", null);
			this._oState.setProperty("/tplNew/errFile", "Error");
		},

		onTplAdd: function () {
			var that = this, oState = this._oState, o = oState.getProperty("/tplNew");
			var bName = !!String(o.Name || "").trim();
			var bFile = !!o.file && /\.docx$/i.test(o.file.name) && o.file.size <= 2 * 1024 * 1024;
			oState.setProperty("/tplNew/errName", bName ? "None" : "Error");
			oState.setProperty("/tplNew/errFile", bFile ? "None" : "Error");
			if (!bName || !bFile) {
				return;
			}
			ODataHttp.base64(o.file).then(function (sContent) {
				return that._http().post("LetterTemplate", { Name: o.Name.trim(), Descr: o.Descr || "", FileName: o.file.name,
					Content: sContent, Active: true });
			}).then(function () {
				MessageToast.show(that._text("rgTplAdded", [o.Name.trim()]));
				oState.setProperty("/tplNew", { Name: "", Descr: "", file: null, errName: "None", errFile: "None" });
				var oUploader = that.byId("rgTplFile");
				if (oUploader) {
					oUploader.clear();
				}
				return that._loadTemplates();
			}).catch(this._fail.bind(this));
		},

		_tplRow: function (oEvent) {
			return oEvent.getSource().getBindingContext("rg").getObject();
		},

		onTplActive: function (oEvent) {
			var that = this, oTpl = this._tplRow(oEvent);
			this._http().patch("LetterTemplate(" + oTpl.TplId + ")", { Active: !!oEvent.getParameter("state") }, "*").then(function () {
				MessageToast.show(that._text("rgTplSaved"));
				return that._loadTemplates();
			}).catch(function (e) {
				that._loadTemplates();
				that._fail(e);
			});
		},

		onTplDelete: function (oEvent) {
			var that = this, oTpl = this._tplRow(oEvent);
			MessageBox.confirm(this._text("rgTplDeleteQ", [oTpl.Name]), {
				emphasizedAction: MessageBox.Action.OK,
				onClose: function (sAction) {
					if (sAction !== MessageBox.Action.OK) {
						return;
					}
					that._http().del("LetterTemplate(" + oTpl.TplId + ")", "*").then(function () {
						MessageToast.show(that._text("rgTplDeleted"));
						return that._loadTemplates();
					}).catch(that._fail.bind(that));
				}
			});
		},

		onTplDownload: function (oEvent) {
			var oTpl = this._tplRow(oEvent);
			this._http().get("LetterTemplate(" + oTpl.TplId + ")?$select=Content,FileName").then(function (o) {
				FileUtil.save(bytes(o.Content), String(o.FileName || "sablon.docx").replace(/\.docx$/i, ""), "docx", LetterFill.MIME);
			}).catch(this._fail.bind(this));
		},

		// ------------------------------------------------------------ ayrıntı eylemleri
		_sel: function () {
			return this._oState.getProperty("/sel");
		},

		_act: function (sAction, oBody, fnToast) {
			var that = this, oReg = this._sel(), sETag = ODataHttp.etag(oReg);
			return Once.run(this, "act", function () {
				return that._http().post("Registry(" + oReg.RegId + ")/" + NS + sAction, oBody || {}, sETag).then(function (oResult) {
					return that._refresh(oReg.RegId).then(function () {
						if (fnToast) {
							MessageToast.show(fnToast(oResult));
						}
						return oResult;
					});
				}).catch(that._fail.bind(that));
			});
		},

		onRegister: function () {
			var that = this, oSel = this._sel();
			Once.run(this, "act", function () {
				return that._register(oSel.RegId, false, ODataHttp.etag(oSel)).catch(that._fail.bind(that));
			});
		},

		onEdit: function () {
			var o = this._sel();
			this._resetForm(o.Dir, { RegId: o.RegId, Party: o.Party, ExtNo: o.ExtNo, Subject: o.Subject, Rtype: o.Rtype || "RY",
				Channel: o.Channel || "K", OrgId: o.OrgId, ConfLevel: o.ConfLevel, DueRule: o.DueRule, RefId: o.RefId, RefNo: o.RefNo },
				o["@odata.etag"]);
			this._focusForm();
		},

		onDelete: function () {
			var that = this, oReg = this._sel();
			MessageBox.confirm(this._text("rgDeleteBtn") + ": " + (oReg.Subject || ""), {
				emphasizedAction: MessageBox.Action.OK,
				onClose: function (sAction) {
					if (sAction !== MessageBox.Action.OK) {
						return;
					}
					that._http().del("Registry(" + oReg.RegId + ")", ODataHttp.etag(oReg)).then(function () {
						MessageToast.show(that._text("rgDeleted"));
						that._oState.setProperty("/selId", "");
						return that._refresh();
					}).catch(that._fail.bind(that));
				}
			});
		},

		_dialog: function (sName) {
			this._mDialogs = this._mDialogs || {};
			if (!this._mDialogs[sName]) {
				this._mDialogs[sName] = Fragment.load({ id: this.getView().getId(), name: "zdh.main.screens.registry." + sName,
					controller: this }).then(function (oDialog) {
					this.getView().addDependent(oDialog);
					return oDialog;
				}.bind(this));
			}
			return this._mDialogs[sName];
		},

		onDialogCancel: function (oEvent) {
			oEvent.getSource().getParent().close();
		},

		onRoute: function () {
			this._oState.setProperty("/route", { OrgId: this._sel().OrgId, Resp: "", Note: "" });
			this._dialog("Route").then(function (o) { o.open(); });
		},

		onRouteOk: function (oEvent) {
			var that = this, o = this._oState.getProperty("/route");
			oEvent.getSource().getParent().close();
			var oUnit = this._oState.getProperty("/units").filter(function (u) { return u.OrgId === o.OrgId; })[0];
			this._act("route", { OrgId: o.OrgId, Resp: o.Resp || "", Note: o.Note || "" }, function () {
				return that._text("rgRouted", [oUnit ? oUnit.Text : ""]);
			});
		},

		onReply: function () {
			var that = this, oIn = this._sel();
			this._act("reply", {}).then(function (oResult) {
				var sNew = oResult && (oResult.RegId || (oResult.value && oResult.value.RegId));
				if (!sNew) {
					return;
				}
				return that._http().get("Registry(" + sNew + ")").then(function (o) {
					that._resetForm("O", { RegId: o.RegId, Party: o.Party, Subject: o.Subject, OrgId: o.OrgId, ConfLevel: o.ConfLevel,
						RefId: o.RefId, RefNo: o.RefNo || oIn.RegNo }, o["@odata.etag"]);
					MessageToast.show(that._text("rgReplyOpened", [oIn.RegNo]));
					that._focusForm();
				});
			});
		},

		onSend: function () {
			var that = this, sNo = this._sel().RegNo;
			this._act("send", {}, function () { return that._text("rgSent", [sNo]); });
		},

		onClose: function () {
			var that = this, oReg = this._sel();
			MessageBox.confirm(this._text("rgCloseTitle") + ": " + oReg.RegNo, {
				emphasizedAction: MessageBox.Action.OK,
				onClose: function (sAction) {
					if (sAction === MessageBox.Action.OK) {
						that._act("close", { Note: "" }, function () { return that._text("rgClosed", [oReg.RegNo]); });
					}
				}
			});
		},

		onFile: function () {
			this._oState.setProperty("/file", { FolderId: "" });
			this._dialog("File").then(function (o) { o.open(); });
		},

		onFileOk: function (oEvent) {
			var that = this, sFolder = this._oState.getProperty("/file/FolderId");
			oEvent.getSource().getParent().close();
			var oFolder = this._oState.getProperty("/folders").filter(function (f) { return f.FolderId === sFolder; })[0];
			this._act("fileToCabinet", { FolderId: sFolder }, function () {
				return that._text("rgFiled", [oFolder ? oFolder.Text : ""]);
			});
		},

		onAddFile: function () {
			var that = this, oReg = this._sel();
			var oInput = document.createElement("input");
			oInput.type = "file";
			oInput.multiple = true;
			oInput.addEventListener("change", function () {
				var aFiles = Array.prototype.map.call(oInput.files || [], function (f) {
					return { file: f, name: f.name, size: f.size, type: f.type };
				});
				if (!aFiles.length) {
					return;
				}
				that._http();
				that._upload(oReg.RegId, aFiles, { Dir: oReg.Dir, Party: oReg.Party, ExtNo: oReg.ExtNo, Subject: oReg.Subject,
					Rtype: oReg.Rtype, RefNo: oReg.RefNo, OrgId: oReg.OrgId, ConfLevel: oReg.ConfLevel }).then(function () {
					MessageToast.show(that._text("rgAttached", [aFiles.map(function (f) { return f.name; }).join(", ")]));
					return that._refresh(oReg.RegId);
				}).catch(that._fail.bind(that));
			});
			oInput.click();
		},

		onMail: function () {
			var oReg = this._sel();
			ShareDialog.open({
				owner: this.getView(),
				model: this.getOwnerComponent().getModel("collab"),
				docId: oReg.MainDocId,
				title: oReg.RegNo + " · " + oReg.Subject,
				tab: "mail",
				conf: Number(oReg.ConfLevel) || 0
			});
		},

		onOpenDoc: function (oEvent) {
			this.getOwnerComponent().toDocument(oEvent.getSource().getBindingContext("rg").getProperty("DocId"));
		},

		onLabel: function () {
			this._printLabel(this._sel());
		},

		/** Barkod etiketi (Ruling 10): Code 128-B, numara, tarih, kurum; tarayıcının yazdırma penceresi. */
		_printLabel: function (oReg) {
			if (!oReg || !oReg.RegNo) {
				return;
			}
			var oWin = window.open("", "_blank", "width=480,height=320");
			if (!oWin) {
				MessageToast.show(this._text("rgLabel"));
				return;
			}
			var sSvg = barcode128.svg(oReg.RegNo, { height: 64, moduleWidth: 2 });
			oWin.document.open();
			oWin.document.write("<!DOCTYPE html><html><head><meta charset=\"utf-8\"><title>" + esc(oReg.RegNo) + "</title>" +
				"<style>body{font-family:Arial,sans-serif;margin:12px}p{margin:4px 0}.no{font:bold 16px monospace}" +
				"@media print{@page{size:80mm 50mm;margin:4mm}}</style></head><body>" + sSvg +
				"<p class=\"no\">" + esc(oReg.RegNo) + "</p><p>" + esc(this._date(oReg.RegDate)) + " · " + esc(oReg.Party) + "</p>" +
				"<p>" + esc(this._text("rgLabelOrg")) + "</p></body></html>");
			oWin.document.close();
			oWin.focus();
			oWin.print();
		}
	});
});
