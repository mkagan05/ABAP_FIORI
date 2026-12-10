sap.ui.define([
	"./AuthBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"./AuthModel"
], function (AuthBase, JSONModel, MessageToast, AuthModel) {
	"use strict";

	/**
	 * Organizasyon (prototip "org"): şirket > sektör > birim ağacı, düğüm ayrıntısı, düğüm altındaki kişiler.
	 * Yeni birim taslakla oluşturulur (POST Org + _OrgTx → Activate); SAP OM eşitlemesi Org.syncFromOm.
	 */
	return AuthBase.extend("zdh.main.screens.auth.Org", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, tree: [], sel: {}, facts: [], users: [], parents: [],
				newOrg: {} });
			this.getView().setModel(this._oState, "au");
			this._sSel = null;
			this.getOwnerComponent().getRouter().getRoute("org").attachPatternMatched(this._load, this);
		},

		_load: function () {
			var that = this;
			this._oState.setProperty("/busy", true);
			return this._loadCore().then(function (oCore) {
				that._oCore = oCore;
				var aTree = AuthModel.orgTree(oCore.orgs, oCore.users);
				aTree[0].text = oCore.company.name;
				aTree[0].code = oCore.company.code;
				that._oState.setProperty("/tree", aTree);
				that._oState.setProperty("/busy", false);
				var oTree = that.byId("orgTree");
				oTree.expandToLevel(2);
				var sId = that._sSel !== null && (that._sSel === "" || oCore.mOrg[that._sSel]) ? that._sSel :
					(aTree[0].children[0] ? aTree[0].children[0].id : "");
				that._select(sId);
			}).catch(this._fail.bind(this));
		},

		/** Düğüm kimliği → ağaç düğümü ("" şirket kökü). */
		_node: function (sId) {
			var oFound = null;
			(function walk(a) {
				a.forEach(function (n) {
					if (n.id === sId) { oFound = n; }
					walk(n.children || []);
				});
			})(this._oState.getProperty("/tree"));
			return oFound;
		},

		_select: function (sId) {
			var oCore = this._oCore, oNode = this._node(sId), fnText = this._text.bind(this);
			if (!oNode) { return; }
			this._sSel = sId;
			var oTree = this.byId("orgTree");
			oTree.getItems().forEach(function (oItem) {
				if (oItem.getBindingContext("au").getProperty("id") === sId) { oTree.setSelectedItem(oItem); }
			});
			var aFacts = [{ label: fnText("orgKind"), value: fnText("orgKind_" + oNode.kind) }];
			var o = oNode.org || {};
			var sTitle;
			if (oNode.kind === "C") {
				sTitle = oCore.company.name;
				var aSectors = oNode.children;
				var iUnits = aSectors.reduce(function (n, s) { return n + s.children.length; }, 0);
				aFacts.push({ label: fnText("orgCompCode"), value: oCore.company.code },
					{ label: fnText("orgSectors"), value: String(aSectors.length) },
					{ label: fnText("orgUnits"), value: String(iUnits) });
			} else if (oNode.kind === "S") {
				sTitle = oNode.text;
				aFacts.push({ label: fnText("orgCompCode"), value: o.CompCode || "" },
					{ label: fnText("orgSectorMgr"), value: this._userName(oCore, o.Manager) },
					{ label: fnText("orgUnits"), value: String(oNode.children.length) },
					{ label: fnText("orgParent"), value: oCore.company.name });
			} else {
				sTitle = AuthModel.path(oCore.mOrg, sId);
				var oParent = oCore.mOrg[o.ParentId];
				aFacts.push({ label: fnText("orgCostCenter"), value: o.CostCenter || "" },
					{ label: fnText("orgUnitMgr"), value: this._userName(oCore, o.Manager) },
					{ label: fnText("orgParent"), value: oParent ? oParent.Text : oCore.company.name });
			}
			this._oState.setProperty("/sel", { id: sId, kind: oNode.kind, title: sTitle });
			this._oState.setProperty("/facts", aFacts);
			this._oState.setProperty("/users", this._userRows(sId));
		},

		/** Düğüm altındaki kişiler (kök: ana birimi olan herkes). */
		_userRows: function (sId) {
			var that = this, oCore = this._oCore;
			var aUsers = sId === "" ? oCore.users.filter(function (u) { return u.OrgId && oCore.mOrg[u.OrgId]; }) :
				AuthModel.usersOf(oCore.users, oCore.assigns, sId, oCore.mOrg);
			return aUsers.map(function (u) {
				return {
					Uname: u.Uname, Name: u.Name || u.Uname, Title: u.Title, path: AuthModel.path(oCore.mOrg, u.OrgId),
					roles: that._roleNames(oCore, u.Uname), statusText: that._text(u.Locked ? "authStatusL" : "authStatusA"),
					state: u.Locked ? "Error" : "Success"
				};
			}).sort(function (a, b) { return a.Name.localeCompare(b.Name); });
		},

		onNodeSelect: function (oEvent) {
			var oItem = oEvent.getParameter("listItem");
			this._select(oItem.getBindingContext("au").getProperty("id"));
		},

		onUserPress: function (oEvent) {
			var sUname = oEvent.getSource().getBindingContext("au").getProperty("Uname");
			this.getOwnerComponent().getRouter().navTo("users", { "?query": { u: sUname } });
		},

		onAddUser: function () {
			this.getOwnerComponent().getRouter().navTo("users");
		},

		/** Düzenleme: yönetim uygulamasındaki Org nesne sayfası (masraf yeri, yönetici, metinler). */
		onEdit: function () {
			var sId = this._oState.getProperty("/sel/id");
			if (sId) {
				this.getOwnerComponent().navToAdminPath("Org(OrgId=" + sId + ",IsActiveEntity=true)");
			}
		},

		onSync: function () {
			var that = this;
			this._oState.setProperty("/busy", true);
			return this._http().post("Org/" + this._http()._ns() + "syncFromOm", {}).then(function (o) {
				MessageToast.show(that._text("orgSynced", [String((o && o.Count) || 0)]));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		/** Yeni birim: üst düzey seçili sektör (ya da seçili birimin sektörü); kökte yeni sektör. */
		onAdd: function () {
			var oCore = this._oCore, fnText = this._text.bind(this);
			if (!oCore) { return undefined; }
			var oSel = this._oState.getProperty("/sel");
			var sParent = "";
			if (oSel.kind === "S") {
				sParent = oSel.id;
			} else if (oSel.kind === "U") {
				sParent = oCore.mOrg[oSel.id].ParentId || "";
			}
			var aParents = [{ key: "", text: oCore.company.name + " (" + fnText("orgKind_S") + ")" }].concat(
				oCore.orgs.filter(function (o) { return o.Kind === "S"; }).map(function (o) {
					return { key: o.OrgId, text: o.Text };
				}));
			this._oState.setProperty("/parents", aParents);
			this._oState.setProperty("/newOrg", { parent: sParent, code: "", name: "", cc: "", mgr: "", codeState: "None",
				nameState: "None" });
			return this._dialog("NewOrg").then(function (oDialog) { oDialog.open(); });
		},

		onNewOrgSave: function (oEvent) {
			var that = this, oDialog = oEvent.getSource().getParent(), oHttp = this._http();
			var o = this._oState.getProperty("/newOrg");
			var sCode = String(o.code || "").trim().toUpperCase(), sName = String(o.name || "").trim();
			this._oState.setProperty("/newOrg/codeState", sCode ? "None" : "Error");
			this._oState.setProperty("/newOrg/nameState", sName ? "None" : "Error");
			if (!sCode || !sName) {
				MessageToast.show(this._text("orgNewMissing"));
				return undefined;
			}
			var oParent = o.parent ? this._oCore.mOrg[o.parent] : null;
			var oBody = {
				Code: sCode, Kind: oParent ? "U" : "S", ParentId: oParent ? oParent.OrgId : null,
				CompCode: oParent ? oParent.CompCode || "" : this._oCore.company.code, CostCenter: String(o.cc || "").trim(),
				Manager: String(o.mgr || "").trim().toUpperCase(), _OrgTx: [{ Lang: this._lang(), Text: sName }]
			};
			this._oState.setProperty("/saving", true);
			return oHttp.post("Org", oBody).then(function (oDraft) {
				var sDraft = "Org(OrgId=" + oDraft.OrgId + ",IsActiveEntity=false)";
				return oHttp.draftActivate(sDraft).catch(function (oError) {
					return oHttp.draftDiscard(sDraft).catch(function () { return null; }).then(function () { throw oError; });
				});
			}).then(function (oActive) {
				that._oState.setProperty("/saving", false);
				oDialog.close();
				that._sSel = oActive.OrgId;
				MessageToast.show(that._text("orgAdded", [sName]));
				return that._load();
			}).catch(this._fail.bind(this));
		}
	});
});
