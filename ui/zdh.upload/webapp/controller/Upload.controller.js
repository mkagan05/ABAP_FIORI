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
	"zdh/lib/AppNav"
], function (Controller, JSONModel, Filter, FilterOperator, Input, Label, Select, DatePicker, Item, MessageBox,
	MessageToast, IndexForm, DocService, DupDialog, UploadFlow, UploadRunner, AppNav) {
	"use strict";

	var ACTIVE_ONLY = new Filter("IsActiveEntity", FilterOperator.EQ, true);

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
				folderId: this.getOwnerComponent().getStartupFolder(), fields: [], values: {}, results: [],
				// ZCL_DH_CONFIG varsayılanları; Config satırları gelince üzerine yazılır
				maxMb: 100, extensions: "pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg"
			});
			this.getView().setModel(this._oForm, "form");
			this._oService = new DocService(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/mainService/uri"));
			this._loadCatalog();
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
			Promise.all([
				// Yönetim nesneleri draftlı: yalnız etkin örnekler (açık taslaklar değil).
				rows(oModel, "/DocType", [new Filter("Active", FilterOperator.EQ, true), ACTIVE_ONLY]),
				rows(oModel, "/DocTypeName"),
				rows(oModel, "/OrgName"),
				rows(oModel, "/FolderName"),
				rows(oModel, "/Config", [ACTIVE_ONLY])
			]).then(function (a) {
				var mNames = {};
				a[1].forEach(function (o) {
					mNames[o.Doctype] = o.Text;
				});
				oForm.setProperty("/docTypes", a[0].map(function (o) {
					return { key: o.Doctype, text: mNames[o.Doctype] || o.Doctype };
				}));
				oForm.setProperty("/orgs", a[2].map(fnKeyText("OrgId")));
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
			var oModel = this._odata();
			var oByType = new Filter("Doctype", FilterOperator.EQ, sType);
			var that = this;
			this._oForm.setProperty("/values", {});
			this._oForm.setProperty("/fields", []);
			if (!sType) {
				this._renderIndexForm();
				return;
			}
			Promise.all([rows(oModel, "/DocTypeField", [oByType, ACTIVE_ONLY]), rows(oModel, "/FieldName", [oByType])]).then(function (a) {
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
					that._oForm.setProperty("/fields", IndexForm.build(aFields, mLists));
					that._renderIndexForm();
				});
			}).catch(this._showError.bind(this));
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
					oControl = new DatePicker({ value: "{" + sPath + "}", valueFormat: "yyyy-MM-dd" });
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

		onUpload: function () {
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
			this._markMissing(aMissing);
			if (aMissing.length) {
				MessageBox.error(oDh.getText("msg.requiredMissing"));
				return;
			}
			var oForm = {
				docType: oData.docType,
				title: aFiles.length === 1 ? oData.title.trim() : "",
				orgId: oData.orgId,
				folderId: oData.folderId,
				index: IndexForm.toIndex(oData.fields, oData.values),
				dupJson: IndexForm.toDupJson(oData.fields, oData.values)
			};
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
			UploadRunner.run(aFiles, function (oFile) {
				return UploadFlow.uploadOne(oFile, oForm, oDeps);
			}).then(function (aResults) {
				this._oForm.setProperty("/busy", false);
				this._oForm.setProperty("/results", aResults);
				var iOk = aResults.filter(function (o) {
					return o.status === "ok";
				}).length;
				MessageToast.show(oDh.getText("msg.uploadDone", [iOk]));
				if (iOk === aResults.length) {
					this.byId("uploader").reset();
				}
			}.bind(this));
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
