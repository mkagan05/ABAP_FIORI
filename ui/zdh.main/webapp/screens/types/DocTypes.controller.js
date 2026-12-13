sap.ui.define([
	"../auth/AuthBase",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/NumberFormat",
	"sap/m/MessageToast",
	"zdh/lib/ODataHttp",
	"./TypeModel"
], function (AuthBase, JSONModel, NumberFormat, MessageToast, ODataHttp, TypeModel) {
	"use strict";

	var ACTIVE = "$filter=" + encodeURIComponent("IsActiveEntity eq true");
	var YEARS = [5, 7, 10, 15, 30, 50];
	// Taslakta PATCH edilen başlık alanları (Text ayrı: _DocTypeTx).
	var HEAD = ["RepoId", "SapObj", "SapObjText", "Formats", "MaxMb", "MaxVersions", "RetentionMonths", "RetStart", "RetAction",
		"LegalBasis", "HoldAllowed", "WfId", "WfStart", "MuteAssign", "MuteSla", "NotifRet90"];
	var NUMBERS = { MaxMb: true, MaxVersions: true, RetentionMonths: true };
	var INT = NumberFormat.getIntegerInstance({ groupingEnabled: true });

	/**
	 * Belge türleri ve indeksler (prototip "doctypes"): sol liste, 4 KPI, İndeks alanları / Genel / Saklama ve imha /
	 * Akış ve bildirim sekmeleri. Kaydet tek taslakta (Edit → yazmalar → Activate; hata olursa taslak atılır).
	 * KPI'lar ZUI_DH_RPT RptQuality'den, akışlar ZUI_DH_WF Flow'dan okunur. Seçim listeleri FE yönetim sayfasında kalır.
	 */
	return AuthBase.extend("zdh.main.screens.types.DocTypes", {
		_sFragNs: "zdh.main.screens.types.",

		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, dirty: false, tab: "fields", types: [], cur: {}, fields: [],
				kpis: [], repos: [], flows: [], yearOpts: [], vlistOpts: [], newType: {}, newField: {} });
			this.getView().setModel(this._oState, "dt");
			this._sSel = "";
			this.getOwnerComponent().getRouter().getRoute("doctypes").attachPatternMatched(this._onRoute, this);
		},

		_onRoute: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			if (oQuery.id) { this._sSel = oQuery.id; }
			return this._load();
		},

		_service: function (sName) {
			this._mHttp = this._mHttp || {};
			if (!this._mHttp[sName]) {
				this._mHttp[sName] = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/" + sName + "/uri"));
			}
			return this._mHttp[sName];
		},

		_load: function () {
			var that = this, oHttp = this._http();
			function all(oSrv, sPath) {
				return oSrv.get(sPath).then(function (o) { return o.value || []; });
			}
			function opt(oSrv, sPath) {
				return all(oSrv, sPath).catch(function () { return []; });
			}
			this._oState.setProperty("/busy", true);
			return Promise.all([
				all(oHttp, "DocType?" + ACTIVE + "&$expand=_DocTypeField,_DocTypeTx,_DocTypeFieldTx&$top=1000"),
				opt(oHttp, "Repo?" + ACTIVE + "&$top=500"),
				opt(oHttp, "ValueListText?" + ACTIVE + "&$top=20000"),
				opt(oHttp, "ValueList?" + ACTIVE + "&$top=1000"),
				opt(this._service("rptService"), "RptQuality?$top=1000"),
				opt(this._service("wfService"), "Flow?$top=1000")
			]).then(function (a) {
				that._mFull = {};
				a[0].forEach(function (t) { that._mFull[t.Doctype] = t; });
				that._mQual = {};
				a[4].forEach(function (q) { that._mQual[q.Doctype] = q; });
				that._mList = that._listTexts(a[2]);
				that._oState.setProperty("/repos", a[1].map(function (r) {
					return { key: r.RepoId, text: r.RepoId + (r.Descr ? " · " + r.Descr : "") };
				}));
				that._oState.setProperty("/vlistOpts", [{ key: "", text: that._text("dtNoList") }].concat(a[3].map(function (v) {
					return { key: v.Vlist, text: v.Vlist };
				})));
				that._oState.setProperty("/flows", [{ key: "", text: that._text("dtFlowNone") }].concat(that._flowOpts(a[5])));
				var aTypes = a[0].map(function (t) {
					var q = that._mQual[t.Doctype] || {};
					return { Doctype: t.Doctype, Text: that._pickText(t._DocTypeTx) || t.Doctype, sub: t.Doctype + " · " + (t.RepoId || ""),
						count: q.DocCount || 0, countText: INT.format(q.DocCount || 0) };
				}).sort(function (x, y) { return y.count - x.count || String(x.Doctype).localeCompare(String(y.Doctype)); });
				that._oState.setProperty("/types", aTypes);
				that._oState.setProperty("/busy", false);
				var oSel = aTypes.filter(function (t) { return t.Doctype === that._sSel; })[0] || aTypes[0];
				that._select(oSel ? oSel.Doctype : "");
			}).catch(this._fail.bind(this));
		},

		/** @returns {object} Vlist → değer metinleri ("A, B, C"; arayüz dili, yoksa Türkçe, yoksa ilk) */
		_listTexts: function (aRows) {
			var that = this, mByCode = {}, m = {};
			aRows.forEach(function (r) {
				var k = r.Vlist + "|" + r.ValCode;
				(mByCode[k] = mByCode[k] || { Vlist: r.Vlist, texts: [] }).texts.push(r);
			});
			Object.keys(mByCode).forEach(function (k) {
				var o = mByCode[k];
				(m[o.Vlist] = m[o.Vlist] || []).push(that._pickText(o.texts));
			});
			Object.keys(m).forEach(function (k) { m[k] = m[k].join(", "); });
			return m;
		},

		/** Akış başına son sürüm: "<ad> · v<sürüm>". */
		_flowOpts: function (aFlows) {
			var m = {};
			aFlows.forEach(function (f) {
				if (!m[f.FlowId] || f.Ver > m[f.FlowId].Ver) { m[f.FlowId] = f; }
			});
			return Object.keys(m).sort().map(function (k) {
				return { key: k, text: m[k].Name + " · v" + m[k].Ver };
			});
		},

		_select: function (sDoctype) {
			var that = this;
			this._sSel = sDoctype;
			this.byId("dtList").getItems().forEach(function (oItem) {
				oItem.setSelected(oItem.getBindingContext("dt").getProperty("Doctype") === sDoctype);
			});
			var oFull = this._mFull[sDoctype];
			if (!oFull) {
				this._oState.setProperty("/cur", {});
				this._oState.setProperty("/fields", []);
				this._oState.setProperty("/kpis", []);
				return;
			}
			var nYears = TypeModel.retYears(oFull.RetentionMonths);
			var aYears = YEARS.indexOf(nYears) < 0 ? YEARS.concat([nYears]).sort(function (x, y) { return x - y; }) : YEARS;
			this._oState.setProperty("/yearOpts", aYears.map(function (n) {
				return { key: String(n), text: that._text("dtKpiYears", [String(n)]) };
			}));
			this._oState.setProperty("/cur", Object.assign({}, oFull, {
				Text: this._pickText(oFull._DocTypeTx) || oFull.Doctype, years: String(nYears),
				WfId: oFull.WfId || "", WfStart: oFull.WfStart || "M", RetStart: oFull.RetStart || "D", RetAction: oFull.RetAction || "R",
				MaxMb: String(oFull.MaxMb || 0), MaxVersions: String(oFull.MaxVersions || 0),
				notifAssign: !oFull.MuteAssign, notifSla: !oFull.MuteSla, NotifRet90: !!oFull.NotifRet90
			}));
			this._oState.setProperty("/fields", (oFull._DocTypeField || []).slice().sort(function (x, y) {
				return (x.Seq || 0) - (y.Seq || 0);
			}).map(function (f) {
				return that._fieldRow(f, that._pickText((oFull._DocTypeFieldTx || []).filter(function (t) {
					return t.Fieldname === f.Fieldname;
				})) || f.Fieldname, false);
			}));
			this._renumber();
			this._oState.setProperty("/dirty", false);
		},

		_fieldRow: function (f, sName, bNew) {
			return { Fieldname: f.Fieldname, Ftype: f.Ftype || "C", Flen: Number(f.Flen) || 0, Required: !!f.Required,
				Searchable: !!f.Searchable, SapSrc: f.SapSrc || "", Vlist: f.Vlist || "", Seq: f.Seq || 0, name: sName,
				typeText: TypeModel.ftypeText(f.Ftype), listText: f.Vlist ? this._mList[f.Vlist] || f.Vlist : "—", isNew: bNew };
		},

		/** Sıra numaraları ve KPI'lar (alan sayısı ekrandaki listeden). */
		_renumber: function () {
			var aFields = this._oState.getProperty("/fields");
			aFields.forEach(function (f, i) { f.no = i + 1; });
			this._oState.setProperty("/fields", aFields.slice());
			this._kpis();
		},

		_kpis: function () {
			var oCur = this._oState.getProperty("/cur");
			var o = TypeModel.kpis({ RepoId: oCur.RepoId, RetentionMonths: Number(oCur.years) * 12 },
				this._oState.getProperty("/fields"), this._mQual[oCur.Doctype] || null);
			var sFrom = { A: "dtKpiFromArc", E: "dtKpiFromCtr" }[oCur.RetStart] || "dtKpiFromDoc";
			this._oState.setProperty("/kpis", [
				{ label: this._text("dtKpiDocs"), value: INT.format(o.docs), note: this._text("dtKpiRepo", [o.repo]), tone: "None" },
				{ label: this._text("dtKpiFields"), value: String(o.fields), note: this._text("dtKpiRequired", [String(o.required)]),
					tone: "None" },
				{ label: this._text("dtKpiMissing"), value: INT.format(o.missing), note: this._text("dtKpiRatio", [o.ratio]),
					tone: o.state },
				{ label: this._text("dtKpiRet"), value: this._text("dtKpiYears", [String(o.years)]), note: this._text(sFrom),
					tone: "None" }
			]);
		},

		onTypeSelect: function (oEvent) {
			this._select(oEvent.getParameter("listItem").getBindingContext("dt").getProperty("Doctype"));
		},

		onDirty: function () {
			this._oState.setProperty("/dirty", true);
			this._kpis();
		},

		onLists: function () {
			this.getOwnerComponent().navToAdminPath("ValueList");
		},

		/** İş planlanır, burada çalışmaz: ZDH_INDEX_JOB SM36'da her gece 01:00 (kurulum §20). */
		onRebuild: function () {
			MessageToast.show(this._text("dtRebuildDone"));
		},

		/** ZCL_DH_DTYPE_SUGGEST: SAP nesnesinin tablosundan tanımlı olmayan en çok 3 alan; satır olarak eklenir. */
		onSuggest: function () {
			var that = this, oHttp = this._http(), oCur = this._oState.getProperty("/cur");
			var sObj = String(oCur.SapObj || "").trim().toUpperCase();
			if (!sObj) {
				MessageToast.show(this._text("dtSuggestNoObj"));
				return undefined;
			}
			function lit(s) { return "'" + String(s).replace(/'/g, "''") + "'"; }
			return oHttp.get("DocType/" + oHttp._ns() + "suggestFields(SapObj=" + encodeURIComponent(lit(sObj)) + ",Doctype=" +
				encodeURIComponent(lit(oCur.Doctype)) + ")").then(function (o) {
				var aFields = that._oState.getProperty("/fields");
				var aNew = (o.value || []).filter(function (f) {
					return !aFields.some(function (x) { return x.Fieldname === f.Fieldname; });
				});
				var nSeq = that._maxSeq();
				aNew.forEach(function (f) {
					nSeq += 10;
					aFields.push(that._fieldRow(Object.assign({}, f, { Seq: nSeq }), f.Fieldname, true));
				});
				that._oState.setProperty("/fields", aFields);
				if (aNew.length) { that._oState.setProperty("/dirty", true); }
				that._renumber();
				MessageToast.show(that._text("dtSuggestDone", [sObj, String(aNew.length)]));
			}).catch(this._fail.bind(this));
		},

		_maxSeq: function () {
			return this._oState.getProperty("/fields").reduce(function (n, f) { return Math.max(n, f.Seq || 0); }, 0);
		},

		onAddField: function () {
			this._oState.setProperty("/newField", { name: "", tech: "", type: "C", len: "10", src: "", vlist: "", req: false,
				srch: true, nameState: "None", techState: "None" });
			return this._dialog("NewField").then(function (oDialog) { oDialog.open(); });
		},

		onFieldSave: function (oEvent) {
			var oDialog = oEvent.getSource().getParent(), o = this._oState.getProperty("/newField");
			var sName = String(o.name || "").trim(), sTech = String(o.tech || "").trim().toUpperCase();
			var aFields = this._oState.getProperty("/fields");
			this._oState.setProperty("/newField/nameState", sName ? "None" : "Error");
			this._oState.setProperty("/newField/techState", sTech ? "None" : "Error");
			if (!sName || !sTech) {
				MessageToast.show(this._text("dtFieldMissing"));
				return;
			}
			if (aFields.some(function (f) { return f.Fieldname === sTech; })) {
				this._oState.setProperty("/newField/techState", "Error");
				MessageToast.show(this._text("dtFieldExists"));
				return;
			}
			aFields.push(this._fieldRow({ Fieldname: sTech, Ftype: o.type, Flen: Number(o.len) || 0, Required: !!o.req,
				Searchable: !!o.srch, SapSrc: String(o.src || "").trim().toUpperCase(), Vlist: o.vlist, Seq: this._maxSeq() + 10 },
			sName, true));
			this._oState.setProperty("/fields", aFields);
			this._oState.setProperty("/dirty", true);
			this._renumber();
			oDialog.close();
			MessageToast.show(this._text("dtFieldAdded"));
		},

		onRemoveField: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("dt").getObject();
			this._oState.setProperty("/fields", this._oState.getProperty("/fields").filter(function (f) { return f !== o; }));
			this._oState.setProperty("/dirty", true);
			this._renumber();
		},

		/** Ekrandaki başlık → etkin kayıttan farklı alanlar. */
		_headPatch: function (oFull, oCur) {
			var oTarget = Object.assign({}, oCur, {
				RetentionMonths: Number(oCur.years) === TypeModel.retYears(oFull.RetentionMonths) ? oFull.RetentionMonths :
					Number(oCur.years) * 12,
				MuteAssign: !oCur.notifAssign, MuteSla: !oCur.notifSla, SapObj: String(oCur.SapObj || "").trim().toUpperCase(),
				Formats: String(oCur.Formats || "").replace(/\s+/g, "").toLowerCase()
			});
			var oPatch = {};
			HEAD.forEach(function (k) {
				var v = NUMBERS[k] ? Number(oTarget[k]) || 0 : oTarget[k];
				var vOld = NUMBERS[k] ? Number(oFull[k]) || 0 : oFull[k];
				if (typeof vOld === "boolean" || typeof v === "boolean") {
					v = !!v;
					vOld = !!vOld;
				} else if (!NUMBERS[k]) {
					v = v || "";
					vOld = vOld || "";
				}
				if (v !== vOld) { oPatch[k] = v; }
			});
			return oPatch;
		},

		onSave: function () {
			var that = this, oHttp = this._http(), sDoctype = this._sSel, oFull = this._mFull[sDoctype] || {};
			var oCur = this._oState.getProperty("/cur"), aFields = this._oState.getProperty("/fields"), sLang = this._lang();
			var oPatch = this._headPatch(oFull, oCur);
			var sText = String(oCur.Text || "").trim();
			var oTx = (oFull._DocTypeTx || []).filter(function (t) { return t.Lang === sLang; })[0];
			var bText = sText && sText !== (this._pickText(oFull._DocTypeTx) || oFull.Doctype);
			var oOps = TypeModel.fieldOps(oFull._DocTypeField || [], aFields);
			var aDel = oOps.del, aAdd = oOps.add, aUpd = oOps.upd;
			var aFieldTx = oFull._DocTypeFieldTx || [];
			function draft(sSet, mKeys) {
				return that._entity(sSet, Object.assign({ Doctype: sDoctype }, mKeys, { IsActiveEntity: false }));
			}
			this._oState.setProperty("/saving", true);
			return oHttp.draftSave(this._entity("DocType", { Doctype: sDoctype, IsActiveEntity: true }), function (sDraft) {
				var aOps = [];
				aDel.forEach(function (f) {
					aFieldTx.filter(function (t) { return t.Fieldname === f.Fieldname; }).forEach(function (t) {
						aOps.push(function () { return oHttp.del(draft("DocTypeFieldText", { Fieldname: t.Fieldname, Lang: t.Lang })); });
					});
					aOps.push(function () { return oHttp.del(draft("DocTypeField", { Fieldname: f.Fieldname })); });
				});
				if (Object.keys(oPatch).length) {
					aOps.push(function () { return oHttp.patch(sDraft, oPatch); });
				}
				if (bText) {
					aOps.push(oTx ? function () { return oHttp.patch(draft("DocTypeText", { Lang: sLang }), { Text: sText }); } :
						function () { return oHttp.post(sDraft + "/_DocTypeTx", { Lang: sLang, Text: sText }); });
				}
				aAdd.forEach(function (f) {
					aOps.push(function () {
						return oHttp.post(sDraft + "/_DocTypeField", { Fieldname: f.Fieldname, Ftype: f.Ftype, Flen: f.Flen,
							Required: f.Required, Searchable: f.Searchable, SapSrc: f.SapSrc, Vlist: f.Vlist, Seq: f.Seq });
					});
					aOps.push(function () {
						return oHttp.post(sDraft + "/_DocTypeFieldTx", { Fieldname: f.Fieldname, Lang: sLang, Text: f.name });
					});
				});
				oOps.readd.forEach(function (f) {
					aOps.push(function () {
						return oHttp.patch(draft("DocTypeField", { Fieldname: f.Fieldname }), { Ftype: f.Ftype, Flen: f.Flen,
							Required: f.Required, Searchable: f.Searchable, SapSrc: f.SapSrc, Vlist: f.Vlist, Seq: f.Seq });
					});
					var bTx = aFieldTx.some(function (t) { return t.Fieldname === f.Fieldname && t.Lang === sLang; });
					aOps.push(bTx ? function () {
						return oHttp.patch(draft("DocTypeFieldText", { Fieldname: f.Fieldname, Lang: sLang }), { Text: f.name });
					} : function () {
						return oHttp.post(sDraft + "/_DocTypeFieldTx", { Fieldname: f.Fieldname, Lang: sLang, Text: f.name });
					});
				});
				aUpd.forEach(function (f) {
					aOps.push(function () {
						return oHttp.patch(draft("DocTypeField", { Fieldname: f.Fieldname }), { Required: f.Required,
							Searchable: f.Searchable });
					});
				});
				return aOps.reduce(function (p, fn) { return p.then(fn); }, Promise.resolve());
			}).then(function () {
				that._oState.setProperty("/saving", false);
				MessageToast.show(that._text("dtSaved"));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		onNew: function () {
			var aRepos = this._oState.getProperty("/repos");
			this._oState.setProperty("/newType", { code: "", name: "", repo: aRepos[0] ? aRepos[0].key : "", codeState: "None",
				nameState: "None" });
			return this._dialog("NewDocType").then(function (oDialog) { oDialog.open(); });
		},

		onNewSave: function (oEvent) {
			var that = this, oDialog = oEvent.getSource().getParent(), oHttp = this._http();
			var o = this._oState.getProperty("/newType");
			var sCode = String(o.code || "").trim().toUpperCase(), sName = String(o.name || "").trim();
			var bCode = /^[ZY][A-Z0-9_]{1,9}$/.test(sCode);
			this._oState.setProperty("/newType/codeState", bCode ? "None" : "Error");
			this._oState.setProperty("/newType/nameState", sName ? "None" : "Error");
			if (!bCode || !sName || !o.repo) {
				MessageToast.show(this._text("dtNewMissing"));
				return undefined;
			}
			this._oState.setProperty("/saving", true);
			return oHttp.post("DocType", { Doctype: sCode, RepoId: o.repo, _DocTypeTx: [{ Lang: this._lang(), Text: sName }] })
				.then(function () {
					var sDraft = that._entity("DocType", { Doctype: sCode, IsActiveEntity: false });
					return oHttp.draftActivate(sDraft).catch(function (oError) {
						return oHttp.draftDiscard(sDraft).catch(function () { return null; }).then(function () { throw oError; });
					});
				}).then(function () {
					that._oState.setProperty("/saving", false);
					oDialog.close();
					that._sSel = sCode;
					MessageToast.show(that._text("dtCreated", [sName]));
					return that._load();
				}).catch(this._fail.bind(this));
		}
	});
});
