sap.ui.define([
	"./SysBase",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"zdh/lib/chartOptions",
	"zdh/lib/echartsTheme",
	"./SysModel"
], function (SysBase, JSONModel, DateFormat, MessageToast, MessageBox, chartOptions, echartsTheme, SysModel) {
	"use strict";

	var MONTH = DateFormat.getDateInstance({ pattern: "MMM yy" });
	var C = echartsTheme.colors;

	/**
	 * Depolar ve sunucular (prototip "repos"): içerik sunucusu kartları (ZDH_SERVER; test → ZCL_DH_SERVER),
	 * depo tablosu (RepoStat), büyüme ve 6 ay tahmini (RepoMonth), son 30 günün okuma / yazma hataları (IntLog, CS).
	 * Depo tanımları OAC0'da; DocHub kayıtları (sunucu, güvenlik kipi) yönetim sayfasında düzenlenir.
	 */
	return SysBase.extend("zdh.main.screens.system.Repos", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, testing: false, servers: [], repos: [], charts: {}, sv: {} });
			this.getView().setModel(this._oState, "sys");
			this._route("repos", this._load);
		},

		_load: function () {
			var that = this, dToday = new Date();
			var sFrom = new Date(dToday.getFullYear(), dToday.getMonth(), dToday.getDate() - 29).toISOString();
			this._oState.setProperty("/busy", true);
			return Promise.all([
				this._all("Server?$orderby=ServerId"),
				this._all("RepoStat?$orderby=RepoId&$top=500"),
				this._all("DocType?$select=Doctype,RepoId&$top=5000&$filter=" + encodeURIComponent("IsActiveEntity eq true"))
					.catch(function () { return []; }),
				this._all("RepoMonth?$top=5000").catch(function () { return []; }),
				this._all("IntLog?$top=20000&$select=Ts,Code,Op,Outcome&$filter=" + encodeURIComponent(
					"Code eq 'CS' and Outcome eq 'E' and Ts ge " + sFrom)).catch(function () { return []; })
			]).then(function (a) {
				that._oState.setProperty("/servers", a[0].map(that._serverRow.bind(that, dToday)));
				that._oState.setProperty("/repos", that._repoRows(a[1], a[2]));
				that._oState.setProperty("/charts", {
					growth: that._growthChart(a[3], a[1], dToday),
					errors: that._errorChart(a[4], dToday)
				});
				that._oState.setProperty("/busy", false);
			}).catch(this._fail.bind(this));
		},

		_serverRow: function (dToday, o) {
			var oState = SysModel.serverState(o), nCert = SysModel.certWarn(o.CertTo, dToday);
			var sCert = o.CertTo ? this._date(o.CertTo) : this._text("rpNoCert");
			return Object.assign({}, o, {
				statusText: this._text(oState.text), state: oState.state,
				ms: o.LastMs || o.LastMs === 0 ? this._text("sysMs", [this._int(o.LastMs)]) : "—",
				cert: nCert === null ? sCert : sCert + " · " + this._text("sysDays", [nCert]),
				certState: nCert === null ? "None" : (nCert <= 0 ? "Error" : "Warning"), testing: false
			});
		},

		_repoRows: function (aStats, aTypes) {
			var that = this, mTypes = {};
			aTypes.forEach(function (t) {
				(mTypes[t.RepoId] = mTypes[t.RepoId] || []).push(t.Doctype);
			});
			return aStats.map(function (r) {
				var oState = SysModel.serverState({ Status: r.ServerStatus }), nGb = Number(r.Bytes || 0) / SysModel.GB;
				return Object.assign({}, r, {
					types: (mTypes[r.RepoId] || []).sort().join(", "), docs: that._int(r.Docs),
					size: (nGb >= 10 ? that._int(Math.round(nGb)) : that._dec1(nGb)) + " GB",
					growth: that._text("sysPct", [that._dec1(r.Growth)]),
					sec: r.SecMode ? that._text("rpSec_" + r.SecMode) : "",
					statusText: r.ServerStatus ? that._text(oState.text) : "", state: oState.state
				});
			});
		},

		/** Sunucu başına 12 ay gerçek + 6 ay tahmin (kesikli). Bugünkü toplam: sunucunun depolarının baytı. */
		_growthChart: function (aMonths, aStats, dToday) {
			var that = this, mBytes = {};
			aStats.forEach(function (r) {
				if (r.ServerId) { mBytes[r.ServerId] = (mBytes[r.ServerId] || 0) + Number(r.Bytes || 0); }
			});
			var aServers = Object.keys(mBytes).sort().filter(function (s) { return mBytes[s] > 0; }).map(function (s) {
				return { ServerId: s, Bytes: mBytes[s] };
			});
			var sThis = String(dToday.getFullYear()) + String(dToday.getMonth() + 1).padStart(2, "0");
			var o = SysModel.growthSeries(aMonths, aServers, sThis), aSeries = [];
			o.series.forEach(function (s) {
				aSeries.push({ name: s.name, data: s.real, smooth: false });
				aSeries.push({ name: that._text("rpForecast", [s.name]), data: s.forecast, dashed: true, smooth: false });
			});
			return chartOptions.line(o.months.map(function (m) {
				return MONTH.format(new Date(Number(m.slice(0, 4)), Number(m.slice(4, 6)) - 1, 1));
			}), aSeries, { unit: "GB" });
		},

		_errorChart: function (aLog, dToday) {
			var o = SysModel.errorSeries(aLog, dToday);
			return chartOptions.stackedBar(o.days, [
				{ name: this._text("rpRead"), data: o.read, color: C.warn },
				{ name: this._text("rpWrite"), data: o.write, color: C.bad }
			]);
		},

		onTestAll: function () {
			var that = this;
			this._oState.setProperty("/testing", true);
			return this._http().post("Server/" + this.NS + "testAll", {}).then(function (r) {
				that._oState.setProperty("/testing", false);
				MessageToast.show(that._text("rpTestAllDone", [r.Ok || 0, r.Warn || 0]));
				if (r.Fail) {
					MessageBox.warning(that._text("rpTestAllFail", [r.Fail]));
				}
				return that._load();
			}).catch(function (oError) {
				that._oState.setProperty("/testing", false);
				that._fail(oError);
			});
		},

		onTest: function (oEvent) {
			var that = this, oCtx = oEvent.getSource().getBindingContext("sys"), sId = oCtx.getProperty("ServerId");
			this._oState.setProperty(oCtx.getPath() + "/testing", true);
			return this._http().post(this._entity("Server", { ServerId: sId }) + "/" + this.NS + "test", {}).then(function (r) {
				if (r.Status === "F") {
					MessageBox.error(that._text("rpTestFail", [sId]));
				} else {
					MessageToast.show(that._text("rpTestOk", [that._int(r.LastMs)]));
				}
				return that._load();
			}).catch(function (oError) {
				that._oState.setProperty(oCtx.getPath() + "/testing", false);
				that._fail(oError);
			});
		},

		onCert: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("sys").getObject();
			MessageBox.information(this._text("rpCertInfo", [o.ServerId, o.CertTo ? this._date(o.CertTo) : this._text("rpNoCert")]),
				{ title: this._text("rpCertTitle") });
		},

		/** DocHub depo kayıtları (sunucu, güvenlik kipi) yönetim sayfasında. */
		onManage: function () {
			this.getOwnerComponent().navToAdminPath("Repo");
		},

		onAddServer: function () {
			this._oState.setProperty("/sv", { isNew: true, ServerId: "", Host: "", Dest: "", Descr: "", CertTo: "", idState: "None" });
			return this._dialog("ServerEdit").then(function (oDialog) { oDialog.open(); });
		},

		onEditServer: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("sys").getObject();
			this._oState.setProperty("/sv", { isNew: false, ServerId: o.ServerId, Host: o.Host || "", Dest: o.Dest || "",
				Descr: o.Descr || "", CertTo: o.CertTo || "", idState: "None" });
			return this._dialog("ServerEdit").then(function (oDialog) { oDialog.open(); });
		},

		onServerSave: function (oEvent) {
			var that = this, oDialog = oEvent.getSource().getParent(), v = this._oState.getProperty("/sv");
			var sId = String(v.ServerId || "").trim().toUpperCase();
			if (!sId) {
				this._oState.setProperty("/sv/idState", "Error");
				return undefined;
			}
			var oBody = { Host: String(v.Host || "").trim(), Dest: String(v.Dest || "").trim().toUpperCase(),
				Descr: v.Descr || "", CertTo: v.CertTo || null };
			this._oState.setProperty("/saving", true);
			var pSave = v.isNew ? this._http().post("Server", Object.assign({ ServerId: sId }, oBody)) :
				this._http().patch(this._entity("Server", { ServerId: sId }), oBody);
			return pSave.then(function () {
				that._oState.setProperty("/saving", false);
				oDialog.close();
				MessageToast.show(that._text("rpSvSaved"));
				return that._load();
			}).catch(this._fail.bind(this));
		}
	});
});
