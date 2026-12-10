sap.ui.define([
	"./AuthBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"./AuthModel",
	"zdh/lib/ODataHttp"
], function (AuthBase, JSONModel, MessageToast, MessageBox, AuthModel, ODataHttp) {
	"use strict";

	// Yeni atamanın gizlilik üst sınırı: "İç" (2); rol ekranından değiştirilebilir.
	var DEFAULT_CONF = 2;

	function iso(oDate) {
		return oDate ? oDate.getFullYear() + "-" + String(oDate.getMonth() + 1).padStart(2, "0") + "-" +
			String(oDate.getDate()).padStart(2, "0") : null;
	}
	function initials(sName) {
		return String(sName || "").split(/\s+/).filter(Boolean).slice(0, 2).map(function (s) { return s[0]; }).join("")
			.toUpperCase();
	}

	/**
	 * Kullanıcılar (prototip "users"): süzgeç (istemcide), kişi tablosu, profil, rol atamaları (kapsam, geçerlilik),
	 * vekâlet (ZUI_DH_WF Subst), kilitle / kilidi aç (User.lock/unlock), etkin yetkiler bağlantısı.
	 */
	return AuthBase.extend("zdh.main.screens.auth.Users", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, rows: [], sel: {}, sectors: [], roleOpts: [], roleList: [],
				unitList: [], substUsers: [], filter: { q: "", sector: "", role: "", status: "" }, assign: {}, lock: {},
				subst: {} });
			this.getView().setModel(this._oState, "au");
			this._sSel = "";
			this.getOwnerComponent().getRouter().getRoute("users").attachPatternMatched(this._onRoute, this);
		},

		_wfHttp: function () {
			if (!this._oWfHttp) {
				this._oWfHttp = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/wfService/uri"));
			}
			return this._oWfHttp;
		},

		_onRoute: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			if (oQuery.u) { this._sSel = String(oQuery.u).toUpperCase(); }
			return this._load();
		},

		_load: function () {
			var that = this, fnText = this._text.bind(this);
			this._oState.setProperty("/busy", true);
			return this._loadCore().then(function (oCore) {
				that._oCore = oCore;
				var sAll = fnText("usAll");
				that._oState.setProperty("/sectors", [{ key: "", text: sAll }].concat(oCore.orgs.filter(function (o) {
					return o.Kind === "S";
				}).map(function (o) { return { key: o.OrgId, text: o.Text }; })));
				that._oState.setProperty("/roleOpts", [{ key: "", text: sAll }].concat(oCore.roles.map(function (r) {
					return { key: r.RoleId, text: r.Text };
				})));
				that._oState.setProperty("/roleList", oCore.roles.map(function (r) {
					return { RoleId: r.RoleId, label: r.Code + " · " + r.Text };
				}));
				that._oState.setProperty("/unitList", oCore.orgs.filter(function (o) { return o.Kind === "U"; }).map(function (o) {
					return { key: o.OrgId, text: AuthModel.path(oCore.mOrg, o.OrgId) };
				}).sort(function (a, b) { return a.text.localeCompare(b.text); }));
				that._oState.setProperty("/substUsers", oCore.users.map(function (u) {
					return { key: u.Uname, text: (u.Name || u.Uname) + " (" + u.Uname + ")" };
				}));
				that._oState.setProperty("/busy", false);
				that._applyFilter();
			}).catch(this._fail.bind(this));
		},

		/** Ana birimin sektörü (birim ise üstü, sektör ise kendisi). */
		_sectorOf: function (sOrgId) {
			var o = this._oCore.mOrg[sOrgId];
			if (!o) { return ""; }
			return o.Kind === "S" || !o.ParentId ? o.OrgId : o.ParentId;
		},

		_applyFilter: function () {
			var that = this, oCore = this._oCore, f = this._oState.getProperty("/filter");
			if (!oCore) { return; }
			var q = String(f.q || "").trim().toLowerCase();
			var aRows = oCore.users.filter(function (u) {
				if (q && (String(u.Name || "") + " " + u.Uname).toLowerCase().indexOf(q) < 0) { return false; }
				if (f.sector && that._sectorOf(u.OrgId) !== f.sector) { return false; }
				if (f.role && !oCore.assigns.some(function (r) { return r.Uname === u.Uname && r.RoleId === f.role; })) { return false; }
				if (f.status === "L" && !u.Locked) { return false; }
				return !(f.status === "A" && u.Locked);
			}).map(function (u) {
				return {
					Uname: u.Uname, Name: u.Name || u.Uname, path: AuthModel.path(oCore.mOrg, u.OrgId), roles: that._roleNames(oCore, u.Uname),
					lang: String(u.Lang || "").toUpperCase(), statusText: that._text(u.Locked ? "authStatusL" : "authStatusA"),
					state: u.Locked ? "Error" : "Success"
				};
			});
			this._oState.setProperty("/rows", aRows);
			var sSel = aRows.some(function (r) { return r.Uname === that._sSel; }) ? this._sSel : aRows[0] && aRows[0].Uname;
			this._select(sSel || "");
		},

		onFilter: function () {
			this._applyFilter();
		},

		onUserSelect: function (oEvent) {
			this._select(oEvent.getParameter("listItem").getBindingContext("au").getProperty("Uname"));
		},

		_select: function (sUname) {
			var that = this, oCore = this._oCore, fnText = this._text.bind(this);
			this._sSel = sUname;
			var oTable = this.byId("usTable");
			oTable.getItems().forEach(function (oItem) {
				oItem.setSelected(oItem.getBindingContext("au").getProperty("Uname") === sUname);
			});
			var u = oCore.users.filter(function (x) { return x.Uname === sUname; })[0];
			if (!u) {
				this._oState.setProperty("/sel", {});
				return;
			}
			var aAssigns = this._assignsOf(oCore, sUname).map(function (r) {
				var oRole = oCore.mRole[r.RoleId];
				return {
					Uname: r.Uname, RoleId: r.RoleId, OrgId: r.OrgId, Scope: r.Scope || "B",
					roleText: oRole ? oRole.Text : r.RoleId,
					scopeText: AuthModel.scopeText(r, u, oCore.mOrg, fnText),
					validity: r.ValidFrom || r.ValidTo ? that._date(r.ValidFrom) + " – " + that._date(r.ValidTo) : ""
				};
			});
			this._oState.setProperty("/sel", {
				Uname: u.Uname, Name: u.Name || u.Uname, Title: u.Title, Locked: !!u.Locked, LockReason: u.LockReason || "",
				initials: initials(u.Name || u.Uname), statusText: fnText(u.Locked ? "authStatusL" : "authStatusA"),
				state: u.Locked ? "Error" : "Success",
				facts: [
					{ label: fnText("usSapUser"), value: u.Uname },
					{ label: fnText("usOrg"), value: AuthModel.path(oCore.mOrg, u.OrgId) || fnText("authNoHome") },
					{ label: fnText("usLast"), value: this._date(u.LastLogon) },
					{ label: fnText("auColLang"), value: String(u.Lang || "").toUpperCase() }
				],
				assigns: aAssigns, substs: []
			});
			var oToday = new Date();
			this._oState.setProperty("/subst", { user: "", from: oToday, to: new Date(oToday.getTime() + 4 * 86400000) });
			this._loadSubst(sUname);
		},

		/** Kişinin vekâletleri (bugünden sonra biten). */
		_loadSubst: function (sUname) {
			var that = this, oCore = this._oCore;
			var sFilter = encodeURIComponent("Uname eq '" + sUname.replace(/'/g, "''") + "' and DateTo ge " + this._today());
			return this._wfHttp().get("Subst?$filter=" + sFilter + "&$orderby=DateFrom").then(function (o) {
				if (that._sSel !== sUname) { return; }
				that._oState.setProperty("/sel/substs", (o.value || []).map(function (s) {
					return { name: that._userName(oCore, s.Subst), range: that._date(s.DateFrom) + " – " + that._date(s.DateTo) };
				}));
			}, function () {
				that._oState.setProperty("/sel/substs", []);
			});
		},

		_assignPath: function (o, bActive) {
			return this._entity("UserRole", { Uname: o.Uname, RoleId: o.RoleId, OrgId: o.OrgId || this.ZERO,
				IsActiveEntity: bActive !== false });
		},

		/** Seçili kişiyi koruyarak yeniden oku. */
		_reload: function (sToast) {
			this._oState.setProperty("/saving", false);
			if (sToast) { MessageToast.show(sToast); }
			return this._load();
		},

		onAssign: function () {
			var oFirst = this._oState.getProperty("/roleList")[0];
			var sYear = String(new Date().getFullYear());
			this._oState.setProperty("/assign", { role: oFirst ? oFirst.RoleId : "", scope: "O", org: "", orgState: "None",
				from: this._today(), to: String(Number(sYear) + 1) + "-12-31" });
			return this._dialog("AssignRole").then(function (oDialog) { oDialog.open(); });
		},

		onAssignSave: function (oEvent) {
			var that = this, oDialog = oEvent.getSource().getParent(), oHttp = this._http();
			var a = this._oState.getProperty("/assign"), sUname = this._sSel;
			if (a.scope === "B" && !a.org) {
				this._oState.setProperty("/assign/orgState", "Error");
				MessageToast.show(this._text("usUnitNeeded"));
				return undefined;
			}
			var oBody = { Uname: sUname, RoleId: a.role, OrgId: a.scope === "B" ? a.org : this.ZERO, Scope: a.scope,
				InclSub: true, ConfLevel: DEFAULT_CONF, ValidFrom: a.from || null, ValidTo: a.to || null };
			var sDraft = this._assignPath(oBody, false);
			var oRole = this._oCore.mRole[a.role];
			this._oState.setProperty("/saving", true);
			return oHttp.post("UserRole", oBody).then(function () {
				return oHttp.draftActivate(sDraft).catch(function (oError) {
					return oHttp.draftDiscard(sDraft).catch(function () { return null; }).then(function () { throw oError; });
				});
			}).then(function () {
				oDialog.close();
				return that._reload(that._text("usAssigned", [oRole ? oRole.Text : a.role]));
			}).catch(this._fail.bind(this));
		},

		/** Kapsam değişikliği taslakla yazılır; "Belirli birimler" birimsiz atamada seçilemez (154). */
		onScopeChange: function (oEvent) {
			var that = this, oSelect = oEvent.getSource(), oCtx = oSelect.getBindingContext("au"), o = oCtx.getObject();
			var sScope = oSelect.getSelectedKey();
			if (sScope === "B" && (!o.OrgId || o.OrgId === this.ZERO)) {
				MessageBox.error(this._text("usUnitNeeded"));
				return this._reload();
			}
			this._oState.setProperty("/saving", true);
			return this._http().draftSave(this._assignPath(o), function (sDraft) {
				return that._http().patch(sDraft, { Scope: sScope });
			}).then(function () {
				return that._reload(that._text("usScopeSaved"));
			}).catch(function (oError) {
				that._fail(oError);
				return that._load();
			});
		},

		onRemoveAssign: function (oEvent) {
			var that = this, o = oEvent.getSource().getBindingContext("au").getObject();
			this._oState.setProperty("/saving", true);
			return this._http().del(this._assignPath(o)).then(function () {
				return that._reload(that._text("usRemoved"));
			}).catch(this._fail.bind(this));
		},

		_userPath: function () {
			return this._entity("User", { Uname: this._sSel, IsActiveEntity: true });
		},

		onLock: function () {
			this._oState.setProperty("/lock", { reason: "", state: "None" });
			return this._dialog("LockUser").then(function (oDialog) { oDialog.open(); });
		},

		onLockSave: function (oEvent) {
			var that = this, oDialog = oEvent.getSource().getParent();
			var sReason = String(this._oState.getProperty("/lock/reason") || "").trim();
			this._oState.setProperty("/lock/state", sReason ? "None" : "Error");
			if (!sReason) { return undefined; }
			this._oState.setProperty("/saving", true);
			return this._http().post(this._userPath() + "/" + this._http()._ns() + "lock", { Reason: sReason }).then(function () {
				oDialog.close();
				return that._reload(that._text("usLocked"));
			}).catch(this._fail.bind(this));
		},

		onUnlock: function () {
			var that = this;
			this._oState.setProperty("/saving", true);
			return this._http().post(this._userPath() + "/" + this._http()._ns() + "unlock", {}).then(function () {
				return that._reload(that._text("usUnlocked"));
			}).catch(this._fail.bind(this));
		},

		onSync: function () {
			var that = this;
			this._oState.setProperty("/busy", true);
			return this._http().post("User/" + this._http()._ns() + "syncFromSap", {}).then(function (o) {
				return that._reload(that._text("usSynced", [String((o && o.Count) || 0)]));
			}).catch(this._fail.bind(this));
		},

		onSubstSave: function () {
			var that = this, s = this._oState.getProperty("/subst"), sUname = this._sSel;
			if (!s.user || !s.from || !s.to) {
				MessageToast.show(this._text("usSubstMissing"));
				return undefined;
			}
			return this._wfHttp().post("Subst", { Uname: sUname, DateFrom: iso(s.from), Subst: s.user, DateTo: iso(s.to) })
				.then(function () {
					MessageToast.show(that._text("usSubstSaved"));
					return that._loadSubst(sUname);
				}).catch(this._fail.bind(this));
		},

		onEffective: function () {
			this.getOwnerComponent().getRouter().navTo("effective", { "?query": { user: this._sSel } });
		}
	});
});
