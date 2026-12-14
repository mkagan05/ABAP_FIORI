sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageBox",
	"zdh/lib/ODataHttp",
	"./QualityModel"
], function (Controller, Fragment, DateFormat, MessageBox, ODataHttp, QualityModel) {
	"use strict";

	var DATE = DateFormat.getDateInstance({ style: "medium" });

	/**
	 * Kalite ekranlarının ortak denetleyicisi (qpanel, qdocs, qcr, qack): ZUI_DH_QM erişimi, i18n, pencere
	 * yükleme ve hata gösterimi. Alt sınıf onInit'te this._oState (JSONModel) kurar.
	 */
	return Controller.extend("zdh.main.screens.quality.QualityBase", {
		/** Bağlı eylem ad alanı. */
		NS: "com.sap.gateway.srvd.zui_dh_qm.v0001.",

		/** Durum tonu (QualityModel) → sap.ui.core.ValueState. */
		VALUE_STATE: { info: "Information", warn: "Warning", good: "Success", bad: "Error", neutral: "None" },

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_http: function () {
			if (!this._oHttp) {
				this._oHttp = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/qmService/uri"));
			}
			return this._oHttp;
		},

		_fail: function (oError) {
			this._oState.setProperty("/busy", false);
			this._oState.setProperty("/saving", false);
			MessageBox.error((oError && oError.message) || String(oError));
		},

		_date: function (s) {
			return s ? DATE.format(new Date(QualityModel.localDay(s) + "T00:00:00")) : "";
		},

		/** @returns {string} bugünün yerel tarihi (yyyy-MM-dd) */
		_today: function () {
			var o = new Date();
			return o.getFullYear() + "-" + String(o.getMonth() + 1).padStart(2, "0") + "-" + String(o.getDate()).padStart(2, "0");
		},

		/** Rota sorgusundaki kimlik: 32 onaltılık → tireli GUID. */
		_guid: function (s) {
			var v = String(s || "");
			return /^[0-9a-f]{32}$/i.test(v) ? [v.slice(0, 8), v.slice(8, 12), v.slice(12, 16), v.slice(16, 20), v.slice(20)].join("-")
				.toLowerCase() : v;
		},

		/** Rota sorgusu için kısa kimlik (tiresiz). */
		_short: function (sGuid) {
			return String(sGuid || "").replace(/-/g, "");
		},

		_dialog: function (sName) {
			this._mDialogs = this._mDialogs || {};
			if (!this._mDialogs[sName]) {
				this._mDialogs[sName] = Fragment.load({ id: this.getView().getId(), name: "zdh.main.screens.quality." + sName,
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
