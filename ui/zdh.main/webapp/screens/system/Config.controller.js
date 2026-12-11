sap.ui.define([
	"./SysBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"sap/m/MessageBox"
], function (SysBase, JSONModel, MessageToast, MessageBox) {
	"use strict";

	// Metin anahtarları ve satır yokken gösterilen değer (ZCL_DH_SETUP seed_system / ZCL_DH_CONFIG varsayılanları).
	var TEXT = { DEFAULT_LANG: "uz", TIMEZONE: "Asia/Tashkent", DATE_FORMAT: "GG.AA.YYYY", CURRENCY: "UZS",
		ALLOWED_EXTENSIONS: "pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg", DOC_NO_FORMAT: "DOC-{YYYY}-{NNNNNN}" };
	// Sayılar: [varsayılan, en az, en çok] (MAX_FILE_MB, TRASH_DAYS: ZCL_DH_CONFIG varsayılanı)
	var NUM = { MAX_FILE_MB: [100, 1, 2048], SHARE_DEFAULT_DAYS: [7, 1, 365], SESSION_MIN: [30, 5, 1440],
		RETENTION_YEARS: [10, 0, 100], TRASH_DAYS: [30, 1, 365] };
	// Onay kutuları: "X" / ""
	var FLAG = { VIRUS_SCAN: true, PDFA: false, WATERMARK: true, BULK_APPROVAL: true, DESTROY_APPROVAL: true };

	/**
	 * Ayarlar (prototip "config"): ZDH_CONFIG satırları dört grup kartında. Kaydet yalnız değişen anahtarları yazar:
	 * var olan satır taslakla (Edit → PATCH → Activate), olmayan yeni taslak olarak oluşturulup etkinleştirilir.
	 * Değişiklik Config BO'nun denetim kaydına düşer.
	 */
	return SysBase.extend("zdh.main.screens.system.Config", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, v: {}, b: {}, state: {} });
			this.getView().setModel(this._oState, "sys");
			this._mStored = {};
			this._route("config", this._load);
		},

		_load: function () {
			var that = this;
			this._oState.setProperty("/busy", true);
			return this._all("Config?$top=1000&$filter=" + encodeURIComponent("IsActiveEntity eq true")).then(function (aRows) {
				var m = {}, v = {}, b = {}, state = {};
				aRows.forEach(function (r) { m[r.ConfKey] = r.ConfValue === null || r.ConfValue === undefined ? "" : r.ConfValue; });
				that._mStored = m;
				Object.keys(TEXT).forEach(function (k) { v[k] = k in m ? m[k] : TEXT[k]; });
				Object.keys(NUM).forEach(function (k) {
					v[k] = k in m ? m[k] : String(NUM[k][0]);
					state[k] = "None";
				});
				Object.keys(FLAG).forEach(function (k) { b[k] = k in m ? m[k] === "X" : FLAG[k]; });
				that._oState.setData({ busy: false, saving: false, v: v, b: b, state: state });
			}).catch(this._fail.bind(this));
		},

		/** @returns {object} kaydedilecek değerler (anahtar → metin) ya da geçersiz sayı varsa null */
		_values: function () {
			var that = this, v = this._oState.getProperty("/v"), b = this._oState.getProperty("/b"), out = {}, aBad = [];
			Object.keys(TEXT).forEach(function (k) { out[k] = String(v[k] || "").trim(); });
			Object.keys(NUM).forEach(function (k) {
				var s = String(v[k] === undefined || v[k] === null ? "" : v[k]).trim(), n = Number(s);
				var bOk = /^\d+$/.test(s) && n >= NUM[k][1] && n <= NUM[k][2];
				that._oState.setProperty("/state/" + k, bOk ? "None" : "Error");
				if (bOk) { out[k] = String(n); } else { aBad.push(s || "—"); }
			});
			Object.keys(FLAG).forEach(function (k) { out[k] = b[k] ? "X" : ""; });
			if (aBad.length) {
				MessageBox.error(this._text("cfInvalid", [aBad.join(", ")]));
				return null;
			}
			return out;
		},

		_saveKey: function (sKey, sValue) {
			var oHttp = this._http();
			if (sKey in this._mStored) {
				return oHttp.draftSave(this._entity("Config", { ConfKey: sKey, IsActiveEntity: true }), function (sDraft) {
					return oHttp.patch(sDraft, { ConfValue: sValue });
				});
			}
			var sDraft = this._entity("Config", { ConfKey: sKey, IsActiveEntity: false });
			return oHttp.post("Config", { ConfKey: sKey, ConfValue: sValue }).then(function () {
				return oHttp.draftActivate(sDraft).catch(function (oError) {
					return oHttp.draftDiscard(sDraft).catch(function () { return null; }).then(function () { throw oError; });
				});
			});
		},

		onSave: function () {
			var that = this, m = this._values();
			if (!m) { return undefined; }
			var aChanged = Object.keys(m).filter(function (k) { return that._mStored[k] !== m[k]; });
			this._oState.setProperty("/saving", true);
			return aChanged.reduce(function (p, k) {
				return p.then(function () { return that._saveKey(k, m[k]); });
			}, Promise.resolve()).then(function () {
				MessageToast.show(that._text("cfSaved"));
				return that._load();
			}).catch(function (oError) {
				that._fail(oError);
				return that._load();
			});
		}
	});
});
