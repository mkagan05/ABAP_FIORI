sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/core/format/DateFormat",
	"sap/ui/core/format/NumberFormat",
	"sap/m/MessageBox",
	"zdh/lib/ODataHttp"
], function (Controller, Fragment, DateFormat, NumberFormat, MessageBox, ODataHttp) {
	"use strict";

	var DATE = DateFormat.getDateInstance({ style: "medium" }),
		DATETIME = DateFormat.getDateTimeInstance({ style: "medium" }),
		TIME = DateFormat.getTimeInstance({ pattern: "HH:mm:ss" }),
		INT = NumberFormat.getIntegerInstance({ groupingEnabled: true }),
		DEC1 = NumberFormat.getFloatInstance({ minFractionDigits: 1, maxFractionDigits: 1 });

	/**
	 * Sistem ekranlarının (Entegrasyonlar, Depolar ve sunucular, Denetim günlüğü, Çöp kutusu, Ayarlar) ortak
	 * denetleyicisi: ZUI_DH_MAIN'e ODataHttp erişimi, biçimler, pencere yükleme ve hata gösterimi.
	 * Alt sınıf onInit'te this._oState (JSONModel "sys") kurar ve _route(sName, fnLoad) çağırır.
	 */
	return Controller.extend("zdh.main.screens.system.SysBase", {
		NS: "com.sap.gateway.srvd.zui_dh_main.v0001.",

		_route: function (sName, fnLoad) {
			this.getOwnerComponent().getRouter().getRoute(sName).attachPatternMatched(fnLoad, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_http: function () {
			if (!this._oHttp) {
				this._oHttp = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/mainService/uri"));
			}
			return this._oHttp;
		},

		/** @returns {Promise<object[]>} kümenin satırları (value) */
		_all: function (sPath) {
			return this._http().get(sPath).then(function (o) { return o.value || []; });
		},

		_fail: function (oError) {
			this._oState.setProperty("/busy", false);
			this._oState.setProperty("/saving", false);
			MessageBox.error((oError && oError.message) || String(oError));
		},

		_isAdmin: function () {
			return !!this.getOwnerComponent().getModel("view").getProperty("/admin");
		},

		_date: function (s) {
			return s ? DATE.format(new Date(String(s).slice(0, 10) + "T00:00:00")) : "";
		},
		_dateOfTs: function (s) {
			return s ? DATE.format(new Date(s)) : "";
		},
		_dateTime: function (s) {
			return s ? DATETIME.format(new Date(s)) : "";
		},
		_time: function (s) {
			return s ? TIME.format(new Date(s)) : "";
		},
		_int: function (n) {
			return INT.format(Number(n || 0));
		},
		_dec1: function (n) {
			return DEC1.format(Number(n || 0));
		},

		/** @returns {string} literal anahtarlı varlık yolu: Set('a') ya da Set(K1='a',K2=true) */
		_entity: function (sSet, mKeys) {
			var aKeys = Object.keys(mKeys);
			function lit(v) {
				return typeof v === "boolean" || /^[0-9a-f]{8}-[0-9a-f]{4}-/i.test(v) ? String(v) :
					"'" + String(v).replace(/'/g, "''") + "'";
			}
			return sSet + "(" + (aKeys.length === 1 ? lit(mKeys[aKeys[0]]) : aKeys.map(function (k) {
				return k + "=" + lit(mKeys[k]);
			}).join(",")) + ")";
		},

		_dialog: function (sName) {
			this._mDialogs = this._mDialogs || {};
			if (!this._mDialogs[sName]) {
				this._mDialogs[sName] = Fragment.load({ id: this.getView().getId(), name: "zdh.main.screens.system." + sName,
					controller: this }).then(function (oDialog) {
					this.getView().addDependent(oDialog);
					return oDialog;
				}.bind(this));
			}
			return this._mDialogs[sName];
		},

		onDialogCancel: function (oEvent) {
			oEvent.getSource().getParent().close();
		}
	});
});
