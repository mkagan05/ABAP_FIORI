sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/m/Input",
	"sap/m/Label",
	"sap/m/Select",
	"sap/m/DatePicker",
	"sap/ui/core/Item",
	"sap/m/MessageBox",
	"sap/m/MessageToast",
	"zdh/upload/model/IndexForm",
	"zdh/upload/model/DocService",
	"zdh/upload/model/DupDialog",
	"zdh/upload/model/UploadFlow",
	"zdh/upload/model/UploadRunner",
	"zdh/upload/model/UploadSteps",
	"zdh/upload/model/CsvImport",
	"zdh/upload/model/MailQueue",
	"sap/ui/core/Fragment",
	"zdh/lib/AppNav"
], function (Controller, JSONModel, Filter, FilterOperator, Input, Label, Select, DatePicker, Item, MessageBox,
	MessageToast, IndexForm, DocService, DupDialog, UploadFlow, UploadRunner, UploadSteps, CsvImport, MailQueue, Fragment, AppNav) {
	"use strict";

	var ACTIVE_ONLY = new Filter("IsActiveEntity", FilterOperator.EQ, true);
	var STEP_KEYS = { file: "stepFile", index: "stepIndex", sap: "stepSap", flow: "stepFlow" };
	// Kabuk içinde "…&/upload?folder=<klasör>" (Kabinetler "Buraya yükle", M7d Ruling 11).
	var FOLDER_IN_HASH = /[?&]folder=([0-9a-fA-F-]{36})/;
	var NO_ID = "00000000-0000-0000-0000-000000000000";

	function rows(oModel, sPath, aFilters) {
		return oModel.bindList(sPath, null, null, aFilters || []).requestContexts(0, 1000).then(function (aCtx) {
			return aCtx.map(function (o) {
				return o.getObject();
			});
		});
	}

	return Controller.extend("zdh.upload.controller.Upload", {
		onInit: function () {
			this._oForm = new JSONModel({
				busy: false, docTypes: [], orgs: [], folders: [], docType: "", title: "", orgId: "",
				folderId: this.getOwnerComponent().getStartupFolder() || this._hashFolder(), fields: [], values: {}, results: [],
				steps: [], files: 0, repoText: "", sapObj: "", sapObjLabel: "", objKey: "", conf: "2", flowText: "",
				flowAuto: false, startFlow: false,
				// ZCL_DH_CONFIG varsayılanları; Config satırları gelince üzerine yazılır
				maxMb: 100, extensions: "pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg"
			});
			this.getView().setModel(this._oForm, "form");
			this._oService = new DocService(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/mainService/uri"),
				undefined, this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/wfService/uri"));
			this._oForm.attachPropertyChange(this._updateSteps, this);
			this._fnHash = function () {
				var sFolder = this._hashFolder();
				if (sFolder) {
					this._oForm.setProperty("/folderId", sFolder);
				}
			}.bind(this);
			window.addEventListener("hashchange", this._fnHash);
			this._updateSteps();
			this._loadCatalog();
			this._oMail = new JSONModel({ items: [], activeId: "", activeText: "" });
			this.getView().setModel(this._oMail, "mail");
			this._loadMail();
		},

		onExit: function () {
			window.removeEventListener("hashchange", this._fnHash);
		},

		_hashFolder: function () {
			var m = FOLDER_IN_HASH.exec(window.location.hash || "");
			return m ? m[1] : "";
		},

		/** Adım göstergesi (UploadSteps): dosya, zorunlu indeksler, SAP nesne anahtarı. */
		_updateSteps: function () {
			var oData = this._oForm.getData();
			var oI18n = this._bundle("i18n");
			var aSteps = UploadSteps.state({
				files: oData.files,
				requiredOk: !!oData.docType && !IndexForm.missing(oData.fields, oData.values).length,
				needsSap: !!oData.sapObj,
				objKey: oData.objKey
			});
			this._oForm.setProperty("/steps", aSteps.map(function (s, i) {
				return Object.assign(s, { text: (s.done ? "" : (i + 1) + " ") + oI18n.getText(STEP_KEYS[s.key]) });
			}));
		},

		onFilesChanged: function (oEvent) {
			this._oForm.setProperty("/files", oEvent.getParameter("count"));
			this._updateSteps();
		},

		onStepInput: function () {
			this._updateSteps();
		},

		_odata: function () {
			return this.getOwnerComponent().getModel();
		},

		_loadCatalog: function () {
			var oModel = this._odata();
			var oForm = this._oForm;
			var fnKeyText = function (sKey) {
				return function (o) {
					return { key: o[sKey], text: o.Text };
				};
			};
			var that = this;
			Promise.all([
				// Yönetim nesneleri draftlı: yalnız etkin örnekler (açık taslaklar değil).
				rows(oModel, "/DocType", [new Filter("Active", FilterOperator.EQ, true), ACTIVE_ONLY]),
				rows(oModel, "/DocTypeName"),
				rows(oModel, "/OrgName"),
				rows(oModel, "/FolderName"),
				rows(oModel, "/Config", [ACTIVE_ONLY]),
				rows(oModel, "/Org", [ACTIVE_ONLY]),
				rows(oModel, "/Repo", [ACTIVE_ONLY]),
				this._oService.flowNames()
			]).then(function (a) {
				var mNames = {};
				a[1].forEach(function (o) {
					mNames[o.Doctype] = o.Text;
				});
				that._mTypes = {};
				a[0].forEach(function (o) {
					that._mTypes[o.Doctype] = o;
				});
				that._mRepo = {};
				a[6].forEach(function (o) {
					that._mRepo[o.RepoId] = o.Descr || "";
				});
				that._mFlow = a[7];
				oForm.setProperty("/docTypes", a[0].map(function (o) {
					return { key: o.Doctype, text: (mNames[o.Doctype] || o.Doctype) + " (" + o.Doctype + ")" };
				}));
				// Sektör / birim: "Enerji / Muhasebe" (birim yolu).
				var mOrgName = {}, mOrg = {};
				a[2].forEach(function (o) {
					mOrgName[o.OrgId] = o.Text;
				});
				that._mOrgCode = {};
				a[5].forEach(function (o) {
					mOrg[o.OrgId] = o;
					if (o.Code) {
						that._mOrgCode[String(o.Code).toUpperCase()] = o.OrgId;
					}
				});
				oForm.setProperty("/orgs", a[2].map(function (o) {
					var oUp = mOrg[o.OrgId] && mOrg[o.OrgId].ParentId;
					return { key: o.OrgId, text: (oUp && mOrgName[oUp] ? mOrgName[oUp] + " / " : "") + o.Text };
				}).sort(function (x, y) {
					return x.text.localeCompare(y.text);
				}));
				oForm.setProperty("/folders", a[3].map(fnKeyText("FolderId")));
				a[4].forEach(function (o) {
					if (o.ConfKey === "MAX_FILE_MB" && parseInt(o.ConfValue, 10) > 0) {
						oForm.setProperty("/maxMb", parseInt(o.ConfValue, 10));
					} else if (o.ConfKey === "ALLOWED_EXTENSIONS") {
						oForm.setProperty("/extensions", o.ConfValue);
					}
				});
			}).catch(this._showError.bind(this));
		},

		onDocTypeChange: function () {
			var sType = this._oForm.getProperty("/docType");
			var that = this;
			this._oForm.setProperty("/values", {});
			this._oForm.setProperty("/fields", []);
			this._applyType(sType);
			if (sType) {
				// Tür ekran açıkken başka akışa bağlandıysa satır güncellenir.
				this._freshType(sType).then(function (oType) {
					if (that._oForm.getProperty("/docType") === sType) {
						that._applyFlow(oType);
					}
				});
			}
			if (!sType) {
				this._renderIndexForm();
				this._updateSteps();
				return;
			}
			this._typeDefs(sType).then(function (aDefs) {
				that._oForm.setProperty("/fields", aDefs);
				that._renderIndexForm();
				that._updateSteps();
			}).catch(this._showError.bind(this));
		},

		/** Türün etkin indeks alanları ve değer listeleri → IndexForm tanımları. @returns {Promise<object[]>} */
		_typeDefs: function (sType) {
			var oModel = this._odata();
			var oByType = new Filter("Doctype", FilterOperator.EQ, sType);
			return Promise.all([rows(oModel, "/DocTypeField", [oByType, ACTIVE_ONLY]), rows(oModel, "/FieldName", [oByType])]).then(function (a) {
				var mText = {};
				a[1].forEach(function (o) {
					mText[o.Fieldname] = o.Text;
				});
				var aFields = a[0].map(function (o) {
					return Object.assign({}, o, { Text: mText[o.Fieldname] });
				});
				var aLists = aFields.map(function (o) {
					return o.Vlist;
				}).filter(Boolean);
				var pLists = aLists.length ? rows(oModel, "/ValueName", [new Filter({
					filters: aLists.map(function (s) {
						return new Filter("Vlist", FilterOperator.EQ, s);
					}),
					and: false
				})]) : Promise.resolve([]);
				return pLists.then(function (aValues) {
					var mLists = {};
					aValues.forEach(function (o) {
						(mLists[o.Vlist] = mLists[o.Vlist] || []).push({ key: o.ValCode, text: o.Text });
					});
					return IndexForm.build(aFields, mLists);
				});
			});
		},

		/** Türün deposu, SAP nesnesi, gizlilik varsayılanı ve akışı (Ruling 13). */
		_applyType: function (sType) {
			var oType = (this._mTypes || {})[sType] || {};
			var oI18n = this._bundle("i18n");
			this._oForm.setProperty("/repoText", oType.RepoId ? oType.RepoId + ((this._mRepo || {})[oType.RepoId] ?
				" · " + this._mRepo[oType.RepoId] : "") : "");
			this._oForm.setProperty("/sapObj", oType.SapObj || "");
			this._oForm.setProperty("/sapObjLabel", oI18n.getText("sapObj", [oType.SapObjText || oType.SapObj || ""]));
			this._oForm.setProperty("/objKey", "");
			this._oForm.setProperty("/conf", String(oType.ConfDefault || 2));
			this._applyFlow(oType);
		},

		/** Akış satırı ("Yükledikten sonra akışı başlat: …") türün akış ayarından. */
		_applyFlow: function (oType) {
			var oI18n = this._bundle("i18n");
			var sFlow = oType.WfId ? (this._mFlow || {})[oType.WfId] || oType.WfId : "";
			this._oForm.setProperty("/flowText", sFlow ? oI18n.getText("startFlow", [sFlow]) : "");
			this._oForm.setProperty("/flowAuto", oType.WfStart === "A");
			this._oForm.setProperty("/startFlow", !!sFlow);
		},

		onFillFromSap: function () {
			var oData = this._oForm.getData();
			var oI18n = this._bundle("i18n");
			var that = this;
			if (!oData.docType || !String(oData.objKey || "").trim()) {
				return Promise.resolve();
			}
			this._oForm.setProperty("/busy", true);
			return this._oService.fillFromSap(oData.docType, oData.objKey).then(function (aRows) {
				that._oForm.setProperty("/busy", false);
				that._oForm.setProperty("/values", IndexForm.fill(oData.fields, oData.values, aRows));
				that._updateSteps();
				MessageToast.show(oI18n.getText(aRows.length ? "filled" : "fillNone"));
			}).catch(this._showError.bind(this));
		},

		onBarcode: function () {
			MessageBox.information(this._bundle("i18n").getText("barcodeInfo"));
		},

		_renderIndexForm: function () {
			var oForm = this.byId("indexForm");
			var oBundle = this._bundle("i18n");
			oForm.destroyContent();
			var aDefs = this._oForm.getProperty("/fields");
			if (!aDefs.length) {
				oForm.addContent(new Label({ text: oBundle.getText("noIndex") }));
				return;
			}
			aDefs.forEach(function (oDef) {
				var sPath = "form>/values/" + oDef.name;
				var oControl;
				if (oDef.type === "list") {
					oControl = new Select({
						forceSelection: false,
						selectedKey: "{" + sPath + "}",
						items: [new Item({ key: "", text: "" })].concat(oDef.items.map(function (o) {
							return new Item({ key: o.key, text: o.text });
						}))
					});
				} else if (oDef.type === "date") {
					oControl = new DatePicker({ value: "{" + sPath + "}", valueFormat: "yyyy-MM-dd", displayFormat: "dd.MM.yyyy",
						placeholder: oBundle.getText("datePh") });
				} else {
					oControl = new Input({
						value: "{" + sPath + "}",
						maxLength: oDef.maxLength,
						type: oDef.type === "number" ? "Number" : "Text"
					});
				}
				oControl.data("field", oDef.name);
				oForm.addContent(new Label({ text: oDef.label, required: oDef.required, labelFor: oControl }));
				oForm.addContent(oControl);
			});
		},

		/** "Arşivle": belge etkin durumda oluşur (akış türe göre). */
		onUpload: function () {
			this._bDraft = false;
			this.byId("uploader").submit();
		},

		/** "Taslak kaydet": Status D, akış başlamaz (M7d Ruling 2). */
		onDraft: function () {
			this._bDraft = true;
			this.byId("uploader").submit();
		},

		onFileRejected: function (oEvent) {
			MessageToast.show(oEvent.getParameter("message"));
		},

		onFilesReady: function (oEvent) {
			var aFiles = oEvent.getParameter("files");
			var oI18n = this._bundle("i18n");
			var oDh = this._bundle("dh");
			var oData = this._oForm.getData();
			if (!aFiles.length) {
				MessageToast.show(oI18n.getText("noFiles"));
				return;
			}
			if (!oData.docType) {
				MessageBox.error(oI18n.getText("chooseType"));
				return;
			}
			var aMissing = IndexForm.missing(oData.fields, oData.values);
			this._updateSteps();
			this._markMissing(aMissing);
			if (aMissing.length) {
				MessageBox.error(oDh.getText("msg.requiredMissing"));
				return;
			}
			var sMailId = this._oMail.getProperty("/activeId");
			if (sMailId) {
				// "Al" postayı ayırmaz: başkası işlediyse ya da yok sayıldıysa belge oluşturulmaz (175).
				return this._oService.mailStatus(sMailId).then(function (sStatus) {
					if (sStatus === "N") {
						return this._upload(aFiles);
					}
					this.onMailRelease();
					this.byId("uploader").reset();
					MessageBox.error(oI18n.getText("mailGone"));
					return this._loadMail();
				}.bind(this));
			}
			return this._upload(aFiles);
		},

		/**
		 * Türün akış ayarı sunucudan yeniden okunur: ekran açıkken türün akışı değiştirildiyse eski akış başlatılmaz.
		 * @param {string} sType belge türü
		 * @returns {Promise<object>} güncel tür satırı (okunamazsa bellekteki)
		 */
		_freshType: function (sType) {
			var that = this;
			return rows(this._odata(), "/DocType", [new Filter("Doctype", FilterOperator.EQ, sType), ACTIVE_ONLY]).then(function (a) {
				if (a[0]) {
					that._mTypes[sType] = a[0];
				}
				return (that._mTypes || {})[sType] || {};
			}, function () {
				return (that._mTypes || {})[sType] || {};
			});
		},

		_upload: function (aFiles) {
			var oData = this._oForm.getData();
			return this._freshType(oData.docType).then(function (oType) {
				return this._uploadWith(aFiles, oType);
			}.bind(this));
		},

		_uploadWith: function (aFiles, oType) {
			var oI18n = this._bundle("i18n");
			var oDh = this._bundle("dh");
			var oData = this._oForm.getData();
			var bDraft = !!this._bDraft;
			var oForm = {
				docType: oData.docType,
				title: aFiles.length === 1 ? oData.title.trim() : "",
				orgId: oData.orgId,
				folderId: oData.folderId,
				index: IndexForm.toIndex(oData.fields, oData.values),
				dupJson: IndexForm.toDupJson(oData.fields, oData.values),
				confLevel: Number(oData.conf) || 0,
				draft: bDraft,
				sapObj: oData.sapObj,
				objKey: oData.objKey
			};
			var sStartFlow = UploadFlow.flowToStart(oType, oData.startFlow, bDraft);
			var oDeps = {
				service: this._oService,
				askDuplicate: function (aHits, sName) {
					var oHandle = DupDialog.create(aHits, oDh, sName);
					this.getView().addDependent(oHandle.dialog);
					oHandle.dialog.open();
					return oHandle.result.then(function (oResult) {
						oHandle.dialog.destroy();
						return oResult;
					});
				}.bind(this)
			};
			this._oForm.setProperty("/busy", true);
			var that = this;
			UploadRunner.run(aFiles, function (oFile) {
				return UploadFlow.uploadOne(oFile, oForm, oDeps);
			}).then(function (aResults) {
				var aOk = aResults.filter(function (o) {
					return o.status === "ok";
				});
				var nFlowOk = 0, nFlowFail = 0;
				var pFlows = !sStartFlow ? Promise.resolve() : aOk.reduce(function (p, o) {
					return p.then(function () {
						return that._oService.startFlow(o.docId, sStartFlow).then(function () { nFlowOk++; }, function () { nFlowFail++; });
					});
				}, Promise.resolve());
				return pFlows.then(function () {
					that._oForm.setProperty("/busy", false);
					that._oForm.setProperty("/results", aResults);
					var aMsg = [bDraft ? oI18n.getText("draftDone") : oDh.getText("msg.uploadDone", [aOk.length])];
					if (nFlowOk) {
						aMsg.push(oI18n.getText("flowStarted", [nFlowOk]));
					}
					if (nFlowFail) {
						aMsg.push(oI18n.getText("flowFailed", [nFlowFail]));
					}
					MessageToast.show(aMsg.join(" · "));
					if (aOk.length === aResults.length) {
						that.byId("uploader").reset();
						var mClear = UploadFlow.cleared();
						Object.keys(mClear).forEach(function (k) { that._oForm.setProperty("/" + k, mClear[k]); });
						that._updateSteps();
					}
					return that._finishMail(aResults);
				});
			});
		},

		// ------------------------------------------------------------ E-posta kutusu (M8 Task 7)
		/** Kuyruktaki yeni postalar; servis ya da izin yoksa kart boş kalır. */
		_loadMail: function () {
			var oI18n = this._bundle("i18n"), oMail = this._oMail;
			return this._oService.mailInbox().then(function (aRows) {
				oMail.setProperty("/items", aRows.map(function (o) {
					var sAt = o.ReceivedAt ? new Date(o.ReceivedAt).toLocaleString() : "";
					return Object.assign({}, o, { info: oI18n.getText("mailInfo", [o.FromAddr || "", sAt, o.AttCount || 0]) });
				}));
			}, function () {
				oMail.setProperty("/items", []);
			});
		},

		/** "Al": kuralın türü, birimi ve klasörü forma, ekler yükleyiciye geçer; yükleme bitince posta içe aktarıldı olur. */
		onMailTake: function (oEvent) {
			var oMail = oEvent.getSource().getBindingContext("mail").getObject();
			var oI18n = this._bundle("i18n"), oForm = this._oForm, that = this;
			if (oMail.Doctype && (this._mTypes || {})[oMail.Doctype] && oForm.getProperty("/docType") !== oMail.Doctype) {
				oForm.setProperty("/docType", oMail.Doctype);
				this.onDocTypeChange();
			}
			if (oMail.OrgId && oMail.OrgId !== NO_ID) {
				oForm.setProperty("/orgId", oMail.OrgId);
			}
			if (oMail.FolderId && oMail.FolderId !== NO_ID) {
				oForm.setProperty("/folderId", oMail.FolderId);
			}
			oForm.setProperty("/title", oMail.Subject || "");
			oForm.setProperty("/busy", true);
			return this._oService.mailAttachments(oMail.MailId).then(function (aFiles) {
				var oUploader = that.byId("uploader");
				oUploader.reset();
				// Türün biçim ve boyut kuralına uymayan ek yükleyicide reddedilir (fileRejected iletisi); sayılmaz.
				var nAdded = aFiles.filter(function (f) {
					return oUploader.addFile(f);
				}).length;
				that._oMail.setProperty("/activeId", oMail.MailId);
				that._oMail.setProperty("/activeText", oI18n.getText("mailActive", [oMail.Subject || "", nAdded]));
				oForm.setProperty("/busy", false);
				MessageToast.show(oI18n.getText("mailTaken", [nAdded]));
			}).catch(function (e) {
				oForm.setProperty("/busy", false);
				that._showError(e);
			});
		},

		/** Formdaki postadan vazgeç (kuyrukta kalır). */
		onMailRelease: function () {
			this._oMail.setProperty("/activeId", "");
			this._oMail.setProperty("/activeText", "");
		},

		onMailDiscard: function (oEvent) {
			var oMail = oEvent.getSource().getBindingContext("mail").getObject();
			var oI18n = this._bundle("i18n"), that = this;
			MessageBox.confirm(oI18n.getText("mailDiscardQ", [oMail.Subject || ""]), {
				onClose: function (sAction) {
					if (sAction !== MessageBox.Action.OK) {
						return;
					}
					that._oService.discardMail(oMail.MailId).then(function () {
						if (that._oMail.getProperty("/activeId") === oMail.MailId) {
							that.onMailRelease();
						}
						MessageToast.show(oI18n.getText("mailDiscarded"));
						return that._loadMail();
					}).catch(that._showError.bind(that));
				}
			});
		},

		/** Yükleme sonrası: formdaki postadan belge oluştuysa posta "içe aktarıldı" olur ve kuyruktan düşer. */
		_finishMail: function (aResults) {
			var sMailId = this._oMail.getProperty("/activeId");
			var aDocIds = MailQueue.docIds(aResults);
			// Postanın formdaki işi bu yüklemeyle biter: belge oluşmadıysa posta kutuda kalır, sonraki yüklemeye bağlanmaz.
			this.onMailRelease();
			if (!sMailId || !aDocIds.length) {
				return Promise.resolve();
			}
			var that = this;
			return this._oService.markImported(sMailId, aDocIds).then(function () {
				return that._loadMail();
			}, function (e) {
				that._showError(e);
			});
		},

		// ------------------------------------------------------------ CSV ile toplu içe aktarma (M8 Task 5)
		onCsvOpen: function () {
			if (!this._oCsv) {
				this._oCsv = new JSONModel();
				this.getView().setModel(this._oCsv, "csv");
			}
			this._oCsv.setData({ text: "", files: [], docsText: "", draft: false, rows: [], ready: 0, summary: "",
				summaryType: "Information", busy: false, done: false });
			if (!this._pCsvDialog) {
				this._pCsvDialog = Fragment.load({ id: this.getView().getId(), name: "zdh.upload.view.CsvImport", controller: this })
					.then(function (oDialog) {
						this.getView().addDependent(oDialog);
						return oDialog;
					}.bind(this));
			}
			var that = this;
			this._pCsvDialog.then(function (oDialog) {
				that.byId("csvFile").clear();
				that.byId("csvDocs").clear();
				oDialog.open();
			});
		},

		onCsvClose: function (oEvent) {
			oEvent.getSource().getParent().close();
		},

		onCsvFile: function (oEvent) {
			var oFile = (oEvent.getParameter("files") || [])[0];
			var that = this;
			this._oCsv.setProperty("/text", "");
			this._csvReset();
			if (!oFile) {
				return Promise.resolve();
			}
			var pText = oFile.text ? oFile.text() : new Response(oFile).text();
			return pText.then(function (sText) {
				if (CsvImport.badEncoding(sText)) {
					MessageBox.error(that._bundle("i18n").getText("csvErrEncoding"));
					return;
				}
				that._oCsv.setProperty("/text", sText);
			});
		},

		onCsvDocs: function (oEvent) {
			var aFiles = Array.prototype.slice.call(oEvent.getParameter("files") || []).map(function (f) {
				return { name: f.name, type: f.type, file: f };
			});
			this._oCsv.setProperty("/files", aFiles);
			this._oCsv.setProperty("/docsText", aFiles.length ? this._bundle("i18n").getText("csvDocsN", [aFiles.length]) : "");
			this._csvReset();
		},

		_csvReset: function () {
			this._oCsv.setProperty("/rows", []);
			this._oCsv.setProperty("/ready", 0);
			this._oCsv.setProperty("/summary", "");
			this._oCsv.setProperty("/done", false);
		},

		_csvText: function (oMsg) {
			return this._bundle("i18n").getText(oMsg.key, oMsg.args);
		},

		/** Satırın ekran durumu: hazır (uyarılarıyla) ya da hata metni. */
		_csvRow: function (oRow) {
			var that = this;
			var aWarn = oRow.warnings.map(function (w) { return that._csvText(w); });
			return Object.assign(oRow, {
				statusText: oRow.status === "ok" ? [this._bundle("i18n").getText("csvReady")].concat(aWarn).join(" · ")
					: this._csvText(oRow.error),
				state: oRow.status === "ok" ? (aWarn.length ? "Warning" : "Success") : "Error"
			});
		},

		onCsvAnalyze: function () {
			var oCsv = this._oCsv, oI18n = this._bundle("i18n"), that = this;
			var sText = oCsv.getProperty("/text"), aFiles = oCsv.getProperty("/files");
			if (!sText || !aFiles.length) {
				MessageToast.show(oI18n.getText("csvNeedFiles"));
				return Promise.resolve();
			}
			var oParsed = CsvImport.parse(sText);
			if (oParsed.rows.length > CsvImport.MAX_ROWS) {
				MessageBox.error(oI18n.getText("csvTooMany", [oParsed.rows.length, CsvImport.MAX_ROWS]));
				return Promise.resolve();
			}
			var aTypes = CsvImport.typeCodes(oParsed).filter(function (t) { return !!(that._mTypes || {})[t]; });
			oCsv.setProperty("/busy", true);
			return Promise.all(aTypes.map(function (t) { return that._typeDefs(t); })).then(function (aDefs) {
				var mCatalog = { types: {}, orgs: that._mOrgCode || {} };
				aTypes.forEach(function (t, n) {
					mCatalog.types[t] = { conf: Number(that._mTypes[t].ConfDefault) || 2, defs: aDefs[n] };
				});
				var oPlan = CsvImport.plan(oParsed, aFiles, mCatalog);
				oCsv.setProperty("/rows", oPlan.rows.map(that._csvRow.bind(that)));
				oCsv.setProperty("/ready", oPlan.ready);
				oCsv.setProperty("/summary", oI18n.getText("csvSummary", [oPlan.ready, oPlan.errors]));
				oCsv.setProperty("/summaryType", oPlan.errors ? "Warning" : "Success");
				oCsv.setProperty("/busy", false);
			}).catch(function (e) {
				oCsv.setProperty("/busy", false);
				that._showError(e);
			});
		},

		/** Hazır satırlar sırayla yüklenir; mükerrer isabet satırı atlar (soru sorulmaz). */
		onCsvImport: function () {
			var oCsv = this._oCsv, oI18n = this._bundle("i18n"), that = this;
			var bDraft = !!oCsv.getProperty("/draft"), sFolder = this._oForm.getProperty("/folderId");
			var aRows = oCsv.getProperty("/rows");
			var oDeps = { service: this._oService, askDuplicate: function () { return Promise.resolve({ proceed: false, reason: "" }); } };
			var n = { ok: 0, skipped: 0 };
			oCsv.setProperty("/busy", true);
			return aRows.reduce(function (p, oRow, i) {
				if (oRow.status !== "ok") {
					return p;
				}
				return p.then(function () {
					return UploadFlow.uploadOne(oRow.file, {
						docType: oRow.docType, title: oRow.title, orgId: oRow.orgId, folderId: sFolder, index: oRow.index,
						dupJson: JSON.stringify(oRow.index.map(function (o) { return { field: o.Fieldname, value: o.ValueC }; })),
						confLevel: oRow.conf, draft: bDraft
					}, oDeps).then(function (oResult) {
						var bSkip = !!oResult.skipped;
						n[bSkip ? "skipped" : "ok"]++;
						oCsv.setProperty("/rows/" + i + "/status", bSkip ? "skipped" : "done");
						oCsv.setProperty("/rows/" + i + "/statusText", oI18n.getText(bSkip ? "csvSkipped" : "csvCreated"));
						oCsv.setProperty("/rows/" + i + "/state", bSkip ? "Warning" : "Success");
					}, function (e) {
						oCsv.setProperty("/rows/" + i + "/status", "error");
						oCsv.setProperty("/rows/" + i + "/statusText", (e && e.message) || String(e));
						oCsv.setProperty("/rows/" + i + "/state", "Error");
					});
				});
			}, Promise.resolve()).then(function () {
				var iErr = oCsv.getProperty("/rows").filter(function (r) { return r.status === "error"; }).length;
				var sDone = oI18n.getText("csvDone", [n.ok, n.skipped, iErr]);
				oCsv.setProperty("/busy", false);
				oCsv.setProperty("/done", true);
				oCsv.setProperty("/summary", sDone);
				oCsv.setProperty("/summaryType", iErr ? "Warning" : "Success");
				MessageToast.show(sDone);
			});
		},

		_markMissing: function (aMissing) {
			this.byId("indexForm").getContent().forEach(function (oControl) {
				var sField = oControl.data && oControl.data("field");
				if (sField && oControl.setValueState) {
					oControl.setValueState(aMissing.indexOf(sField) >= 0 ? "Error" : "None");
				}
			});
		},

		/** Belge sayfası bağlantısı (ana uygulamada kabuğun içinde kalır). */
		docHref: function (sDocId) {
			return sDocId ? AppNav.documentHref(sDocId) : "";
		},

		statusText: function (sStatus) {
			var oI18n = this._bundle("i18n");
			return oI18n.getText({ ok: "stOk", error: "stError", skipped: "stSkipped" }[sStatus] || "stError");
		},

		statusState: function (sStatus) {
			return { ok: "Success", error: "Error", skipped: "Warning" }[sStatus] || "None";
		},

		_bundle: function (sModel) {
			return this.getOwnerComponent().getModel(sModel).getResourceBundle();
		},

		_showError: function (oError) {
			this._oForm.setProperty("/busy", false);
			MessageBox.error((oError && oError.message) || String(oError));
		}
	});
});
