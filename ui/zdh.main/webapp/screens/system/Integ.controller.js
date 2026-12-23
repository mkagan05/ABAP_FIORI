sap.ui.define([
	"./SysBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"sap/m/MessageBox"
], function (SysBase, JSONModel, MessageToast, MessageBox) {
	"use strict";

	var ICONS = { ALINK: "chain-link", CS: "it-host", HR: "org-chart", SSO: "shield", MAIL: "email", ESIGN: "validate",
		OCR: "inspection", API: "syntax", SCAN: "bar-code" };
	var LOG_ROWS = 20;

	/**
	 * Entegrasyonlar (prototip "integ"): ZDH_INT_CFG kartları (ad ve açıklama koda göre i18n), bağlantı testi
	 * (IntCfg.test → ZCL_DH_INT_TEST), yapılandırma penceresi (SM59 hedefi, ayarlar, durum) ve son çağrılar
	 * (ZDH_INT_LOG, en yeni önce).
	 */
	return SysBase.extend("zdh.main.screens.system.Integ", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, cards: [], log: [], cfg: {} });
			this.getView().setModel(this._oState, "sys");
			this._route("integ", this._load);
		},

		_name: function (sCode) {
			var sKey = "int_" + sCode, s = this._text(sKey);
			return s === sKey ? sCode : s;
		},

		_load: function () {
			var that = this;
			this._oState.setProperty("/busy", true);
			return Promise.all([
				this._all("IntCfg?$orderby=Sort"),
				this._all("IntLog?$orderby=" + encodeURIComponent("Ts desc") + "&$top=" + LOG_ROWS),
				this._all("Server?$select=ServerId").catch(function () { return null; }),
				this._all("Repo?$select=RepoId&$filter=" + encodeURIComponent("IsActiveEntity eq true")).catch(function () {
					return null;
				})
			]).then(function (a) {
				that._oState.setProperty("/cards", a[0].map(function (o) {
					var sDescr = o.Code === "CS" && a[2] && a[3] ? that._text("intCsDescr", [a[2].length, a[3].length]) :
						that._text("intD_" + o.Code);
					return Object.assign({}, o, {
						name: that._name(o.Code), descr: sDescr === "intD_" + o.Code ? "" : sDescr,
						icon: "sap-icon://" + (ICONS[o.Code] || "connected"),
						statusText: that._text("intStatus_" + (o.Status === "P" ? "P" : "C")),
						state: o.Status === "P" ? "Information" : "Success", testing: false
					});
				}));
				that._setLog(a[1]);
				that._oState.setProperty("/busy", false);
			}).catch(this._fail.bind(this));
		},

		_setLog: function (aRows) {
			var that = this, sToday = new Date().toDateString();
			this._oState.setProperty("/log", aRows.map(function (o) {
				return Object.assign({}, o, {
					time: new Date(o.Ts).toDateString() === sToday ? that._time(o.Ts) : that._dateTime(o.Ts),
					name: that._name(o.Code), ms: that._text("sysMs", [that._int(o.Ms)]),
					resultText: that._text(o.Outcome === "E" ? "intResult_E" : "intResult_S"),
					resultState: o.Outcome === "E" ? "Error" : "Success"
				});
			}));
		},

		_reloadLog: function () {
			var that = this;
			return this._all("IntLog?$orderby=" + encodeURIComponent("Ts desc") + "&$top=" + LOG_ROWS).then(function (a) {
				that._setLog(a);
			}, function () { /* günlük okunamazsa eski liste kalır */ });
		},

		/** Sonuç iletisi: P → sağlayıcı bekleniyor, S → başarılı, E → hata koduna göre metin. */
		_resultText: function (o, sDest) {
			var sMsg = String(o.Message || "");
			if (o.Outcome === "P") { return this._text("intProvider"); }
			if (o.Outcome !== "E") { return this._text("intTestOk"); }
			var sKey = "intErr_" + sMsg, s = this._text(sKey, [sDest || ""]);
			return s === sKey ? this._text("intErr", [sMsg]) : s;
		},

		onTest: function (oEvent) {
			var that = this, oCtx = oEvent.getSource().getBindingContext("sys"), o = oCtx.getObject();
			this._oState.setProperty(oCtx.getPath() + "/testing", true);
			return this._http().post(this._entity("IntCfg", { Code: o.Code }) + "/" + this.NS + "test", {}).then(function (r) {
				that._oState.setProperty(oCtx.getPath() + "/testing", false);
				if (r.Outcome === "E") {
					MessageBox.error(that._resultText(r, o.Dest));
				} else {
					MessageToast.show(that._resultText(r, o.Dest));
				}
				return that._reloadLog();
			}).catch(function (oError) {
				that._oState.setProperty(oCtx.getPath() + "/testing", false);
				that._fail(oError);
			});
		},

		/** E-posta kutusundan içe aktarma kuralları (SO50 adresi → tür, birim, klasör): yönetim sayfası (M8). */
		onMailRules: function () {
			this.getOwnerComponent().navToAdminPath("MailRule");
		},

		onConfigure: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("sys").getObject();
			this._oState.setProperty("/cfg", { Code: o.Code, title: this._text("intCfgTitle", [o.name]), Dest: o.Dest || "",
				Settings: o.Settings || "", Status: o.Status === "P" ? "P" : "C" });
			return this._dialog("IntConfig").then(function (oDialog) { oDialog.open(); });
		},

		onConfigSave: function (oEvent) {
			var that = this, oDialog = oEvent.getSource().getParent(), c = this._oState.getProperty("/cfg");
			this._oState.setProperty("/saving", true);
			return this._http().patch(this._entity("IntCfg", { Code: c.Code }), {
				Dest: String(c.Dest || "").trim().toUpperCase(), Settings: c.Settings || "", Status: c.Status
			}).then(function () {
				that._oState.setProperty("/saving", false);
				oDialog.close();
				MessageToast.show(that._text("intCfgSaved"));
				return that._load();
			}).catch(this._fail.bind(this));
		}
	});
});
