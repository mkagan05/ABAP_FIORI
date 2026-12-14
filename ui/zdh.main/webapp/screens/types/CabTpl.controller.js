sap.ui.define([
	"../auth/AuthBase",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/NumberFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"./TypeModel"
], function (AuthBase, JSONModel, NumberFormat, MessageToast, MessageBox, TypeModel) {
	"use strict";

	var ACTIVE = "$filter=" + encodeURIComponent("IsActiveEntity eq true");
	var INT = NumberFormat.getIntegerInstance({ groupingEnabled: true });
	// Taslakta PATCH edilen düzey alanları (Meta ve AutoSub ekrandaki listelerden yazılır).
	var LEVEL = ["LvlName", "NamePattern", "Meta", "OpenMode", "Src", "Inherit", "DynAuth", "SapMatch", "AutoSub"];

	/**
	 * Kabinet şablonları (prototip "cabtpl"): şablon listesi, düzey zinciri, düzey düzenleyici ve örnek değerlerle önizleme.
	 * Kaydet tek taslakta (Edit → yazmalar → Activate). Doğrula ve Yayınla etkin kayıtta çalışır; kaydedilmemiş değişiklik
	 * varsa önce kaydedilir. Klasörlerin kalıba göre açılması Kabinetler ekranının (M7d) işidir.
	 */
	return AuthBase.extend("zdh.main.screens.types.CabTpl", {
		_sFragNs: "zdh.main.screens.types.",

		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, dirty: false, tpls: [], tpl: {}, levels: [], lvlTitle: "",
				preview: [], doctypes: [] });
			this.getView().setModel(this._oState, "ct");
			this._sSel = "";
			this._iLvl = 0;
			this.getOwnerComponent().getRouter().getRoute("cabtpl").attachPatternMatched(this._onRoute, this);
		},

		_onRoute: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			if (oQuery.id) { this._sSel = oQuery.id; }
			return this._load();
		},

		_load: function () {
			var that = this, oHttp = this._http();
			function all(sPath) {
				return oHttp.get(sPath).then(function (o) { return o.value || []; });
			}
			this._oState.setProperty("/busy", true);
			return Promise.all([
				all("CabinetTpl?" + ACTIVE + "&$expand=_CabinetLevel,_CabinetTplTx&$top=1000"),
				all("DocTypeName?$top=1000").catch(function () { return []; })
			]).then(function (a) {
				that._mFull = {};
				a[0].forEach(function (t) { that._mFull[t.TplId] = t; });
				that._oState.setProperty("/doctypes", a[1].map(function (t) {
					return { key: t.Doctype, text: t.Doctype + " · " + t.Text };
				}).sort(function (x, y) { return x.key.localeCompare(y.key); }));
				var aTpls = a[0].map(function (t) {
					return { TplId: t.TplId, Code: t.Code, Text: that._pickText(t._CabinetTplTx) || t.Code,
						countText: INT.format(t.FolderCount || 0) };
				}).sort(function (x, y) { return String(x.Code).localeCompare(String(y.Code)); });
				that._oState.setProperty("/tpls", aTpls);
				that._oState.setProperty("/busy", false);
				var oSel = aTpls.filter(function (t) { return t.TplId === that._sSel || t.Code === that._sSel; })[0] || aTpls[0];
				that._select(oSel ? oSel.TplId : "", that._iLvl);
			}).catch(this._fail.bind(this));
		},

		_tx: function (oFull) {
			var sLang = this._lang(), a = oFull._CabinetTplTx || [];
			return a.filter(function (t) { return t.Lang === sLang; })[0] || a.filter(function (t) { return t.Lang === "tr"; })[0] ||
				a[0] || {};
		},

		/** @param {number} [iLvl] seçilecek düzey sırası (0 tabanlı; varsayılan 0) */
		_select: function (sTplId, iLvl) {
			var that = this;
			this._sSel = sTplId;
			this.byId("ctList").getItems().forEach(function (oItem) {
				oItem.setSelected(oItem.getBindingContext("ct").getProperty("TplId") === sTplId);
			});
			var oFull = this._mFull[sTplId];
			if (!oFull) {
				this._oState.setProperty("/tpl", {});
				this._oState.setProperty("/levels", []);
				this._oState.setProperty("/preview", []);
				return;
			}
			var oTx = this._tx(oFull);
			this._oState.setProperty("/tpl", { TplId: oFull.TplId, Code: oFull.Code, Text: oTx.Text || oFull.Code,
				Descr: oTx.Descr || "", foldersText: this._text("ctFolders", [INT.format(oFull.FolderCount || 0)]),
				pubText: oFull.PublishedAt ? this._text("ctPublishedAt", [this._date(oFull.PublishedAt), oFull.PublishedBy || ""]) :
					this._text("ctNotPublished") });
			this._oState.setProperty("/levels", (oFull._CabinetLevel || []).slice().sort(function (x, y) { return x.Seq - y.Seq; })
				.map(function (l) { return that._levelRow(l); }));
			this._oState.setProperty("/dirty", false);
			this._selectLevel(iLvl || 0);
		},

		_levelRow: function (l) {
			return { Seq: l.Seq, LvlName: l.LvlName || "", NamePattern: l.NamePattern || "", OpenMode: l.OpenMode ||
				TypeModel.openModeDefault(l.Src), Src: l.Src || "", Inherit: !!l.Inherit, DynAuth: !!l.DynAuth, SapMatch: !!l.SapMatch,
				metaList: TypeModel.splitMeta(l.Meta).map(function (s) { return { name: s }; }),
				subs: TypeModel.parseAutoSub(l.AutoSub), isNew: false };
		},

		_selectLevel: function (iLvl) {
			var aLevels = this._oState.getProperty("/levels");
			this._iLvl = Math.max(0, Math.min(iLvl, aLevels.length - 1));
			this._renumber();
			var oChain = this.byId("ctChain");
			oChain.getItems().forEach(function (oItem, i) { oItem.setSelected(i === this._iLvl); }.bind(this));
			if (aLevels.length) {
				this.byId("ctEditor").bindElement({ path: "/levels/" + this._iLvl, model: "ct" });
			} else {
				this.byId("ctEditor").unbindElement("ct");
			}
			this._refresh();
		},

		_renumber: function () {
			var that = this;
			this._oState.getProperty("/levels").forEach(function (l, i) { l.levelText = that._text("ctLevelN", [String(i + 1)]); });
			this._oState.refresh();
		},

		/** Düzenleyici başlığı ve önizleme ağacı. */
		_refresh: function () {
			var aLevels = this._oState.getProperty("/levels"), oLvl = aLevels[this._iLvl];
			this._oState.setProperty("/lvlTitle", oLvl ? this._text("ctLevelTitle", [String(this._iLvl + 1), oLvl.LvlName]) : "");
			var aRows = TypeModel.previewRows({ name: this._oState.getProperty("/tpl/Text"), levels: aLevels.map(function (l) {
				return { LvlName: l.LvlName, NamePattern: l.NamePattern, AutoSub: TypeModel.stringifyAutoSub(l.subs) };
			}) }, TypeModel.SAMPLES);
			this._oState.setProperty("/preview", aRows.map(function (r) {
				return { label: new Array(r.depth * 4 + 1).join(" ") + r.text,
					icon: r.depth === 0 ? "sap-icon://grid" : r.sub ? "sap-icon://folder-blank" : "sap-icon://folder-full" };
			}));
		},

		onTplSelect: function (oEvent) {
			this._select(oEvent.getParameter("listItem").getBindingContext("ct").getProperty("TplId"), 0);
		},

		onLevelSelect: function (oEvent) {
			this._selectLevel(this.byId("ctChain").indexOfItem(oEvent.getParameter("listItem")));
		},

		onTplChange: function () {
			this._oState.setProperty("/dirty", true);
			this._refresh();
		},

		onLevelChange: function () {
			this._oState.setProperty("/dirty", true);
			this._refresh();
		},

		_level: function () {
			return this._oState.getProperty("/levels")[this._iLvl];
		},

		onMetaSubmit: function (oEvent) {
			var oInput = oEvent.getSource(), sName = String(oInput.getValue() || "").trim(), oLvl = this._level();
			if (!sName || !oLvl) { return; }
			if (!oLvl.metaList.some(function (m) { return m.name === sName; })) {
				oLvl.metaList.push({ name: sName });
				this._oState.refresh();
				this._oState.setProperty("/dirty", true);
				MessageToast.show(this._text("ctFieldAdded"));
			}
			oInput.setValue("");
		},

		onMetaTokens: function (oEvent) {
			var oLvl = this._level(), aRemoved = (oEvent.getParameter("removedTokens") || []).map(function (t) { return t.getKey(); });
			if (!oLvl || !aRemoved.length) { return; }
			oLvl.metaList = oLvl.metaList.filter(function (m) { return aRemoved.indexOf(m.name) < 0; });
			this._oState.refresh();
			this._oState.setProperty("/dirty", true);
		},

		onAddSub: function () {
			var oLvl = this._level();
			if (!oLvl) { return; }
			oLvl.subs.push({ name: this._text("ctSubNew"), types: [] });
			this._oState.refresh();
			this.onLevelChange();
			MessageToast.show(this._text("ctSubAdded"));
		},

		onRemoveSub: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("ct").getObject(), oLvl = this._level();
			oLvl.subs = oLvl.subs.filter(function (s) { return s !== o; });
			this._oState.refresh();
			this.onLevelChange();
		},

		onAddLevel: function () {
			var aLevels = this._oState.getProperty("/levels");
			var nSeq = TypeModel.nextSeq(aLevels, (this._mFull[this._sSel] || {})._CabinetLevel);
			aLevels.push({ Seq: nSeq, LvlName: "", NamePattern: "", OpenMode: "M", Src: "", Inherit: true, DynAuth: false,
				SapMatch: false, metaList: [], subs: [], isNew: true });
			this._oState.setProperty("/dirty", true);
			this._selectLevel(aLevels.length - 1);
			MessageToast.show(this._text("ctLevelAdded"));
		},

		onRemoveLevel: function () {
			var aLevels = this._oState.getProperty("/levels");
			aLevels.splice(this._iLvl, 1);
			this._oState.setProperty("/dirty", true);
			this._selectLevel(this._iLvl);
		},

		/** @returns {object} düzey satırının sunucu alanları */
		_levelData: function (l) {
			return { LvlName: String(l.LvlName || "").trim(), NamePattern: String(l.NamePattern || "").trim(),
				Meta: TypeModel.joinMeta(l.metaList.map(function (m) { return m.name; })), OpenMode: l.OpenMode, Src: l.Src || "",
				Inherit: !!l.Inherit, DynAuth: !!l.DynAuth, SapMatch: !!l.SapMatch, AutoSub: TypeModel.stringifyAutoSub(l.subs) };
		},

		/** Değişiklikler tek taslakta: silinen düzeyler, metin, değişen ve yeni düzeyler. */
		_save: function () {
			var that = this, oHttp = this._http(), sTplId = this._sSel, oFull = this._mFull[sTplId] || {};
			var oTpl = this._oState.getProperty("/tpl"), aLevels = this._oState.getProperty("/levels"), sLang = this._lang();
			var aOld = oFull._CabinetLevel || [];
			var aDel = aOld.filter(function (o) { return !aLevels.some(function (l) { return !l.isNew && l.Seq === o.Seq; }); });
			var oTx = this._tx(oFull);
			var sText = String(oTpl.Text || "").trim(), sDescr = String(oTpl.Descr || "").trim();
			var bTx = sText !== (oTx.Text || oFull.Code) || sDescr !== (oTx.Descr || "");
			function draft(sSet, mKeys) {
				return that._entity(sSet, Object.assign({ TplId: sTplId }, mKeys, { IsActiveEntity: false }));
			}
			return oHttp.draftSave(this._entity("CabinetTpl", { TplId: sTplId, IsActiveEntity: true }), function (sDraft) {
				var aOps = [];
				aDel.forEach(function (o) {
					aOps.push(function () { return oHttp.del(draft("CabinetLevel", { Seq: o.Seq })); });
				});
				if (bTx && sText) {
					aOps.push(oTx.Lang === sLang ? function () {
						return oHttp.patch(draft("CabinetTplText", { Lang: sLang }), { Text: sText, Descr: sDescr });
					} : function () {
						return oHttp.post(sDraft + "/_CabinetTplTx", { Lang: sLang, Text: sText, Descr: sDescr });
					});
				}
				aLevels.forEach(function (l) {
					var oData = that._levelData(l);
					if (l.isNew) {
						aOps.push(function () {
							return oHttp.post(sDraft + "/_CabinetLevel", Object.assign({ Seq: l.Seq, Doctypes: "" }, oData));
						});
						return;
					}
					var o = aOld.filter(function (x) { return x.Seq === l.Seq; })[0] || {};
					var oPatch = {};
					LEVEL.forEach(function (k) {
						var vOld = typeof oData[k] === "boolean" ? !!o[k] : o[k] || "";
						if (oData[k] !== vOld) { oPatch[k] = oData[k]; }
					});
					if (Object.keys(oPatch).length) {
						aOps.push(function () { return oHttp.patch(draft("CabinetLevel", { Seq: l.Seq }), oPatch); });
					}
				});
				return aOps.reduce(function (p, fn) { return p.then(fn); }, Promise.resolve());
			});
		},

		/** Kaydedilmemiş değişiklik varsa kaydeder ve yeniden yükler. */
		_saveIfDirty: function () {
			if (!this._oState.getProperty("/dirty")) {
				return Promise.resolve();
			}
			return this._save().then(this._load.bind(this));
		},

		onSave: function () {
			var that = this;
			this._oState.setProperty("/saving", true);
			return this._save().then(function () {
				that._oState.setProperty("/saving", false);
				MessageToast.show(that._text("ctSaved"));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		_action: function (sName, oBody) {
			var oHttp = this._http();
			return oHttp.post(this._entity("CabinetTpl", { TplId: this._sSel, IsActiveEntity: true }) + "/" + oHttp._ns() + sName,
				oBody || {});
		},

		onValidate: function () {
			var that = this;
			this._oState.setProperty("/saving", true);
			return this._saveIfDirty().then(function () {
				return that._action("validate");
			}).then(function (o) {
				that._oState.setProperty("/saving", false);
				var aIssues = (o && o.value) || [];
				if (!aIssues.length) {
					MessageToast.show(that._text("ctValid"));
					return;
				}
				MessageBox.error(that._text("ctIssues", [String(aIssues.length)]) + "\n\n" + aIssues.map(function (i) {
					return "• " + i.Message;
				}).join("\n"));
			}).catch(this._fail.bind(this));
		},

		onPublish: function () {
			var that = this;
			this._oState.setProperty("/saving", true);
			return this._saveIfDirty().then(function () {
				return that._action("publish");
			}).then(function () {
				that._oState.setProperty("/saving", false);
				MessageToast.show(that._text("ctPublished"));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		onCopy: function () {
			var that = this;
			this._oState.setProperty("/saving", true);
			return this._saveIfDirty().then(function () {
				// Taslaklı BO'da factory action sonucu, ResultIsActiveEntity verilmezse taslak olur ve listede görünmez.
				return that._action("copy", { ResultIsActiveEntity: true });
			}).then(function (oNew) {
				that._oState.setProperty("/saving", false);
				that._sSel = oNew.TplId;
				that._iLvl = 0;
				MessageToast.show(that._text("ctCopied"));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		/** Boş şablon: kod sunucu sırası yerine zaman damgasından (T + 36 tabanında 8 karakter). */
		onNew: function () {
			var that = this, oHttp = this._http();
			var sCode = "T" + Date.now().toString(36).toUpperCase().slice(-8);
			var sName = this._text("ctNewName");
			this._oState.setProperty("/saving", true);
			return oHttp.post("CabinetTpl", { Code: sCode, _CabinetTplTx: [{ Lang: this._lang(), Text: sName, Descr: "" }] })
				.then(function (oDraft) {
					var sDraft = that._entity("CabinetTpl", { TplId: oDraft.TplId, IsActiveEntity: false });
					return oHttp.draftActivate(sDraft).catch(function (oError) {
						return oHttp.draftDiscard(sDraft).catch(function () { return null; }).then(function () { throw oError; });
					});
				}).then(function (oActive) {
					that._oState.setProperty("/saving", false);
					that._sSel = oActive.TplId;
					that._iLvl = 0;
					MessageToast.show(that._text("ctCreated"));
					return that._load();
				}).catch(this._fail.bind(this));
		}
	});
});
