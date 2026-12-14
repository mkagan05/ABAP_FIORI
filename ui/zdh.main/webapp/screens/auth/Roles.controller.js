sap.ui.define([
	"./AuthBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"./AuthModel"
], function (AuthBase, JSONModel, MessageToast, AuthModel) {
	"use strict";

	var SHARE_FLAGS = ["INT", "EXT", "LINK", "NOPW", "DL", "FOLDER", "REVOKE"];
	var REG_FLAGS = ["I", "O", "H", "G", "X", "A"];
	var APP_FLAGS = ["DTYPE", "REPO", "FLOW", "ROLE", "ORG", "AUDIT", "RPT", "BULK", "HOLD"];

	function flagMap(aCodes, mValues) {
		var m = {};
		aCodes.forEach(function (c) { m[c] = !!(mValues && mValues[c]); });
		return m;
	}
	function appKey(r) { return r.Area + "|" + r.Code; }
	function permKey(r) { return r.Doctype + "|" + r.Action; }
	function ruleKey(r) { return r.Doctype + "|" + r.Fieldname + "|" + r.Rule; }

	/**
	 * Roller ve izinler (prototip "roles"): rol listesi, 9 eylemli belge izin matrisi, kabinet/evrak, paylaşım,
	 * alan kısıtları, uygulama izinleri, atanan kişiler. Kaydet: farklar tek taslakta yazılır (Edit → yazmalar → Activate).
	 */
	return AuthBase.extend("zdh.main.screens.auth.Roles", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, dirty: false, tab: "docs", roles: [], role: {}, matrix: [],
				cab: [], reg: {}, share: {}, app: {}, rules: [], users: [], legend: [], newRole: {}, newRule: {}, doctypes: [],
				fieldOpts: [] });
			this.getView().setModel(this._oState, "au");
			this._sSel = "";
			this.getOwnerComponent().getRouter().getRoute("roles").attachPatternMatched(this._onRoute, this);
		},

		_onRoute: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			if (oQuery.id) { this._sSel = oQuery.id; }
			return this._load();
		},

		_load: function () {
			var that = this, oHttp = this._http(), fnText = this._text.bind(this);
			function all(sPath) {
				return oHttp.get(sPath).then(function (o) { return o.value || []; });
			}
			var sActive = "$filter=" + encodeURIComponent("IsActiveEntity eq true");
			this._oState.setProperty("/busy", true);
			return Promise.all([
				this._loadCore(),
				all("Role?" + sActive + "&$expand=_RolePerm,_RoleApp,_FieldRule,_RoleTx&$top=1000"),
				all("DocTypeName?$top=1000"),
				all("FieldName?$top=5000"),
				all("Folder?$filter=" + encodeURIComponent("ParentId eq null") + "&$top=500").catch(function () { return []; }),
				all("FolderName?$top=5000").catch(function () { return []; })
			]).then(function (a) {
				var oCore = a[0];
				that._oCore = oCore;
				that._mFull = {};
				a[1].forEach(function (r) { that._mFull[r.RoleId] = r; });
				that._aTypes = a[2].slice().sort(function (x, y) { return String(x.Doctype).localeCompare(String(y.Doctype)); });
				that._mType = {};
				that._aTypes.forEach(function (t) { that._mType[t.Doctype] = t.Text; });
				that._mField = {};
				a[3].forEach(function (f) { that._mField[f.Doctype + "|" + f.Fieldname] = f.Text; });
				that._aFields = a[3];
				var mFolder = {};
				a[5].forEach(function (f) { mFolder[f.FolderId] = f.Text; });
				that._aCabs = a[4].map(function (f) {
					return { code: String(f.FolderId).replace(/-/g, "").toUpperCase(), text: mFolder[f.FolderId] || f.Code || f.FolderId };
				});
				that._oState.setProperty("/doctypes", that._aTypes.map(function (t) { return { key: t.Doctype, text: t.Text + " (" +
					t.Doctype + ")" }; }));
				that._oState.setProperty("/legend", AuthModel.ACTIONS.map(function (p) {
					return { code: p[0], text: fnText("act_" + p[1]) };
				}));
				that._oState.setProperty("/roles", oCore.roles.map(function (r) {
					var mFull = that._mFull[r.RoleId] || {};
					return { RoleId: r.RoleId, Code: r.Code, Text: r.Text, Descr: that._pickDescr(mFull._RoleTx), count: that._count(r.RoleId) };
				}));
				that._oState.setProperty("/busy", false);
				var aRoles = that._oState.getProperty("/roles");
				var oSel = aRoles.filter(function (r) { return r.RoleId === that._sSel || r.Code === that._sSel; })[0] || aRoles[0];
				that._select(oSel ? oSel.RoleId : "");
			}).catch(this._fail.bind(this));
		},

		_pickDescr: function (aTexts) {
			var sLang = this._lang(), a = aTexts || [];
			var o = a.filter(function (t) { return t.Lang === sLang; })[0] || a.filter(function (t) { return t.Lang === "tr"; })[0] || a[0];
			return o ? o.Descr || "" : "";
		},

		/** Role atanmış farklı kişi sayısı. */
		_count: function (sRoleId) {
			var m = {};
			this._oCore.assigns.forEach(function (r) {
				if (r.RoleId === sRoleId) { m[r.Uname] = true; }
			});
			return Object.keys(m).length;
		},

		_select: function (sRoleId) {
			var that = this, oCore = this._oCore, fnText = this._text.bind(this);
			this._sSel = sRoleId;
			var oList = this.byId("rlList");
			oList.getItems().forEach(function (oItem) {
				oItem.setSelected(oItem.getBindingContext("au").getProperty("RoleId") === sRoleId);
			});
			var oRole = this._oState.getProperty("/roles").filter(function (r) { return r.RoleId === sRoleId; })[0];
			var oFull = this._mFull[sRoleId] || {};
			if (!oRole) {
				this._oState.setProperty("/role", {});
				return;
			}
			this._oState.setProperty("/role", Object.assign({}, oRole, {
				hint: fnText("rlHint", [oRole.Descr || oRole.Text, String(oRole.count)])
			}));
			// Belge izinleri: "*" satırı + her tür.
			var aPerms = oFull._RolePerm || [];
			var aRows = [{ Doctype: "*", text: fnText("rlAllTypes") }].concat(this._aTypes.map(function (t) {
				return { Doctype: t.Doctype, text: t.Text };
			}));
			aRows.forEach(function (row) {
				AuthModel.ACTIONS.forEach(function (p) {
					row[p[1]] = aPerms.some(function (x) { return x.Doctype === row.Doctype && x.Action === p[1]; });
				});
			});
			this._oState.setProperty("/matrix", aRows);
			var aApp = oFull._RoleApp || [];
			var mCab = AuthModel.appFlags(aApp, "CAB");
			this._oState.setProperty("/cab", this._aCabs.map(function (c) {
				return Object.assign({ code: c.code, text: c.text }, AuthModel.cabFlags(mCab[c.code] || 0));
			}));
			this._oState.setProperty("/reg", flagMap(REG_FLAGS, AuthModel.appFlags(aApp, "REG")));
			var mShare = AuthModel.appFlags(aApp, "SHARE");
			this._oState.setProperty("/share", Object.assign(flagMap(SHARE_FLAGS, mShare), {
				MAXDAYS: mShare.MAXDAYS ? String(mShare.MAXDAYS) : "", MAXCONF: mShare.MAXCONF ? String(mShare.MAXCONF) : ""
			}));
			this._oState.setProperty("/app", flagMap(APP_FLAGS, AuthModel.appFlags(aApp, "APP")));
			this._oState.setProperty("/rules", (oFull._FieldRule || []).map(function (r) {
				return that._ruleRow(r.Doctype, r.Fieldname, r.Rule);
			}));
			this._oState.setProperty("/users", oCore.assigns.filter(function (r) { return r.RoleId === sRoleId; }).map(function (r) {
				var u = oCore.users.filter(function (x) { return x.Uname === r.Uname; })[0] || { Uname: r.Uname };
				return {
					Uname: r.Uname, Name: u.Name || r.Uname, path: AuthModel.path(oCore.mOrg, u.OrgId),
					scopeText: fnText("authScope_" + (r.Scope || "B")) + (r.Scope === "B" || !r.Scope ? " · " +
						AuthModel.path(oCore.mOrg, r.OrgId) : ""),
					validity: r.ValidFrom || r.ValidTo ? that._date(r.ValidFrom) + " – " + that._date(r.ValidTo) : ""
				};
			}));
			this._oState.setProperty("/dirty", false);
		},

		_ruleRow: function (sDoctype, sField, sRule) {
			return { Doctype: sDoctype, Fieldname: sField, Rule: sRule, docText: this._mType[sDoctype] || sDoctype,
				fieldText: this._mField[sDoctype + "|" + sField] || sField };
		},

		onRoleSelect: function (oEvent) {
			this._select(oEvent.getParameter("listItem").getBindingContext("au").getProperty("RoleId"));
		},

		onDirty: function () {
			this._oState.setProperty("/dirty", true);
		},

		/** Ekrandaki durum → hedef satırlar (RolePerm, RoleApp, FieldRule). */
		_target: function () {
			var s = this._oState;
			var aApp = [];
			function flags(sArea, m, aCodes) {
				aCodes.forEach(function (c) {
					if (m[c]) { aApp.push({ Area: sArea, Code: c, Value: 1 }); }
				});
			}
			flags("APP", s.getProperty("/app"), APP_FLAGS);
			flags("REG", s.getProperty("/reg"), REG_FLAGS);
			var mShare = s.getProperty("/share");
			flags("SHARE", mShare, SHARE_FLAGS);
			["MAXDAYS", "MAXCONF"].forEach(function (c) {
				if (mShare[c]) { aApp.push({ Area: "SHARE", Code: c, Value: Number(mShare[c]) }); }
			});
			s.getProperty("/cab").forEach(function (c) {
				var iBits = AuthModel.cabBits(c);
				if (iBits) { aApp.push({ Area: "CAB", Code: c.code, Value: iBits }); }
			});
			return {
				perms: AuthModel.permRows(s.getProperty("/matrix")),
				app: AuthModel.keepArea((this._mFull[this._sSel] || {})._RoleApp, ["REG", "SHARE"], aApp),
				rules: s.getProperty("/rules").map(function (r) { return { Doctype: r.Doctype, Fieldname: r.Fieldname, Rule: r.Rule }; })
			};
		},

		/** Farklar tek taslakta: önce silmeler, sonra eklemeler ve güncellemeler. */
		onSave: function () {
			var that = this, oHttp = this._http(), sRoleId = this._sSel, oFull = this._mFull[sRoleId] || {};
			var t = this._target();
			var dPerm = AuthModel.diff(oFull._RolePerm || [], t.perms, permKey);
			var dApp = AuthModel.diff(oFull._RoleApp || [], t.app, appKey);
			var dRule = AuthModel.diff(oFull._FieldRule || [], t.rules, ruleKey);
			var sActive = this._entity("Role", { RoleId: sRoleId, IsActiveEntity: true });
			function child(sSet, mKeys) {
				return that._entity(sSet, Object.assign({ RoleId: sRoleId }, mKeys, { IsActiveEntity: false }));
			}
			this._oState.setProperty("/saving", true);
			return oHttp.draftSave(sActive, function (sDraft) {
				var aOps = [];
				dPerm.del.forEach(function (r) {
					aOps.push(function () { return oHttp.del(child("RolePerm", { Doctype: r.Doctype, Action: r.Action })); });
				});
				dApp.del.forEach(function (r) {
					aOps.push(function () { return oHttp.del(child("RoleApp", { Area: r.Area, Code: r.Code })); });
				});
				dRule.del.forEach(function (r) {
					aOps.push(function () { return oHttp.del(child("FieldRule", { Doctype: r.Doctype, Fieldname: r.Fieldname })); });
				});
				dPerm.add.forEach(function (r) {
					aOps.push(function () { return oHttp.post(sDraft + "/_RolePerm", { Doctype: r.Doctype, Action: r.Action }); });
				});
				dApp.add.forEach(function (r) {
					aOps.push(function () { return oHttp.post(sDraft + "/_RoleApp", { Area: r.Area, Code: r.Code, Value: r.Value }); });
				});
				dApp.upd.forEach(function (r) {
					aOps.push(function () { return oHttp.patch(child("RoleApp", { Area: r.Area, Code: r.Code }), { Value: r.Value }); });
				});
				dRule.add.forEach(function (r) {
					aOps.push(function () {
						return oHttp.post(sDraft + "/_FieldRule", { Doctype: r.Doctype, Fieldname: r.Fieldname, Rule: r.Rule });
					});
				});
				return aOps.reduce(function (p, fn) { return p.then(fn); }, Promise.resolve());
			}).then(function () {
				that._oState.setProperty("/saving", false);
				MessageToast.show(that._text("rlSaved"));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		onCopy: function () {
			var that = this, oHttp = this._http();
			var sActive = this._entity("Role", { RoleId: this._sSel, IsActiveEntity: true });
			this._oState.setProperty("/saving", true);
			// Taslaklı BO'da factory action sonucu, ResultIsActiveEntity verilmezse taslak olur ve listede görünmez.
			return oHttp.post(sActive + "/" + oHttp._ns() + "copy", { ResultIsActiveEntity: true }).then(function (oNew) {
				that._oState.setProperty("/saving", false);
				that._sSel = oNew.RoleId;
				MessageToast.show(that._text("rlCopied", [oNew.Code]));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		onNew: function () {
			this._oState.setProperty("/newRole", { code: "", name: "", descr: "", codeState: "None", nameState: "None" });
			return this._dialog("NewRole").then(function (oDialog) { oDialog.open(); });
		},

		onNewRoleSave: function (oEvent) {
			var that = this, oDialog = oEvent.getSource().getParent(), oHttp = this._http();
			var o = this._oState.getProperty("/newRole");
			var sCode = String(o.code || "").trim().toUpperCase(), sName = String(o.name || "").trim();
			this._oState.setProperty("/newRole/codeState", sCode ? "None" : "Error");
			this._oState.setProperty("/newRole/nameState", sName ? "None" : "Error");
			if (!sCode || !sName) {
				MessageToast.show(this._text("rlNewMissing"));
				return undefined;
			}
			this._oState.setProperty("/saving", true);
			return oHttp.post("Role", { Code: sCode, _RoleTx: [{ Lang: this._lang(), Text: sName, Descr: String(o.descr || "").trim() }] })
				.then(function (oDraft) {
					var sDraft = that._entity("Role", { RoleId: oDraft.RoleId, IsActiveEntity: false });
					return oHttp.draftActivate(sDraft).catch(function (oError) {
						return oHttp.draftDiscard(sDraft).catch(function () { return null; }).then(function () { throw oError; });
					});
				}).then(function (oActive) {
					that._oState.setProperty("/saving", false);
					oDialog.close();
					that._sSel = oActive.RoleId;
					MessageToast.show(that._text("rlCreated", [sName]));
					return that._load();
				}).catch(this._fail.bind(this));
		},

		onAddRule: function () {
			var aTypes = this._oState.getProperty("/doctypes");
			this._oState.setProperty("/newRule", { doctype: aTypes[0] ? aTypes[0].key : "", field: "", rule: "H", fieldState: "None" });
			this._fieldOpts();
			return this._dialog("FieldRule").then(function (oDialog) { oDialog.open(); });
		},

		_fieldOpts: function () {
			var sType = this._oState.getProperty("/newRule/doctype");
			this._oState.setProperty("/fieldOpts", this._aFields.filter(function (f) { return f.Doctype === sType; }).map(function (f) {
				return { key: f.Fieldname, text: f.Text + " (" + f.Fieldname + ")" };
			}));
		},

		onRuleTypeChange: function () {
			this._fieldOpts();
		},

		onRuleSave: function (oEvent) {
			var oDialog = oEvent.getSource().getParent(), o = this._oState.getProperty("/newRule");
			var oCombo = this.byId("rlFrField");
			var sField = String(oCombo.getSelectedKey() || oCombo.getValue() || "").trim().toUpperCase();
			this._oState.setProperty("/newRule/fieldState", sField ? "None" : "Error");
			if (!sField || !o.doctype) { return; }
			var aRules = this._oState.getProperty("/rules");
			if (aRules.some(function (r) { return r.Doctype === o.doctype && r.Fieldname === sField; })) {
				MessageToast.show(this._text("rlRuleExists"));
				return;
			}
			this._oState.setProperty("/rules", aRules.concat([this._ruleRow(o.doctype, sField, o.rule)]));
			this._oState.setProperty("/dirty", true);
			oDialog.close();
			MessageToast.show(this._text("rlRuleAdded"));
		},

		onRemoveRule: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("au").getObject();
			this._oState.setProperty("/rules", this._oState.getProperty("/rules").filter(function (r) { return r !== o; }));
			this._oState.setProperty("/dirty", true);
		},

		onUserPress: function (oEvent) {
			var sUname = oEvent.getSource().getBindingContext("au").getProperty("Uname");
			this.getOwnerComponent().getRouter().navTo("users", { "?query": { u: sUname } });
		},

		onAnalysis: function () {
			this.getOwnerComponent().getRouter().navTo("effective");
		}
	});
});
