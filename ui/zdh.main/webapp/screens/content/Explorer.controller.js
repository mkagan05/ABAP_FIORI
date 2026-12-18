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
	"./ExplorerModel"
], function (AuthBase, JSONModel, NumberFormat, MessageToast, MessageBox, ODataHttp, AppNav, ZipDownload, pill, ExplorerModel) {
	"use strict";

	var ACTIVE = "$filter=" + encodeURIComponent("IsActiveEntity eq true");
	var PAGE = 200;
	var ZIP_COUNT = 50, ZIP_BYTES = 200 * 1024 * 1024;
	var FLOW = "FlowInstance/com.sap.gateway.srvd.zui_dh_wf.v0001.startFlow";
	var MB = NumberFormat.getFloatInstance({ minFractionDigits: 1, maxFractionDigits: 1, groupingEnabled: true });
	// Görüntü durumu (Ruling 2) → zdh.lib pill kodu ve metin anahtarı. "İmzalı" (S) süzgeçte durur, belge eşleşmez.
	var STATUS = { A: ["archived", "exStA"], F: ["inflow", "exStF"], S: ["signed", "exStS"], D: ["draft", "exStD"],
		J: ["rejected", "exStJ"] };
	// Prototipin varsayılan koşul satırları: "Tutar >" ve "Koşul ekle" ile "Satıcı =".
	var DEFAULT_FIELD = "WRBTR", ADD_FIELD = "LIFNR";

	/**
	 * Belge gezgini (prototip "explorer", plan M7d Task 5): süzgeç kartı, indeks koşulu satırları, kayıtlı aramalar,
	 * sonuç tablosu (seçim, toplu indir, akış başlat, Excel). Arama sunucudadır (ZC_DH_SearchResult; görünürlük
	 * sunucuda süzülür). Kayıtlı aramalar ZUI_DH_COLLAB SavedSearch'tedir.
	 */
	return AuthBase.extend("zdh.main.screens.content.Explorer", {
		_sFragNs: "zdh.main.screens.content.",

		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, q: "", repo: "", type: "", sector: "", status: "",
				conds: [], condOpen: false, fieldOpts: [], repoOpts: [], typeOpts: [], sectorOpts: [], statusOpts: [], saved: [],
				rows: [], count: 0, countText: "", selCount: 0, newSearch: {} });
			this.getView().setModel(this._oState, "ex");
			this.getOwnerComponent().getRouter().getRoute("explorer").attachPatternMatched(this._onRoute, this);
		},

		_onRoute: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			var that = this;
			// Genel arama (?q=) yeni bir aramadır: önceki süzgeç ve koşullar temizlenir.
			var bFresh = oQuery.q !== undefined;
			if (bFresh) {
				var oFresh = ExplorerModel.applyCriteria({ q: String(oQuery.q) });
				Object.keys(oFresh).forEach(function (k) { that._oState.setProperty("/" + k, oFresh[k]); });
			}
			return this._options().then(function () {
				if (!that._oState.getProperty("/conds").length) { that._resetConds(); }
				that._loadSaved();
				return that._search();
			}).catch(this._fail.bind(this));
		},

		_service: function (sName) {
			this._mHttp = this._mHttp || {};
			if (!this._mHttp[sName]) {
				this._mHttp[sName] = new ODataHttp(this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/" + sName + "/uri"));
			}
			return this._mHttp[sName];
		},

		/** Seçenekler bir kez okunur: depo, tür (adı, akışı), sektör, aranabilir indeks alanları. */
		_options: function () {
			if (this._pOptions) { return this._pOptions; }
			var that = this, oHttp = this._http();
			function all(sPath) {
				return oHttp.get(sPath).then(function (o) { return o.value || []; }).catch(function () { return []; });
			}
			this._pOptions = Promise.all([
				all("Repo?" + ACTIVE + "&$top=500"),
				all("DocType?" + ACTIVE + "&$top=1000"),
				all("DocTypeName?$top=1000"),
				all("Org?$filter=" + encodeURIComponent("IsActiveEntity eq true and Kind eq 'S'") + "&$top=500"),
				all("OrgName?$top=5000"),
				all("DocTypeField?" + ACTIVE + "&$top=5000"),
				all("FieldName?$top=5000")
			]).then(function (a) {
				var sAll = that._text("exAll");
				var mTypeText = {}, mOrgText = {}, mFieldText = {};
				a[2].forEach(function (t) { mTypeText[t.Doctype] = t.Text; });
				a[4].forEach(function (t) { mOrgText[t.OrgId] = t.Text; });
				a[6].forEach(function (t) { mFieldText[t.Doctype + "/" + t.Fieldname] = t.Text; });
				that._mFlow = {};
				a[1].forEach(function (t) { that._mFlow[t.Doctype] = t.WfId || ""; });
				var aTypes = a[1].filter(function (t) { return t.Active !== false; }).map(function (t) { return t.Doctype; });
				that._oState.setProperty("/repoOpts", [{ key: "", text: sAll }].concat(a[0].map(function (r) {
					return { key: r.RepoId, text: r.RepoId + (r.Descr ? " · " + r.Descr : "") };
				})));
				that._oState.setProperty("/typeOpts", [{ key: "", text: sAll }].concat(aTypes.map(function (t) {
					return { key: t, text: mTypeText[t] || t };
				})));
				that._oState.setProperty("/sectorOpts", [{ key: "", text: sAll }].concat(a[3].map(function (o) {
					return { key: o.OrgId, text: mOrgText[o.OrgId] || o.Code };
				})));
				that._oState.setProperty("/statusOpts", [{ key: "", text: sAll }].concat(["A", "F", "S", "D", "J"].map(function (k) {
					return { key: k, text: that._text(STATUS[k][1]) };
				})));
				var aFields = a[5].filter(function (f) { return aTypes.indexOf(f.Doctype) >= 0; }).sort(function (x, y) {
					return aTypes.indexOf(x.Doctype) - aTypes.indexOf(y.Doctype);
				}).map(function (f) {
					return Object.assign({}, f, { Text: mFieldText[f.Doctype + "/" + f.Fieldname] || f.Fieldname });
				});
				var aOpts = ExplorerModel.fieldOptions(aFields);
				that._mFieldType = {};
				aOpts.forEach(function (o) { that._mFieldType[o.key] = o.ftype; });
				that._oState.setProperty("/fieldOpts", aOpts);
			});
			return this._pOptions;
		},

		_fieldKey: function (sPreferred) {
			var a = this._oState.getProperty("/fieldOpts");
			return a.some(function (o) { return o.key === sPreferred; }) ? sPreferred : (a[0] ? a[0].key : "");
		},

		_resetConds: function () {
			this._oState.setProperty("/conds", [{ field: this._fieldKey(DEFAULT_FIELD), op: ">", low: "", high: "", error: false }]);
		},

		/** @returns {object} ekran durumu (ölçüt alanları) */
		_criteria: function () {
			return ExplorerModel.criteria(this._oState.getData());
		},

		_search: function (bMore) {
			var that = this, oData = this._oState.getData();
			var oCond = ExplorerModel.conditionFilter(oData.conds, this._mFieldType || {});
			oData.conds.forEach(function (c, i) {
				that._oState.setProperty("/conds/" + i + "/error", oCond.errors.indexOf(i) >= 0);
			});
			if (oCond.errors.length) {
				this._oState.setProperty("/condOpen", true);
				MessageToast.show(this._text("exInvalidRows"));
				return Promise.resolve();
			}
			var sFilter = ExplorerModel.queryString(oData, oCond.json);
			var nSkip = bMore ? oData.rows.length : 0;
			var sPath = "SearchResult?$count=true&$top=" + PAGE + "&$skip=" + nSkip + "&$orderby=" + encodeURIComponent("CreatedAt desc") +
				(sFilter ? "&$filter=" + encodeURIComponent(sFilter) : "") +
				(oData.q.trim() ? "&$search=" + encodeURIComponent("\"" + oData.q.trim().replace(/"/g, "") + "\"") : "");
			this._oState.setProperty("/busy", true);
			var nReq = this._nReq = (this._nReq || 0) + 1;
			return this._http().get(sPath).then(function (o) {
				if (nReq !== that._nReq) { return; }   // yeni arama geldiyse eski yanıt yok sayılır
				var aRows = (o.value || []).map(that._row.bind(that));
				var aAll = bMore ? that._oState.getProperty("/rows").concat(aRows) : aRows;
				var nCount = o["@odata.count"] !== undefined ? Number(o["@odata.count"]) : aAll.length;
				that._oState.setProperty("/rows", aAll);
				that._oState.setProperty("/count", nCount);
				that._oState.setProperty("/countText", that._text("exCount", [String(nCount)]));
				that._oState.setProperty("/busy", false);
				if (!bMore) {
					that.byId("exTable").removeSelections(true);
					that._oState.setProperty("/selCount", 0);
				}
			}).catch(this._fail.bind(this));
		},

		_row: function (r) {
			var s = STATUS[r.DispStatus] || STATUS.A;
			var sMb = MB.format((Number(r.FileSize) || 0) / 1048576);
			return Object.assign({}, r, {
				sub: [r.FileFormat, this._text("exMb", [sMb])].filter(Boolean).join(" · "),
				typeSub: [r.DocType, r.RepoId].filter(Boolean).join(" · "),
				date: this._date(r.CreatedAt), sizeText: this._text("exMb", [sMb]),
				statusText: this._text(s[1]), statusState: pill.state(s[0])
			});
		},

		onSearch: function () {
			return this._search(false);
		},

		onMore: function () {
			return this._search(true);
		},

		onOpChange: function () {
			this._oState.refresh(true);
		},

		onAddCond: function () {
			var a = this._oState.getProperty("/conds").slice();
			a.push({ field: this._fieldKey(ADD_FIELD), op: "=", low: "", high: "", error: false });
			this._oState.setProperty("/conds", a);
			this._oState.setProperty("/condOpen", true);
		},

		onRemoveCond: function (oEvent) {
			var sPath = oEvent.getSource().getBindingContext("ex").getPath();
			var i = Number(sPath.split("/").pop());
			var a = this._oState.getProperty("/conds").slice();
			a.splice(i, 1);
			this._oState.setProperty("/conds", a);
			if (!a.length) { this._resetConds(); }
		},

		// ------------------------------------------------------------ kayıtlı aramalar
		_loadSaved: function () {
			var that = this, sMe = this.getOwnerComponent().getModel("view").getProperty("/uname");
			return this._service("collabService").get("SavedSearch?$orderby=CreatedAt&$top=200").then(function (o) {
				that._oState.setProperty("/saved", (o.value || []).map(function (r) {
					return Object.assign({}, r, { own: !!sMe && r.Uname === sMe });
				}));
			}).catch(function () {
				that._oState.setProperty("/saved", []);
			});
		},

		onSavedSearch: function (oEvent) {
			var oRow = oEvent.getSource().getBindingContext("ex").getObject();
			var oCrit = {};
			try { oCrit = JSON.parse(oRow.Criteria || "{}"); } catch (e) { oCrit = {}; }
			var oState = ExplorerModel.applyCriteria(oCrit);
			var that = this;
			Object.keys(oState).forEach(function (k) {
				if (k !== "conds") { that._oState.setProperty("/" + k, oState[k]); }
			});
			var aConds = oState.conds.map(function (c) { return Object.assign({ error: false }, c); });
			this._oState.setProperty("/conds", aConds);
			if (!aConds.length) { this._resetConds(); }
			this._oState.setProperty("/condOpen", aConds.some(function (c) { return !!c.low; }));
			return this._search(false);
		},

		onSaveSearch: function () {
			this._oState.setProperty("/newSearch", { name: "", shared: false, nameState: "None" });
			return this._dialog("SaveSearch").then(function (oDialog) { oDialog.open(); });
		},

		onSaveSearchOk: function () {
			var that = this, oNew = this._oState.getProperty("/newSearch");
			var sName = String(oNew.name || "").trim();
			if (!sName) {
				this._oState.setProperty("/newSearch/nameState", "Error");
				return Promise.resolve();
			}
			this._oState.setProperty("/saving", true);
			return this._service("collabService").post("SavedSearch", { Name: sName, Shared: !!oNew.shared,
				Criteria: JSON.stringify(this._criteria()) }).then(function () {
				that._oState.setProperty("/saving", false);
				return that._dialog("SaveSearch");
			}).then(function (oDialog) {
				oDialog.close();
				MessageToast.show(that._text("exSavedToast", [sName]));
				return that._loadSaved();
			}).catch(this._fail.bind(this));
		},

		onDeleteSaved: function (oEvent) {
			var that = this, oRow = oEvent.getSource().getBindingContext("ex").getObject();
			return this._service("collabService").del("SavedSearch(SrchId=" + oRow.SrchId + ")").then(function () {
				return that._loadSaved();
			}).catch(this._fail.bind(this));
		},

		// ------------------------------------------------------------ satırlar ve toplu işlemler
		onRowPress: function (oEvent) {
			AppNav.toDocument(oEvent.getSource().getBindingContext("ex").getProperty("DocId"));
		},

		onSelect: function () {
			this._oState.setProperty("/selCount", this.byId("exTable").getSelectedItems().length);
		},

		_selected: function () {
			return this.byId("exTable").getSelectedItems().map(function (o) { return o.getBindingContext("ex").getObject(); });
		},

		onUpload: function () {
			this.getOwnerComponent().navToItem("upload");
		},

		onZip: function () {
			var that = this, sUrl = this.getOwnerComponent().getManifestEntry("/sap.app/dataSources/mainService/uri");
			var aItems = this._selected().map(function (r) {
				var sExt = String(r.FileFormat || "").toLowerCase();
				return { name: String(r.Title || r.DocId).replace(/[\\/:*?"<>|]/g, "_") + (sExt ? "." + sExt : ""),
					url: sUrl + "VersionContent(DocId=" + r.DocId + ",VerNo=" + r.CurVer + ",Download=true)/Content",
					size: Number(r.FileSize) || 0 };
			});
			return ZipDownload.run({ items: aItems, maxCount: ZIP_COUNT, maxBytes: ZIP_BYTES,
				fileName: "DocHub-" + this._today() + ".zip" }).then(function (o) {
				MessageToast.show(that._text("exZipDone", [String(o.added), String(o.failed)]));
			}, function (oError) {
				MessageBox.warning(oError && oError.reason ? that._text("exZipLimit", [String(ZIP_COUNT), "200"]) : String(oError));
			});
		},

		/** Seçili her belge için türünün akışı başlatılır; akışsız tür ya da açık örnek (089) atlanır. */
		onStartFlow: function () {
			var that = this, oWf = this._service("wfService"), nStarted = 0, nSkipped = 0;
			return this._selected().reduce(function (p, r) {
				return p.then(function () {
					var sFlow = (that._mFlow || {})[r.DocType];
					if (!sFlow) { nSkipped++; return null; }
					return oWf.post(FLOW, { DocId: r.DocId, FlowId: sFlow }).then(function () { nStarted++; },
						function () { nSkipped++; });
				});
			}, Promise.resolve()).then(function () {
				MessageToast.show(that._text("exFlowDone", [String(nStarted), String(nSkipped)]));
				return that._search(false);
			});
		},

		onExcel: function () {
			var that = this;
			return new Promise(function (fnResolve) {
				sap.ui.require(["sap/ui/export/Spreadsheet"], function (Spreadsheet) {
					var oSheet = new Spreadsheet({
						workbook: { columns: [
							{ label: that._text("exColDoc"), property: "Title" },
							{ label: that._text("exColType"), property: "DocTypeText" },
							{ label: that._text("exType"), property: "DocType" },
							{ label: that._text("exRepo"), property: "RepoId" },
							{ label: that._text("exColSap"), property: "SapObj" },
							{ label: that._text("exObjKey"), property: "ObjKey" },
							{ label: that._text("exColOrg"), property: "OrgPath" },
							{ label: that._text("exColDate"), property: "date" },
							{ label: that._text("exColSize"), property: "sizeText" },
							{ label: that._text("exColStatus"), property: "statusText" }
						] },
						dataSource: that._oState.getProperty("/rows"),
						fileName: "DocHub-" + that._today() + ".xlsx",
						worker: false
					});
					oSheet.build().finally(function () {
						oSheet.destroy();
						fnResolve();
					});
				});
			});
		}
	});
});
