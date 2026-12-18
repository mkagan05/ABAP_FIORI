sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"zdh/lib/ODataHttp",
	"./FlowsModel"
], function (Controller, JSONModel, DateFormat, MessageToast, MessageBox, ODataHttp, FlowsModel) {
	"use strict";

	var STAMP = DateFormat.getDateTimeInstance({ style: "short" });
	// Sekme → küme, anahtar alanı, model yolu, yeni kayıt yolu.
	var LISTS = {
		funcs: { set: "WfFunc", key: "FuncName", rows: "/funcs", form: "/newFunc" },
		actions: { set: "WfAction", key: "ClassName", rows: "/actions", form: "/newAction" }
	};

	/**
	 * Akış izin listeleri: SAP fonksiyonları (ZC_DH_WfFunc) ve kod sınıfları (ZC_DH_WfAction); ekle, etkin/pasif, sil.
	 * Menüde yalnız yöneticiye görünür; yazmaları arka uç da yalnız yöneticiye verir. Anahtar büyük harf, boşluksuz.
	 */
	return Controller.extend("zdh.main.screens.flows.FlowFuncs", {
		onInit: function () {
			this._oState = new JSONModel({
				busy: false, tab: "funcs", funcs: [], actions: [],
				newFunc: { name: "", descr: "", err: "None" }, newAction: { name: "", descr: "", err: "None" }
			});
			this.getView().setModel(this._oState, "ff");
			this.getOwnerComponent().getRouter().getRoute("flowfuncs").attachPatternMatched(this._load, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_http: function () {
			if (!this._oHttp) {
				this._oHttp = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/wfService/uri"));
			}
			return this._oHttp;
		},

		_path: function (oList, sName) {
			return oList.set + "(" + ODataHttp.literal(sName) + ")";
		},

		_load: function () {
			var that = this, oState = this._oState;
			oState.setProperty("/busy", true);
			return Promise.all(Object.keys(LISTS).map(function (sTab) {
				var oList = LISTS[sTab];
				return that._http().get(oList.set + "?$orderby=" + oList.key + "&$top=1000").then(function (o) {
					oState.setProperty(oList.rows, (o.value || []).map(function (r) {
						var sAt = r.ChangedAt ? STAMP.format(new Date(r.ChangedAt)) : "";
						return Object.assign({}, r, { name: r[oList.key], changed: [sAt, r.ChangedBy].filter(Boolean).join(" · ") });
					}));
				});
			})).then(function () {
				oState.setProperty("/busy", false);
			}, this._fail.bind(this));
		},

		_fail: function (oError) {
			this._oState.setProperty("/busy", false);
			MessageBox.error((oError && oError.message) || String(oError));
		},

		_listOf: function (oEvent) {
			return LISTS[oEvent.getSource().data("list")];
		},

		/** Ad büyük harfe çevrilip boşlukları atılarak gönderilir: arka uç başka biçimi reddeder. */
		onAdd: function (oEvent) {
			var that = this, oState = this._oState, oList = this._listOf(oEvent);
			var oForm = oState.getProperty(oList.form), sName = FlowsModel.allowName(oForm.name), oBody = { Active: true };
			if (!sName) {
				oState.setProperty(oList.form + "/err", "Error");
				return Promise.resolve();
			}
			oBody[oList.key] = sName;
			oBody.Descr = String(oForm.descr || "").trim();
			oState.setProperty("/busy", true);
			return this._http().post(oList.set, oBody).then(function () {
				oState.setProperty(oList.form, { name: "", descr: "", err: "None" });
				MessageToast.show(that._text("ffAdded", [sName]));
				return that._load();
			}, this._fail.bind(this));
		},

		onNameChange: function (oEvent) {
			this._oState.setProperty(this._listOf(oEvent).form + "/err", "None");
		},

		onActive: function (oEvent) {
			var that = this, oList = this._listOf(oEvent), oCtx = oEvent.getSource().getBindingContext("ff");
			var oRow = oCtx.getObject(), bState = !!oEvent.getParameter("state");
			return this._http().patch(this._path(oList, oRow.name), { Active: bState }, ODataHttp.etag(oRow)).then(function () {
				MessageToast.show(that._text("ffSaved", [oRow.name]));
				return that._load();
			}, function (oError) {
				that._oState.setProperty(oCtx.getPath() + "/Active", !bState);
				that._fail(oError);
			});
		},

		onDelete: function (oEvent) {
			var that = this, oList = this._listOf(oEvent), oRow = oEvent.getSource().getBindingContext("ff").getObject();
			MessageBox.confirm(this._text("ffDeleteQ", [oRow.name]), {
				actions: [MessageBox.Action.DELETE, MessageBox.Action.CANCEL],
				emphasizedAction: MessageBox.Action.DELETE,
				onClose: function (sAction) {
					if (sAction !== MessageBox.Action.DELETE) {
						return;
					}
					that._oState.setProperty("/busy", true);
					that._http().del(that._path(oList, oRow.name), ODataHttp.etag(oRow)).then(function () {
						MessageToast.show(that._text("ffDeleted", [oRow.name]));
						return that._load();
					}, that._fail.bind(that));
				}
			});
		}
	});
});
