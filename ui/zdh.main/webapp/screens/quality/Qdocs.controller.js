sap.ui.define([
	"./QualityBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"./QualityModel",
	"zdh/lib/ODataHttp",
	"zdh/main/model/Once"
], function (QualityBase, JSONModel, MessageToast, QualityModel, ODataHttp, Once) {
	"use strict";

	var KINDS = ["R", "U", "K"];

	/**
	 * Kontrollü dokümanlar (prototip "qdocs", plan M6): Tümü / Yürürlükte / Hazırlık-revizyon / Yürürlükten kalktı
	 * sekmeli ana liste, ayrıntı ve durum eylemleri (yürürlüğe al, revizyon başlat, gözden geçirildi, hatırlat,
	 * kaldır), revizyon geçmişi ve dağıtım listesi, yeni kayıt ve Excel. Veri ZUI_DH_QM.
	 */
	return QualityBase.extend("zdh.main.screens.quality.Qdocs", {
		onInit: function () {
			this._oState = new JSONModel({
				busy: false, saving: false, tab: "all", docs: [], rows: [], selId: "", sel: {}, selRow: {}, subTab: "rev",
				revs: [], dist: [], distEditable: false, picks: [], roles: [], orgs: [], users: [], whoOptions: [],
				cats: QualityModel.catOptions(this._text.bind(this)), rel: {}, wd: {}, nw: {}, distForm: {}, err: {}
			});
			this.getView().setModel(this._oState, "qd");
			this.getOwnerComponent().getRouter().getRoute("qdocs").attachPatternMatched(this._onMatched, this);
		},

		_onMatched: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			var that = this, oHttp = this._http(), oState = this._oState;
			if (!this._pLookups) {
				this._pLookups = Promise.all([
					oHttp.get("DocPick?$top=1000&$orderby=Title"),
					oHttp.get("RoleName?$top=1000&$orderby=Text"),
					oHttp.get("OrgName?$top=1000&$orderby=Text"),
					oHttp.get("UserName?$top=1000&$orderby=Name")
				]).then(function (a) {
					oState.setProperty("/allPicks", a[0].value || []);
					oState.setProperty("/roles", a[1].value || []);
					oState.setProperty("/orgs", a[2].value || []);
					oState.setProperty("/users", a[3].value || []);
				});
			}
			oState.setProperty("/busy", true);
			return this._pLookups.then(function () {
				return that._refresh(that._guid(oQuery.id));
			}).catch(function (e) {
				that._pLookups = null;
				that._fail(e);
			});
		},

		/** Listeyi yeniden okur; sId (yoksa seçili) seçilir. Seçilen sekmede yoksa sekme Tümü olur. */
		_refresh: function (sId) {
			var that = this, oState = this._oState;
			oState.setProperty("/busy", true);
			return this._http().get(QualityModel.DOC_PATH).then(function (o) {
				oState.setProperty("/docs", o.value || []);
				var sSel = sId || oState.getProperty("/selId");
				that._rebuild();
				var aRows = oState.getProperty("/rows");
				if (sId && !aRows.some(function (r) { return r.id === sId; })) {
					oState.setProperty("/tab", "all");
					that._rebuild();
					aRows = oState.getProperty("/rows");
				}
				oState.setProperty("/busy", false);
				return that._select(aRows.some(function (r) { return r.id === sSel; }) ? sSel : (aRows[0] && aRows[0].id));
			});
		},

		_rebuild: function () {
			var that = this, oState = this._oState;
			oState.setProperty("/rows", QualityModel.docRows(oState.getProperty("/docs"), oState.getProperty("/tab"),
				this._text.bind(this)).map(function (r) {
				return Object.assign(r, { valueState: that.VALUE_STATE[r.state] });
			}));
		},

		_select: function (sId) {
			var that = this, oState = this._oState, fnText = this._text.bind(this);
			var oDoc = oState.getProperty("/docs").filter(function (d) { return d.QdocId === sId; })[0];
			oState.setProperty("/selId", oDoc ? sId : "");
			oState.setProperty("/sel", oDoc || {});
			oState.setProperty("/selRow", oDoc ? oState.getProperty("/rows").filter(function (r) { return r.id === sId; })[0] || {} : {});
			oState.setProperty("/distEditable", !!oDoc && !!oDoc.CanEdit && oDoc.Status !== "W");
			if (!oDoc) {
				oState.setProperty("/revs", []);
				oState.setProperty("/dist", []);
				return Promise.resolve();
			}
			var oHttp = this._http();
			return Promise.all([
				oHttp.get("QRev?$filter=" + encodeURIComponent("QdocId eq " + sId) + "&$orderby=Rev%20desc&$top=100"),
				oHttp.get("QDoc(" + sId + ")/_Dist?$top=1000")
			]).then(function (a) {
				if (oState.getProperty("/selId") !== sId) {
					return;
				}
				oState.setProperty("/revs", (a[0].value || []).map(function (r) {
					return Object.assign({}, r, { revText: fnText("qdRev", [r.Rev]), from: that._date(r.EffFrom),
						Summary: QualityModel.revSummary(r.Summary, fnText),
						to: r.EffTo ? that._date(r.EffTo) : "—" });
				}));
				oState.setProperty("/dist", (a[1].value || []).map(function (r) {
					return Object.assign({}, r, { kindText: fnText("qdDistKind" + r.Kind) });
				}));
			}).catch(this._fail.bind(this));
		},

		_sel: function () {
			return this._oState.getProperty("/sel");
		},

		onTab: function () {
			var oState = this._oState;
			this._rebuild();
			var aRows = oState.getProperty("/rows"), sSel = oState.getProperty("/selId");
			this._select(aRows.some(function (r) { return r.id === sSel; }) ? sSel : (aRows[0] && aRows[0].id));
		},

		onSelect: function (oEvent) {
			var oItem = oEvent.getParameter("listItem");
			this._select(oItem.getBindingContext("qd").getProperty("id"));
		},

		onFieldChange: function (oEvent) {
			var oSource = oEvent.getSource();
			if (oSource.getValueState() === "Error") {
				oSource.setValueState("None");
			}
		},

		onOpenDoc: function () {
			this.getOwnerComponent().toDocument(this._sel().DocId);
		},

		onOpenCr: function () {
			this.getOwnerComponent().getRouter().navTo("qcr", { "?query": { id: this._short(this._sel().CrId) } });
		},

		/** Bağlı eylem; ardından liste ve seçili kayıt yenilenir. */
		_act: function (sAction, oBody) {
			var that = this, oDoc = this._sel(), oState = this._oState;
			// Çift tıklama ikinci isteği göndermesin (hatırlatma iki kez gitmesin, ikinci istek 412 almasın).
			return Once.run(this, "act", function () {
				oState.setProperty("/saving", true);
				// C10: okunan sürüm (ETag) gönderilir; başkası arada değiştirdiyse sunucu 412 verir.
				var sETag = ODataHttp.etag(oDoc);
				return that._http().post("QDoc(" + oDoc.QdocId + ")/" + that.NS + sAction, oBody || {}, sETag).then(function (oResult) {
					oState.setProperty("/saving", false);
					return that._refresh(oDoc.QdocId).then(function () {
						return oResult;
					});
				});
			});
		},

		onStartRev: function () {
			var that = this;
			this._act("startRevision").then(function () {
				MessageToast.show(that._text("qdRevStarted"));
			}).catch(this._fail.bind(this));
		},

		onReviewed: function () {
			var that = this;
			this._act("reviewed").then(function () {
				MessageToast.show(that._text("qdReviewedDone", [that._date(that._sel().NextReview)]));
			}).catch(this._fail.bind(this));
		},

		onRemind: function () {
			var that = this;
			this._act("remind").then(function (o) {
				MessageToast.show(that._text("qdReminded", [o.ItemCount]));
			}).catch(this._fail.bind(this));
		},

		onSendReview: function () {
			this.getOwnerComponent().getRouter().navTo("review", { "?query": { d: this._sel().DocId } });
		},

		onRelease: function () {
			this._oState.setProperty("/rel", { EffDate: this._today(), Summary: "" });
			this._oState.setProperty("/err", {});
			this._dialog("Release").then(function (o) { o.open(); });
		},

		onRelOk: function (oEvent) {
			var that = this, oState = this._oState, o = oState.getProperty("/rel"), oDialog = oEvent.getSource().getParent();
			var sSummary = (o.Summary || "").trim();
			oState.setProperty("/err", { EffDate: o.EffDate ? "None" : "Error", Summary: sSummary ? "None" : "Error" });
			if (!o.EffDate || !sSummary) {
				return;
			}
			oDialog.close();
			this._act("release", { EffDate: o.EffDate, Summary: sSummary }).then(function (oResult) {
				var nCount = Number(oResult && oResult.ItemCount) || 0, sRev = that._sel().Rev;
				MessageToast.show(nCount ? that._text("qdReleased", [sRev, nCount]) : that._text("qdReleasedNoAck", [sRev]));
				that.getOwnerComponent().getEventBus().publish("zdh", "ackChanged");
			}).catch(this._fail.bind(this));
		},

		onWithdraw: function () {
			this._oState.setProperty("/wd", { Note: "" });
			this._oState.setProperty("/err", {});
			this._dialog("Withdraw").then(function (o) { o.open(); });
		},

		onWdOk: function (oEvent) {
			var that = this, oState = this._oState, sNote = (oState.getProperty("/wd/Note") || "").trim();
			if (!sNote) {
				oState.setProperty("/err/Note", "Error");
				return;
			}
			var sCode = this._sel().Code;
			oEvent.getSource().getParent().close();
			this._act("withdraw", { Note: sNote }).then(function () {
				MessageToast.show(that._text("qdWithdrawn", [sCode]));
			}).catch(this._fail.bind(this));
		},

		onNew: function () {
			var oState = this._oState;
			var mLinked = {};
			oState.getProperty("/docs").forEach(function (d) { mLinked[d.DocId] = true; });
			var aPicks = (oState.getProperty("/allPicks") || []).filter(function (p) { return !mLinked[p.DocId]; });
			oState.setProperty("/picks", aPicks);
			oState.setProperty("/nw", { DocId: aPicks[0] ? aPicks[0].DocId : "", Code: "", Cat: "PR", ProcCode: "", ReviewMonths: 12,
				AckReq: true, hint: QualityModel.codeHint("PR") });
			oState.setProperty("/err", {});
			this._dialog("NewDoc").then(function (o) { o.open(); });
		},

		onNewCat: function () {
			this._oState.setProperty("/nw/hint", QualityModel.codeHint(this._oState.getProperty("/nw/Cat")));
		},

		onNewOk: function (oEvent) {
			var that = this, oState = this._oState, o = oState.getProperty("/nw"), oDialog = oEvent.getSource().getParent();
			var sCode = (o.Code || "").trim().toUpperCase();
			oState.setProperty("/err", { Code: sCode ? "None" : "Error", DocId: o.DocId ? "None" : "Error" });
			if (!sCode || !o.DocId) {
				return;
			}
			oState.setProperty("/saving", true);
			this._http().post("QDoc", { Code: sCode, DocId: o.DocId, Cat: o.Cat, ProcCode: o.ProcCode || "",
				ReviewMonths: Number(o.ReviewMonths) || 12, AckReq: !!o.AckReq }).then(function (oNew) {
				oState.setProperty("/saving", false);
				oDialog.close();
				MessageToast.show(that._text("qdCreated"));
				oState.setProperty("/tab", "all");
				return that._refresh(oNew.QdocId);
			}).catch(this._fail.bind(this));
		},

		onExcel: function () {
			var that = this, oState = this._oState, fnText = this._text.bind(this);
			sap.ui.require(["sap/ui/export/Spreadsheet"], function (Spreadsheet) {
				var oSheet = new Spreadsheet({
					workbook: { columns: [
						{ label: fnText("qdColCode"), property: "code" }, { label: fnText("qdColDoc"), property: "title" },
						{ label: fnText("qdProcL"), property: "proc" }, { label: fnText("qdColCat"), property: "cat" },
						{ label: fnText("qdColRev"), property: "rev" }, { label: fnText("qdColStatus"), property: "statusText" },
						{ label: fnText("qdColEff"), property: "eff" }, { label: fnText("qdColNext"), property: "next" }
					].map(function (c) { return Object.assign(c, { type: "String" }); }) },
					dataSource: oState.getProperty("/rows"),
					fileName: fnText("navQDocs") + ".xlsx"
				});
				oSheet.build().then(function () {
					MessageToast.show(that._text("qdExcelDone"));
				}).finally(function () {
					oSheet.destroy();
				});
			});
		},

		// ------------------------------------------------------------ dağıtım listesi
		_whoOptions: function (sKind) {
			var oState = this._oState, hex = function (s) { return String(s).replace(/-/g, "").toUpperCase(); };
			switch (sKind) {
				case "R": return oState.getProperty("/roles").map(function (r) { return { key: hex(r.RoleId), text: r.Text }; });
				case "U": return oState.getProperty("/orgs").map(function (r) { return { key: hex(r.OrgId), text: r.Text }; });
				default: return oState.getProperty("/users").map(function (r) { return { key: r.Uname, text: r.Name }; });
			}
		},

		onDistAdd: function () {
			var oState = this._oState;
			oState.setProperty("/distForm", { Kind: KINDS[0], Who: "", AckReq: true });
			oState.setProperty("/whoOptions", this._whoOptions(KINDS[0]));
			oState.setProperty("/err", {});
			this._dialog("Dist").then(function (o) { o.open(); });
		},

		onDistKind: function () {
			var oState = this._oState;
			oState.setProperty("/distForm/Who", "");
			oState.setProperty("/whoOptions", this._whoOptions(oState.getProperty("/distForm/Kind")));
		},

		onDistOk: function (oEvent) {
			var that = this, oState = this._oState, o = oState.getProperty("/distForm"), oDialog = oEvent.getSource().getParent();
			var sId = this._sel().QdocId;
			if (!o.Who) {
				oState.setProperty("/err/Who", "Error");
				return;
			}
			oState.setProperty("/saving", true);
			// Dağıtım satırı ebeveynin ETag'ini değiştirir: doküman yeniden okunmazsa sonraki eylem 412 alır.
			return this._http().post("QDoc(" + sId + ")/_Dist", { Kind: o.Kind, Who: o.Who, AckReq: !!o.AckReq }).then(function () {
				oState.setProperty("/saving", false);
				oDialog.close();
				MessageToast.show(that._text("qdDistAdded"));
				oState.setProperty("/subTab", "dist");
				return that._refresh(sId);
			}).catch(this._fail.bind(this));
		},

		onDistDel: function (oEvent) {
			var that = this, r = oEvent.getSource().getBindingContext("qd").getObject();
			return this._http().del("QDist(QdocId=" + r.QdocId + ",DistId=" + r.DistId + ")").then(function () {
				MessageToast.show(that._text("qdDistDeleted"));
				return that._refresh(r.QdocId);
			}).catch(this._fail.bind(this));
		}
	});
});
