sap.ui.define([
	"../auth/AuthBase",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/NumberFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"zdh/lib/ODataHttp",
	"zdh/lib/AppNav",
	"zdh/lib/ZipDownload",
	"zdh/lib/pill",
	"./CabinetModel"
], function (AuthBase, JSONModel, NumberFormat, MessageToast, MessageBox, ODataHttp, AppNav, ZipDownload, pill, CabinetModel) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001";
	var ACTIVE = "$filter=" + encodeURIComponent("IsActiveEntity eq true");
	var ZIP_COUNT = 50, ZIP_BYTES = 200 * 1024 * 1024;
	var MB = NumberFormat.getFloatInstance({ minFractionDigits: 1, maxFractionDigits: 1, groupingEnabled: true });
	var STATUS = { A: ["archived", "exStA"], F: ["inflow", "exStF"], S: ["signed", "exStS"], D: ["draft", "exStD"],
		J: ["rejected", "exStJ"] };
	var PERM_KEY = { V: "cbPermV", C: "cbPermC", U: "cbPermU", A: "cbPermA", X: "cbPermX", D: "cbPermD" };
	var KIND_KEY = { role: "cbKindRole", user: "cbKindUser", dyn: "cbKindDyn" };
	var SOURCE_KEY = { cab: "cbSrcCab", here: "cbSrcHere", parent: "cbSrcParent", tpl: "cbSrcTpl" };
	var ORG_META = "Sorumlu birim";

	/**
	 * Kabinetler (prototip "cabinets", plan M7d Task 6): kabinet ağacı (ZC_DH_CabFolder; görünürlük ve kökteki
	 * V/C/U/A/X bitleri sunucuda), klasör ayrıntısı, alt klasör kartları, klasördeki belgeler (SearchResult FolderId:
	 * alt klasörler ve otomatik bağlantı dahil), klasör yetkileri. Eylemler Folder üzerindeki statik eylemlerdir.
	 */
	return AuthBase.extend("zdh.main.screens.content.Cabinets", {
		_sFragNs: "zdh.main.screens.content.",

		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, docsBusy: false, tree: [], folder: {}, crumbs: [],
				levelText: "", tplText: "", meta: [], subs: [], docs: [], docsTitle: "", acl: [], following: false,
				can: { V: false, C: false, U: false, A: false, X: false }, open: {}, newCab: {}, tplOpts: [], grant: {},
				moveTree: [], moveTarget: "" });
			this.getView().setModel(this._oState, "cb");
			this.getOwnerComponent().getRouter().getRoute("cabinets").attachPatternMatched(this._onRoute, this);
		},

		_service: function (sName) {
			this._mHttp = this._mHttp || {};
			if (!this._mHttp[sName]) {
				this._mHttp[sName] = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/" + sName + "/uri"));
			}
			return this._mHttp[sName];
		},

		_onRoute: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			var that = this;
			return this._load().then(function () {
				var sWant = oQuery.folder || that._oState.getProperty("/folder/FolderId") || that._firstSelection();
				return that._select(sWant);
			}).catch(this._fail.bind(this));
		},

		/** Sabit veriler bir kez (şablon düzeyleri, adlar, birimler); klasörler, yetkiler ve takip her açılışta. */
		_load: function () {
			var that = this, oHttp = this._http();
			function all(oSrv, sPath) {
				return oSrv.get(sPath).then(function (o) { return o.value || []; }).catch(function () { return []; });
			}
			if (!this._pStatic) {
				this._pStatic = Promise.all([
					all(oHttp, "CabinetLevel?" + ACTIVE + "&$top=1000"),
					all(oHttp, "CabinetTpl?" + ACTIVE + "&$top=500"),
					all(oHttp, "CabinetTplText?" + ACTIVE + "&$top=2000"),
					all(oHttp, "Org?" + ACTIVE + "&$top=2000"),
					all(oHttp, "OrgName?$top=5000")
				]).then(function (a) {
					that._aLevels = a[0];
					var sLang = that._lang();
					var mTpl = {};
					a[2].forEach(function (t) {
						if (!mTpl[t.TplId] || t.Lang === sLang) { mTpl[t.TplId] = t.Text; }
					});
					that._oState.setProperty("/tplOpts", a[1].filter(function (t) { return !!t.PublishedAt; }).map(function (t) {
						return { key: t.TplId, text: mTpl[t.TplId] || t.Code };
					}));
					var mName = {}, mOrg = {};
					a[4].forEach(function (t) { mName[t.OrgId] = t.Text; });
					a[3].forEach(function (o) { mOrg[o.OrgId] = o; });
					that._mOrgPath = {};
					a[3].forEach(function (o) {
						var oUp = o.ParentId && mOrg[o.ParentId];
						that._mOrgPath[o.Code] = (oUp ? (mName[oUp.OrgId] || oUp.Code) + " / " : "") + (mName[o.OrgId] || o.Code);
					});
				});
			}
			var sMe = this.getOwnerComponent().getModel("view").getProperty("/uname");
			this._oState.setProperty("/busy", true);
			return Promise.all([
				this._pStatic,
				all(oHttp, "CabFolder?$top=5000"),
				all(this._service("collabService"), "Follow?$filter=" + encodeURIComponent("ObjKind eq 'F'") + "&$top=2000")
			]).then(function (a) {
				that._aFolders = a[1];
				that._mFollow = {};
				a[2].forEach(function (r) { if (!sMe || r.Uname === sMe) { that._mFollow[r.ObjId] = true; } });
				that._mById = {};
				a[1].forEach(function (o) { that._mById[o.FolderId] = o; });
				that._aTree = CabinetModel.tree(a[1]);
				that._mNode = {};
				(function walk(aNodes) {
					aNodes.forEach(function (n) { that._mNode[n.id] = n; walk(n.nodes); });
				})(that._aTree);
				that._oState.setProperty("/tree", that._aTree);
				that._oState.setProperty("/busy", false);
			});
		},

		/** Prototip: ilk açılışta ilk kökün en derin ilk yoluna (Sözleşmeler › … › ilk sözleşme) gidilir. */
		_firstSelection: function () {
			var n = this._aTree[0];
			while (n && n.nodes.length && n.nodes[0].nodes.length) { n = n.nodes[0]; }
			return n ? n.id : "";
		},

		_select: function (sId) {
			var oFolder = this._mById[sId];
			if (!oFolder) {
				this._oState.setProperty("/folder", {});
				return Promise.resolve();
			}
			var that = this;
			var aPath = CabinetModel.path(this._mById, sId);
			var aAnc = aPath.slice(0, -1).map(function (p) { return that._mById[p.id]; });
			var oLevel = this._aLevels.filter(function (l) {
				return l.TplId === oFolder.TplId && Number(l.Seq) === Number(oFolder.LvlSeq);
			})[0];
			var oMeta = {};
			try { oMeta = JSON.parse(oFolder.Meta || "{}") || {}; } catch (e) { oMeta = {}; }
			this._oState.setProperty("/folder", Object.assign({}, oFolder));
			this._oState.setProperty("/crumbs", aPath.slice(0, -1));
			this._oState.setProperty("/levelText", oFolder.LvlSeq === 0 ? this._text("cbCabinet") : oFolder.LvlName || this._text("cbSubfolder"));
			this._oState.setProperty("/tplText", oFolder.TplName ? this._text("cbTplChip", [oFolder.TplName]) : "");
			this._oState.setProperty("/meta", Object.keys(oMeta).map(function (k) {
				var v = String(oMeta[k]);
				return { key: k, value: k === ORG_META && that._mOrgPath[v.toUpperCase()] ? that._mOrgPath[v.toUpperCase()] : v };
			}));
			this._oState.setProperty("/subs", (this._mNode[sId] ? this._mNode[sId].nodes : []).map(function (n) {
				return { id: n.id, name: n.name, info: that._text("cbSubCard", [n.level || that._text("cbSubfolder"), String(n.count)]) };
			}));
			this._oState.setProperty("/can", { V: true, C: CabinetModel.can(oFolder.Perms, "C"), U: CabinetModel.can(oFolder.Perms, "U"),
				A: CabinetModel.can(oFolder.Perms, "A"), X: CabinetModel.can(oFolder.Perms, "X") });
			this._oState.setProperty("/following", !!this._mFollow[sId]);
			this._oState.setProperty("/acl", []);
			this._expandTo(aPath);
			return Promise.all([this._loadAcl(oFolder, aAnc, oLevel), this._loadDocs(sId)]);
		},

		/**
		 * Klasör yetkileri kartı: sunucu satırları yalnız süzgeçle verir (ZCL_DH_Q_CABFOLDER: FolderId, RootId);
		 * klasör ve üstleri için ayrı ayrı okunur.
		 */
		_loadAcl: function (oFolder, aAnc, oLevel) {
			var that = this, oHttp = this._http(), sId = oFolder.FolderId;
			function rows(sPath) {
				return oHttp.get(sPath).then(function (o) { return o.value || []; });
			}
			var aIds = [oFolder].concat(aAnc).map(function (f) { return f.FolderId; });
			var nReq = this._nAclReq = (this._nAclReq || 0) + 1;
			return Promise.all(aIds.map(function (s) {
				return rows("CabFolderAcl?$top=500&$filter=" + encodeURIComponent("FolderId eq " + s));
			}).concat([rows("CabRolePerm?$top=500&$filter=" + encodeURIComponent("RootId eq " + oFolder.RootId))])).then(function (a) {
				if (nReq !== that._nAclReq) { return; }
				var aPerms = a.pop();
				var aAcl = [].concat.apply([], a);
				that._oState.setProperty("/acl", CabinetModel.aclRows(that._mById[sId], aAnc, aAcl, aPerms, oLevel).map(function (r) {
					return Object.assign({}, r, {
						whoText: r.kind === "dyn" ? that._text("cbDynWho") : r.who,
						kindText: that._text(KIND_KEY[r.kind]),
						permsText: r.perms.map(function (p) { return that._text(PERM_KEY[p]); }).join(", "),
						sourceText: that._text(SOURCE_KEY[r.source])
					});
				}));
			});
		},

		/** Ağaçta seçili klasörü ve üstlerini aç, seçili yap. */
		_expandTo: function (aPath) {
			var oTree = this.byId("cbTree");
			var sId = aPath.length ? aPath[aPath.length - 1].id : "";
			function find() {
				return oTree.getItems().filter(function (i) {
					return i.getBindingContext("cb").getProperty("id") === sId;
				})[0];
			}
			// Kök kapalıysa iç düğümler yoktur: yol boyunca sırayla açılır.
			aPath.slice(0, -1).forEach(function (p) {
				var aItems = oTree.getItems();
				for (var i = 0; i < aItems.length; i++) {
					if (aItems[i].getBindingContext("cb").getProperty("id") === p.id) {
						if (!aItems[i].getExpanded()) { oTree.expand(i); }
						break;
					}
				}
			});
			var oItem = find();
			if (oItem) { oTree.setSelectedItem(oItem, true); }
		},

		_loadDocs: function (sId) {
			var that = this;
			this._oState.setProperty("/docsBusy", true);
			var nReq = this._nReq = (this._nReq || 0) + 1;
			return this._http().get("SearchResult?$count=true&$top=500&$orderby=" + encodeURIComponent("CreatedAt desc") +
				"&$filter=" + encodeURIComponent("FolderId eq " + sId)).then(function (o) {
				if (nReq !== that._nReq) { return; }
				var aRows = (o.value || []).map(that._row.bind(that));
				var nCount = o["@odata.count"] !== undefined ? Number(o["@odata.count"]) : aRows.length;
				that._oState.setProperty("/docs", aRows);
				that._oState.setProperty("/docsTitle", that._text("cbDocs", [String(nCount)]));
				that._oState.setProperty("/docsBusy", false);
			}).catch(function (oError) {
				that._oState.setProperty("/docsBusy", false);
				that._fail(oError);
			});
		},

		_row: function (r) {
			var s = STATUS[r.DispStatus] || STATUS.A;
			var sMb = MB.format((Number(r.FileSize) || 0) / 1048576);
			return Object.assign({}, r, {
				sub: [r.FileFormat, this._text("exMb", [sMb])].filter(Boolean).join(" · "),
				folderText: r.FolderText || "",
				sourceText: r.Source === "S" ? this._text("cbSapSrc", [r.SapObj || "SAP"]) : this._text("cbDocHub"),
				date: this._date(r.CreatedAt),
				statusText: this._text(s[1]), statusState: pill.state(s[0])
			});
		},

		_reload: function (sSelect) {
			var that = this;
			return this._load().then(function () { return that._select(sSelect); });
		},

		_folderAction: function (sName, oBody) {
			return this._http().post("Folder/" + NS + "." + sName, oBody);
		},

		// ------------------------------------------------------------ gezinme
		onNodePress: function (oEvent) {
			var sId = oEvent.getParameter("listItem").getBindingContext("cb").getProperty("id");
			return this._select(sId).catch(this._fail.bind(this));
		},

		onCrumb: function (oEvent) {
			return this._select(oEvent.getSource().getBindingContext("cb").getProperty("id")).catch(this._fail.bind(this));
		},

		onSubPress: function (oEvent) {
			return this._select(oEvent.getSource().getBindingContext("cb").getProperty("id")).catch(this._fail.bind(this));
		},

		onFolderSearch: function (oEvent) {
			var sText = String(oEvent.getParameter("query") || "").trim();
			if (oEvent.getParameter("clearButtonPressed") || !sText) { return; }
			this.getOwnerComponent().getRouter().navTo("explorer", { "?query": { q: sText } });
		},

		onRowPress: function (oEvent) {
			AppNav.toDocument(oEvent.getSource().getBindingContext("cb").getProperty("DocId"));
		},

		onTemplates: function () {
			this.getOwnerComponent().getRouter().navTo("cabtpl");
		},

		onUploadHere: function () {
			this.getOwnerComponent().getRouter().navTo("upload", { "?query": { folder: this._oState.getProperty("/folder/FolderId") } });
		},

		// ------------------------------------------------------------ alt klasör ve yeni kabinet
		onSubfolder: function () {
			var oFolder = this._oState.getProperty("/folder");
			var oNext = CabinetModel.nextLevel(oFolder, this._aLevels);
			this._oState.setProperty("/open", {
				mode: oNext.mode,
				title: oNext.mode === "meta" ? this._text("cbOpenTitle", [oNext.level.LvlName]) : this._text("cbFreeTitle"),
				fields: (oNext.fields || []).map(function (k) { return { key: k, value: "" }; }),
				name: ""
			});
			return this._dialog("OpenChild").then(function (oDialog) { oDialog.open(); });
		},

		onOpenChildOk: function () {
			var that = this, oOpen = this._oState.getProperty("/open");
			var oMeta = {};
			(oOpen.fields || []).forEach(function (f) { oMeta[f.key] = String(f.value || "").trim(); });
			this._oState.setProperty("/saving", true);
			return this._folderAction("openChild", { ParentId: this._oState.getProperty("/folder/FolderId"),
				Meta: oOpen.mode === "meta" ? JSON.stringify(oMeta) : "", Name: String(oOpen.name || "").trim() }).then(function (o) {
				that._oState.setProperty("/saving", false);
				return that._dialog("OpenChild").then(function (oDialog) {
					oDialog.close();
					return that._reload(o.FolderId);
				});
			}).then(function () {
				MessageToast.show(that._text("cbCreated", [that._oState.getProperty("/folder/Name")]));
			}).catch(this._fail.bind(this));
		},

		onNewCabinet: function () {
			var aOpts = this._oState.getProperty("/tplOpts");
			this._oState.setProperty("/newCab", { tpl: aOpts[0] ? aOpts[0].key : "", name: "" });
			return this._load().then(function () { return this._dialog("NewCabinet"); }.bind(this)).then(function (oDialog) {
				oDialog.open();
			}).catch(this._fail.bind(this));
		},

		onNewCabinetOk: function () {
			var that = this, oNew = this._oState.getProperty("/newCab");
			this._oState.setProperty("/saving", true);
			return this._folderAction("newCabinet", { TplId: oNew.tpl || null, Name: String(oNew.name || "").trim() }).then(function (o) {
				that._oState.setProperty("/saving", false);
				return that._dialog("NewCabinet").then(function (oDialog) {
					oDialog.close();
					return that._reload(o.FolderId);
				});
			}).then(function () {
				MessageToast.show(that._text("cbCreated", [that._oState.getProperty("/folder/Name")]));
			}).catch(this._fail.bind(this));
		},

		// ------------------------------------------------------------ yetkiler
		onGrant: function () {
			var that = this;
			this._oState.setProperty("/grant", { kind: "U", who: "", whoText: "", effect: "A", opts: [] });
			return this._principals().then(function () {
				that.onGrantKind();
				return that._dialog("FolderGrant");
			}).then(function (oDialog) { oDialog.open(); }).catch(this._fail.bind(this));
		},

		/** Kişi ve rol seçenekleri (yönetim verisi; okunamazsa boş). */
		_principals: function () {
			if (this._pPrincipals) { return this._pPrincipals; }
			var that = this, oHttp = this._http();
			function all(sPath) {
				return oHttp.get(sPath).then(function (o) { return o.value || []; }).catch(function () { return []; });
			}
			this._pPrincipals = Promise.all([all("User?" + ACTIVE + "&$top=5000"), all("Role?" + ACTIVE + "&$top=1000"),
				all("RoleName?$top=1000")]).then(function (a) {
				var mRole = {};
				a[2].forEach(function (t) { mRole[t.RoleId] = t.Text; });
				that._mPrincipals = {
					U: a[0].map(function (u) { return { key: u.Uname, text: (u.Name || u.Uname) + " (" + u.Uname + ")" }; }),
					R: a[1].map(function (r) { return { key: r.Code, text: (mRole[r.RoleId] || r.Code) + " (" + r.Code + ")" }; })
				};
			});
			return this._pPrincipals;
		},

		onGrantKind: function () {
			var sKind = this._oState.getProperty("/grant/kind");
			this._oState.setProperty("/grant/opts", (this._mPrincipals || {})[sKind] || []);
			this._oState.setProperty("/grant/who", "");
			this._oState.setProperty("/grant/whoText", "");
		},

		onGrantOk: function () {
			var that = this, oGrant = this._oState.getProperty("/grant");
			var sId = this._oState.getProperty("/folder/FolderId");
			// Listeden seçilmediyse yazılan kullanıcı adı / rol kodu (yönetici olmayanlar listeyi okuyamaz).
			var sWho = oGrant.who || String(oGrant.whoText || "").trim().toUpperCase();
			if (!sWho) { return Promise.resolve(); }
			this._oState.setProperty("/saving", true);
			return this._folderAction("grantFolder", { FolderId: sId, PrincipalKind: oGrant.kind, Principal: sWho,
				Effect: oGrant.effect }).then(function () {
				that._oState.setProperty("/saving", false);
				return that._dialog("FolderGrant").then(function (oDialog) {
					oDialog.close();
					return that._reload(sId);
				});
			}).then(function () {
				MessageToast.show(that._text("cbGrantDone", [sWho]));
			}).catch(function (oError) {
				that._oState.setProperty("/saving", false);
				that._fail(oError);
			});
		},

		/** Bu klasörün kendi kuralını geri al (revokeFolder). */
		onRevoke: function (oEvent) {
			var that = this, oRow = oEvent.getSource().getBindingContext("cb").getObject();
			var sId = this._oState.getProperty("/folder/FolderId");
			return this._folderAction("revokeFolder", Object.assign({ FolderId: sId }, oRow.rule)).then(function () {
				MessageToast.show(that._text("cbRevoked", [oRow.who]));
				return that._reload(sId);
			}).catch(this._fail.bind(this));
		},

		/** Boş klasörü sil (removeFolder); sunucu dolu klasörü 041 ile reddeder. */
		onRemoveFolder: function () {
			var that = this, oFolder = this._oState.getProperty("/folder");
			return new Promise(function (resolve) {
				MessageBox.confirm(that._text("cbDeleteConfirm", [oFolder.Name]), {
					actions: [MessageBox.Action.DELETE, MessageBox.Action.CANCEL],
					emphasizedAction: MessageBox.Action.DELETE,
					onClose: resolve
				});
			}).then(function (sAction) {
				if (sAction !== MessageBox.Action.DELETE) { return undefined; }
				return that._folderAction("removeFolder", { FolderId: oFolder.FolderId }).then(function () {
					MessageToast.show(that._text("cbDeleted", [oFolder.Name]));
					return that._load().then(function () {
						var oRoot = that._aFolders.filter(function (f) { return !f.ParentId; })[0];
						return that._select(oFolder.ParentId || (oRoot && oRoot.FolderId));
					});
				});
			}).catch(this._fail.bind(this));
		},

		onInherit: function (oEvent) {
			var that = this, sId = this._oState.getProperty("/folder/FolderId"), oBox = oEvent.getSource();
			return this._folderAction("setInherit", { FolderId: sId, Inherit: oEvent.getParameter("selected") }).then(function () {
				MessageToast.show(that._text("cbInheritDone"));
				return that._reload(sId);
			}).catch(function (oError) {
				that._fail(oError);
				return that._reload(sId).then(function () {
					// Reddedildi: model değeri değişmediği için bağlama kutuyu geri almaz; açıkça eski duruma döndür.
					oBox.setSelected(!that._oState.getProperty("/folder/NoInherit"));
				});
			});
		},

		// ------------------------------------------------------------ takip, indirme, taşıma
		onFollow: function () {
			var that = this, oCollab = this._service("collabService");
			var sId = this._oState.getProperty("/folder/FolderId");
			var sMe = this.getOwnerComponent().getModel("view").getProperty("/uname");
			var bOn = !this._mFollow[sId];
			var p = bOn ? oCollab.post("Follow", { Uname: sMe, ObjKind: "F", ObjId: sId })
				: oCollab.del("Follow(Uname='" + encodeURIComponent(sMe) + "',ObjKind='F',ObjId=" + sId + ")");
			return p.then(function () {
				if (bOn) { that._mFollow[sId] = true; } else { delete that._mFollow[sId]; }
				that._oState.setProperty("/following", bOn);
				MessageToast.show(that._text(bOn ? "cbFollowOn" : "cbFollowOff"));
			}).catch(this._fail.bind(this));
		},

		onDownload: function () {
			var that = this, sUrl = this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/mainService/uri");
			var aItems = this._oState.getProperty("/docs").map(function (r) {
				var sExt = String(r.FileFormat || "").toLowerCase();
				return { name: String(r.Title || r.DocId).replace(/[\\/:*?"<>|]/g, "_") + (sExt ? "." + sExt : ""),
					url: sUrl + "VersionContent(DocId=" + r.DocId + ",VerNo=" + r.CurVer + ",Download=true)/Content",
					size: Number(r.FileSize) || 0 };
			});
			var sName = String(this._oState.getProperty("/folder/Name") || "DocHub").replace(/[\\/:*?"<>|]/g, "_");
			return ZipDownload.run({ items: aItems, maxCount: ZIP_COUNT, maxBytes: ZIP_BYTES, fileName: sName + ".zip" })
				.then(function (o) {
					MessageToast.show(that._text("exZipDone", [String(o.added), String(o.failed)]));
				}, function (oError) {
					MessageBox.warning(oError && oError.reason ? that._text("exZipLimit", [String(ZIP_COUNT), "200"]) : String(oError));
				});
		},

		onMove: function () {
			var sId = this._oState.getProperty("/folder/FolderId");
			var sRoot = this._oState.getProperty("/folder/RootId");
			// Hedef: aynı kabinetteki, taşınan klasörün altı olmayan klasörler.
			var aOwn = this._aFolders.filter(function (o) { return o.RootId === sRoot; });
			var mSkip = {};
			mSkip[sId] = true;
			var bGrew = true;
			while (bGrew) {
				bGrew = false;
				aOwn.forEach(function (o) {
					if (o.ParentId && mSkip[o.ParentId] && !mSkip[o.FolderId]) { mSkip[o.FolderId] = true; bGrew = true; }
				});
			}
			this._oState.setProperty("/moveTree", CabinetModel.tree(aOwn.filter(function (o) { return !mSkip[o.FolderId]; })));
			this._oState.setProperty("/moveTarget", "");
			return this._dialog("MoveFolder").then(function (oDialog) {
				oDialog.open();
			});
		},

		onMoveSelect: function (oEvent) {
			var oItem = oEvent.getParameter("listItem");
			this._oState.setProperty("/moveTarget", oItem ? oItem.getBindingContext("cb").getProperty("id") : "");
		},

		onMoveOk: function () {
			var that = this, sId = this._oState.getProperty("/folder/FolderId");
			this._oState.setProperty("/saving", true);
			return this._http().post("Folder(" + sId + ")/" + NS + ".move", { NewParent: this._oState.getProperty("/moveTarget") })
				.then(function () {
					that._oState.setProperty("/saving", false);
					return that._dialog("MoveFolder").then(function (oDialog) {
						oDialog.close();
						return that._reload(sId);
					});
				}).then(function () {
					MessageToast.show(that._text("cbMoved"));
				}).catch(this._fail.bind(this));
		}
	});
});
