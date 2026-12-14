sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageBox",
	"zdh/lib/ODataHttp",
	"zdh/main/model/EntityKey",
	"zdh/main/model/DraftCreate",
	"./AuthModel"
], function (Controller, Fragment, DateFormat, MessageBox, ODataHttp, EntityKey, DraftCreate, AuthModel) {
	"use strict";

	var DATE = DateFormat.getDateInstance({ style: "medium" });
	var ZERO = "00000000-0000-0000-0000-000000000000";
	var ACTIVE = "$filter=" + encodeURIComponent("IsActiveEntity eq true");

	/**
	 * Yetki ekranlarının (org, users, roles, effective) ortak denetleyicisi: ZUI_DH_MAIN'e ODataHttp erişimi,
	 * ortak veri (organizasyon, kişiler, atamalar, roller), pencere yükleme ve hata gösterimi.
	 * Alt sınıf onInit'te this._oState (JSONModel "au") kurar.
	 */
	return Controller.extend("zdh.main.screens.auth.AuthBase", {
		ZERO: ZERO,

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_http: function () {
			if (!this._oHttp) {
				this._oHttp = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/mainService/uri"));
			}
			return this._oHttp;
		},

		_fail: function (oError) {
			this._oState.setProperty("/busy", false);
			this._oState.setProperty("/saving", false);
			MessageBox.error((oError && oError.message) || String(oError));
		},

		_date: function (s) {
			return s ? DATE.format(new Date(String(s).slice(0, 10) + "T00:00:00")) : "";
		},

		/** @returns {string} bugünün yerel tarihi (yyyy-MM-dd) */
		_today: function () {
			var o = new Date();
			return o.getFullYear() + "-" + String(o.getMonth() + 1).padStart(2, "0") + "-" + String(o.getDate()).padStart(2, "0");
		},

		/** @returns {string} arayüz dili (iki harf, küçük; kabuğun "view>/language" değeri) */
		_lang: function () {
			return String(this.getOwnerComponent().getModel("view").getProperty("/language") || "en").slice(0, 2).toLowerCase();
		},

		/** Metin seçimi: arayüz dili, yoksa Türkçe, yoksa ilki. */
		_pickText: function (aTexts) {
			var sLang = this._lang();
			var a = aTexts || [];
			var o = a.filter(function (t) { return t.Lang === sLang; })[0] || a.filter(function (t) { return t.Lang === "tr"; })[0] ||
				a[0];
			return o ? o.Text : "";
		},

		/**
		 * Ortak veri: etkin organizasyon (metinleriyle), kişiler, rol atamaları, roller (adlarıyla), şirket adı/kodu.
		 * @returns {Promise<{orgs: object[], mOrg: object, users: object[], assigns: object[], roles: object[], mRole: object,
		 *   company: {name: string, code: string}}>}
		 */
		_loadCore: function () {
			var that = this, oHttp = this._http();
			function all(sPath) {
				return oHttp.get(sPath).then(function (o) { return o.value || []; });
			}
			return Promise.all([
				all("Org?" + ACTIVE + "&$expand=_OrgTx&$top=5000"),
				all("User?" + ACTIVE + "&$top=5000"),
				all("UserRole?" + ACTIVE + "&$top=20000"),
				all("Role?" + ACTIVE + "&$expand=_RoleTx&$top=1000"),
				all("Config?$filter=" + encodeURIComponent("IsActiveEntity eq true and startswith(ConfKey,'COMPANY_')")).catch(function () { return []; })
			]).then(function (a) {
				var aOrgs = a[0].map(function (o) {
					return Object.assign({}, o, { Text: that._pickText(o._OrgTx) || o.Code });
				});
				var aRoles = a[3].map(function (r) {
					return Object.assign({}, r, { Text: that._pickText(r._RoleTx) || r.Code });
				}).sort(function (x, y) { return String(x.Code).localeCompare(String(y.Code)); });
				var mRole = {};
				aRoles.forEach(function (r) { mRole[r.RoleId] = r; });
				var mCfg = {};
				a[4].forEach(function (c) { mCfg[c.ConfKey] = c.ConfValue; });
				return {
					orgs: aOrgs, mOrg: AuthModel.orgMap(aOrgs), users: a[1], assigns: a[2], roles: aRoles, mRole: mRole,
					company: { name: mCfg.COMPANY_NAME || that._text("orgKind_C"), code: mCfg.COMPANY_CODE || "" }
				};
			});
		},

		/** @returns {object[]} kişinin atamaları (rol adıyla) */
		_assignsOf: function (oCore, sUname) {
			return oCore.assigns.filter(function (r) { return r.Uname === sUname; });
		},

		/** @returns {string} kişinin rol adları ("A · B") */
		_roleNames: function (oCore, sUname) {
			var aSeen = [];
			this._assignsOf(oCore, sUname).forEach(function (r) {
				var sName = oCore.mRole[r.RoleId] ? oCore.mRole[r.RoleId].Text : r.RoleId;
				if (aSeen.indexOf(sName) < 0) { aSeen.push(sName); }
			});
			return aSeen.join(" · ");
		},

		/** @returns {string} kişinin adı (yoksa SAP kullanıcısı) */
		_userName: function (oCore, sUname) {
			var o = oCore.users.filter(function (u) { return u.Uname === sUname; })[0];
			return o && o.Name ? o.Name : sUname || "";
		},

		_entity: function (sSet, mKeys) {
			return EntityKey.path(sSet, mKeys);
		},

		/**
		 * Yeni kayıt: üst taslak → alt satırlar → etkinleştirme, ayrı isteklerle (derin oluşturma yok).
		 * @param {string} sSet varlık kümesi
		 * @param {object} oParent üst kaydın gövdesi
		 * @param {function(object):object} fnKeys taslak yanıtı → anahtar
		 * @param {Object<string,object[]>} mChildren gezinme adı → satırlar
		 * @returns {Promise<object>} etkinleşen kayıt
		 */
		_createActive: function (sSet, oParent, fnKeys, mChildren) {
			return DraftCreate.create(this._http(), sSet, oParent, fnKeys, mChildren);
		},

		_dialog: function (sName) {
			this._mDialogs = this._mDialogs || {};
			if (!this._mDialogs[sName]) {
				this._mDialogs[sName] = Fragment.load({ id: this.getView().getId(), name: (this._sFragNs || "zdh.main.screens.auth.") + sName,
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
