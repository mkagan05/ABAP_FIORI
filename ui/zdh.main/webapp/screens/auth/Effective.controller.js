sap.ui.define([
	"./AuthBase",
	"sap/ui/model/json/JSONModel",
	"./AuthModel"
], function (AuthBase, JSONModel, AuthModel) {
	"use strict";

	var STEP_ICON = { P: ["sap-icon://accept", "#107e3e"], F: ["sap-icon://decline", "#bb0000"], N: ["sap-icon://less", "#6a6d70"] };

	function lit(s) {
		return "'" + String(s).replace(/'/g, "''") + "'";
	}

	/**
	 * Yetki analizi (prototip "effective"): kişi seçimi, tür × 9 eylem matrisi (ZUI_DH_MAIN EffAuth), hücre açıklaması ve
	 * değerlendirme sırası (AuthStep, ZCL_DH_AUTH explain), belge ile test (AuthStep DocNo + RD).
	 */
	return AuthBase.extend("zdh.main.screens.auth.Effective", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, user: "", org: "", userOpts: [], rows: [], docNo: "", testing: false,
				test: {}, cell: { title: "" }, steps: [] });
			this.getView().setModel(this._oState, "au");
			this.getOwnerComponent().getRouter().getRoute("effective").attachPatternMatched(this._onRoute, this);
		},

		_onRoute: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			var that = this;
			this._oState.setProperty("/busy", true);
			return this._loadCore().then(function (oCore) {
				that._oCore = oCore;
				return that._http().get("DocTypeName?$top=1000").then(function (o) { return o.value || []; });
			}).then(function (aTypes) {
				that._aTypes = aTypes.slice().sort(function (x, y) { return String(x.Doctype).localeCompare(String(y.Doctype)); });
				var aUsers = that._oCore.users.slice().sort(function (x, y) {
					return String(x.Name || x.Uname).localeCompare(String(y.Name || y.Uname));
				});
				that._oState.setProperty("/userOpts", aUsers.map(function (u) {
					return { key: u.Uname, text: (u.Name || u.Uname) + " (" + u.Uname + ")" };
				}));
				var sUser = oQuery.user ? String(oQuery.user).toUpperCase() : that._oState.getProperty("/user") ||
					(aUsers[0] && aUsers[0].Uname) || "";
				return that._show(sUser);
			}).then(function () {
				// Belge detayından "Yetki analizinde aç" (M7d Ruling 14): belge test kutusuna yazılır, test çalışır.
				if (oQuery.doc) {
					that._oState.setProperty("/docNo", String(oQuery.doc));
					return that.onTest();
				}
			}).catch(this._fail.bind(this));
		},

		onUserChange: function () {
			return this._show(this._oState.getProperty("/user")).catch(this._fail.bind(this));
		},

		_resetSteps: function () {
			var fnText = this._text.bind(this);
			this._oState.setProperty("/steps", [1, 2, 3, 4, 5, 6, 7].map(function (n) {
				return { title: n + ". " + fnText("efOrder" + n), detail: "", icon: "sap-icon://circle-task", color: "#6a6d70" };
			}));
		},

		_show: function (sUser) {
			var that = this, oCore = this._oCore;
			var oUser = oCore.users.filter(function (u) { return u.Uname === sUser; })[0] || {};
			this._oState.setProperty("/user", sUser);
			this._oState.setProperty("/org", oUser.OrgId ? AuthModel.path(oCore.mOrg, oUser.OrgId) : this._text("authNoHome"));
			this._oState.setProperty("/cell", { title: "" });
			this._oState.setProperty("/test", {});
			this._resetSteps();
			if (!sUser) {
				this._oState.setProperty("/rows", []);
				this._oState.setProperty("/busy", false);
				return Promise.resolve();
			}
			this._oState.setProperty("/busy", true);
			return this._http().get("EffAuth?$filter=" + encodeURIComponent("Uname eq " + lit(sUser)) + "&$top=5000")
				.then(function (o) {
					that._aEff = o.value || [];
					that._oState.setProperty("/rows", that._aTypes.map(function (t) {
						var oRow = { Doctype: t.Doctype, text: t.Text || t.Doctype };
						var aScopes = [];
						AuthModel.ACTIONS.forEach(function (p) {
							oRow[p[1]] = AuthModel.cell(that._aEff, t.Doctype, p[1]);
							that._sources(t.Doctype, p[1]).forEach(function (s) {
								if (aScopes.indexOf(s.scope) < 0) { aScopes.push(s.scope); }
							});
						});
						oRow.scope = aScopes.join(" · ");
						return oRow;
					}));
					that._oState.setProperty("/busy", false);
				});
		},

		/** @returns {{role: string, scope: string, text: string}[]} hücreye izin veren atamalar ("rol:kapsam:birim;…") */
		_sources: function (sDoctype, sAction) {
			var oCore = this._oCore, fnText = this._text.bind(this);
			var oEff = (this._aEff || []).filter(function (r) { return r.Doctype === sDoctype && r.Action === sAction; })[0];
			var oUser = oCore.users.filter(function (u) { return u.Uname === this._oState.getProperty("/user"); }, this)[0];
			return String(oEff && oEff.Sources || "").split(";").filter(Boolean).map(function (s) {
				var a = s.split(":");
				var sRole = oCore.mRole[a[0]] ? oCore.mRole[a[0]].Text : a[0];
				var sScope = AuthModel.scopeText({ Scope: a[1], OrgId: a[2] }, oUser, oCore.mOrg, fnText);
				return { role: sRole, scope: sScope, text: fnText("efSource", [sRole, sScope]) };
			});
		},

		onCell: function (oEvent) {
			var oButton = oEvent.getSource();
			var sAction = oButton.data("action");
			var oRow = oButton.getBindingContext("au").getObject();
			var fnText = this._text.bind(this);
			var oEff = (this._aEff || []).filter(function (r) { return r.Doctype === oRow.Doctype && r.Action === sAction; })[0] || {};
			var aSources = this._sources(oRow.Doctype, sAction);
			var oCell = { action: sAction, title: oRow.text + " · " + fnText("act_" + sAction), sources: aSources,
				stepsFor: fnText("efStepsFor", [oRow.text, fnText("act_" + sAction)]) };
			if (oEff.Allowed) {
				Object.assign(oCell, { verdict: fnText("efAllowed"), state: "Success", text: "" });
			} else if (oEff.Locked && aSources.length) {
				Object.assign(oCell, { verdict: fnText("efDenied"), state: "Error", text: fnText("efLockedText") });
			} else {
				Object.assign(oCell, { verdict: fnText("efNoPerm"), state: "Warning", text: fnText("efNoPermText") });
			}
			this._oState.setProperty("/cell", oCell);
			return this._explain("Doctype eq " + lit(oRow.Doctype) + " and Action eq " + lit(sAction))
				.catch(this._fail.bind(this));
		},

		/** AuthStep okur, değerlendirme sırası kartını doldurur. @returns {Promise<object[]>} adımlar */
		_explain: function (sFilter) {
			var that = this, fnText = this._text.bind(this);
			var sUser = this._oState.getProperty("/user");
			return this._http().get("AuthStep?$filter=" + encodeURIComponent("Uname eq " + lit(sUser) + " and " + sFilter))
				.then(function (o) {
					var aSteps = (o.value || []).slice().sort(function (x, y) { return x.StepNo - y.StepNo; });
					if (aSteps.length) {
						that._oState.setProperty("/steps", aSteps.map(function (s) {
							var a = STEP_ICON[s.Outcome] || STEP_ICON.N;
							return { title: s.StepNo + ". " + AuthModel.stepTitle(s.StepNo, fnText), detail: AuthModel.stepText(s, fnText),
								icon: a[0], color: a[1] };
						}));
					}
					return aSteps;
				});
		},

		onTest: function () {
			var that = this, fnText = this._text.bind(this);
			var sDoc = String(this._oState.getProperty("/docNo") || "").trim();
			if (!sDoc) { return Promise.resolve(); }
			this._oState.setProperty("/testing", true);
			this._oState.setProperty("/cell", { title: "" });
			return this._explain("DocNo eq " + lit(sDoc) + " and Action eq 'RD'").then(function (aSteps) {
				that._oState.setProperty("/testing", false);
				if (!aSteps.length) {
					that._resetSteps();
					that._oState.setProperty("/test", { shown: true, verdict: "", text: fnText("efNotFound") });
					return;
				}
				var o = aSteps[0];
				var bOk = o.Verdict === "P";
				that._oState.setProperty("/cell/stepsFor", fnText("efStepsFor", [o.DocTitle || sDoc, fnText("act_RD")]));
				var sPath = o.OrgId ? AuthModel.path(that._oCore.mOrg, o.OrgId) : "";
				that._oState.setProperty("/test", { shown: true, verdict: fnText(bOk ? "efCanView" : "efCannotView"),
					state: bOk ? "Success" : "Error", text: [o.DocTitle || sDoc, sPath].filter(Boolean).join(" · ") });
			}).catch(function (e) {
				that._oState.setProperty("/testing", false);
				that._fail(e);
			});
		}
	});
});
