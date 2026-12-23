sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/ui/model/Sorter",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"sap/m/Dialog",
	"sap/m/Button",
	"sap/m/FormattedText",
	"sap/m/Text",
	"sap/m/VBox",
	"zdh/lib/OfficeEditor",
	"zdh/lib/textDiff",
	"zdh/main/model/WfApi",
	"./ReviewModel"
], function (Controller, JSONModel, Filter, FilterOperator, Sorter, DateFormat, MessageToast, MessageBox, Dialog, Button,
	FormattedText, Text, VBox, OfficeEditor, textDiff, WfApi, ReviewModel) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var DATE = DateFormat.getDateTimeInstance({ pattern: "dd.MM.yyyy HH:mm" });
	// Düzenleyici kapandıktan sonra OnlyOffice kaydının sürüme dönmesi beklenir (EditSession düşene kadar).
	var WAIT_MS = 30000, POLL_MS = 1000;

	function fmtDate(v) {
		var o = v instanceof Date ? v : new Date(v);
		return isNaN(o.getTime()) ? "" : DATE.format(o);
	}
	function delay(iMs) {
		return new Promise(function (resolve) { setTimeout(resolve, iMs); });
	}

	/**
	 * Belge inceleme (prototip "review", M4 Task 11): akış adımları, sözleşme metni değişiklik izleme işaretleriyle,
	 * yazar renkli değişiklik listesi (kabul/ret), sürümler ve karşılaştırma, nihai sürüm kuralları.
	 * * "review" açık inceleme görevlerini listeler; "review?d=<belge>&t=<görev>" belgeyi açar; "&cmp=<sürüm>" karşılaştırmayı açar.
	 * Kararlaştırılan değişiklikler sunucuda yeni ara sürüme taşınmaz; ekranda yerel olarak işaretli kalır.
	 */
	return Controller.extend("zdh.main.screens.review.Review", {
		onInit: function () {
			this.getView().setModel(new JSONModel(this._blank()), "rv");
			this._mState = {};
			this.getOwnerComponent().getRouter().getRoute("review").attachPatternMatched(this._onMatched, this);
		},

		_blank: function () {
			return {
				mode: "list", busy: false, tasks: [], docId: "", taskId: "", title: "", flowChip: "", pendingText: "",
				pending: 0, steps: [], paras: [], changes: [], versions: [], cmpVersions: [], cmpA: "", cmpB: "",
				rules: [], show: true, noTask: false, canAct: false, editing: false
			};
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},
		_rv: function () {
			return this.getView().getModel("rv");
		},
		_model: function (sName) {
			return this.getOwnerComponent().getModel(sName);
		},

		_onMatched: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			this._mState = {};
			if (oQuery.d) {
				this._openDoc(oQuery.d, oQuery.t || "", oQuery.cmp ? String(oQuery.cmp) : "");
			} else {
				this._loadTasks();
			}
		},

		_reviewTasks: function () {
			return WfApi.read(this._model("wf"), "/Task", [new Filter("Status", FilterOperator.EQ, "O"),
				new Filter("StepKind", FilterOperator.EQ, "review")], [new Sorter("DueAt", false)], 200);
		},

		_loadTasks: function () {
			var oRv = this._rv();
			oRv.setData(this._blank());
			oRv.setProperty("/busy", true);
			return this._reviewTasks().then(function (aTasks) {
				oRv.setProperty("/tasks", aTasks.map(function (o) {
					return { taskId: o.TaskId, docId: o.DocId, title: o.DocTitle, step: o.StepName, flow: o.FlowName,
						due: o.DueAt ? fmtDate(o.DueAt) : "" };
				}));
				oRv.setProperty("/busy", false);
			}, function (oError) {
				oRv.setProperty("/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		},

		onTaskPress: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("rv").getObject();
			this.getOwnerComponent().getRouter().navTo("review", { "?query": { d: o.docId, t: o.taskId } });
		},

		/** Belge kipi: görev (verilmezse belgedeki açık inceleme görevi), akış grafiği, çalışma durumu, metin, değişiklikler, sürümler. */
		_openDoc: function (sDocId, sTaskId, sCompare) {
			var that = this, oRv = this._rv(), oCollab = this._model("collab"), oWf = this._model("wf");
			var oData = this._blank();
			// Değişiklik kimlikleri sürüme bağlıdır (çevrimiçi düzenleme yeniden numaralar): yeniden okumada
			// eski yerel kararlar yeni değişikliklere yapışmasın.
			this._mState = {};
			oData.mode = "doc";
			oData.docId = sDocId;
			oData.busy = true;
			oData.rules = ReviewModel.finalRules(this._text.bind(this)).map(function (s) { return { text: s }; });
			oRv.setData(oData);
			var fnDoc = function () { return [new Filter("DocId", FilterOperator.EQ, sDocId)]; };
			var pTask = WfApi.read(oWf, "/Task", [new Filter("DocId", FilterOperator.EQ, sDocId), new Filter("Status", FilterOperator.EQ, "O"),
				new Filter("StepKind", FilterOperator.EQ, "review")], null, 20).then(function (a) {
				return a.filter(function (o) { return !sTaskId || o.TaskId === sTaskId; })[0] || null;
			}).catch(function () { return null; });
			var pGraph = pTask.then(function (oTask) {
				return oTask ? Promise.all([
					WfApi.call(oWf, WfApi.path("Flow", { FlowId: oTask.FlowId, Ver: oTask.FlowVer }), "getGraph").then(function (r) {
						return JSON.parse(r.Graph);
					}).catch(function () { return null; }),
					WfApi.read(oWf, "/WfLog", [new Filter("InstId", FilterOperator.EQ, oTask.InstId)], [new Sorter("LogNo")], 500)
						.catch(function () { return []; })
				]) : [null, []];
			});
			return Promise.all([
				pTask, pGraph,
				oCollab.bindContext("/DocWork(" + sDocId + ")").requestObject().catch(function () { return {}; }),
				WfApi.read(oCollab, "/DocChange", fnDoc(), [new Sorter("ChangeId")], 500),
				WfApi.read(oCollab, "/DocText", fnDoc(), [new Sorter("VerNo"), new Sorter("ParaNo")], 2000),
				WfApi.read(oCollab, "/CollabVersion", fnDoc(), [new Sorter("VerNo")], 200)
			]).then(function (a) {
				if (oRv.getProperty("/docId") !== sDocId) {
					return;
				}
				var oTask = a[0], oWork = a[2] || {};
				var iVer = oWork.CurVer || Math.max.apply(null, [0].concat(a[3].map(function (o) { return o.VerNo; })));
				that._aRows = a[3].filter(function (o) { return o.VerNo === iVer; });
				that._mTexts = {};
				a[4].forEach(function (o) {
					(that._mTexts[o.VerNo] = that._mTexts[o.VerNo] || []).push(o);
				});
				that._oTask = oTask;
				oRv.setProperty("/taskId", oTask ? oTask.TaskId : "");
				oRv.setProperty("/title", oTask ? oTask.DocTitle : "");
				oRv.setProperty("/noTask", !oTask);
				oRv.setProperty("/canAct", oWork.CanEdit !== false && !oWork.FinalLocked);
				oRv.setProperty("/editing", !!oWork.EditSession);
				oRv.setProperty("/flowChip", oTask ? that._text("rvFlowChip", [oTask.FlowName, oTask.FlowVer]) : "");
				oRv.setProperty("/steps", ReviewModel.steps(a[1][0], a[1][1], oTask ? oTask.StepId : ""));
				oRv.setProperty("/versions", ReviewModel.versions(a[5], !!oWork.EditSession, that._text.bind(that), fmtDate));
				var aCmp = a[5].map(function (o) { return { key: String(o.VerNo), text: o.VerLabel || "v" + o.VerNo }; });
				oRv.setProperty("/cmpVersions", aCmp);
				oRv.setProperty("/cmpA", aCmp.length > 1 ? aCmp[aCmp.length - 2].key : "");
				oRv.setProperty("/cmpB", aCmp.length ? aCmp[aCmp.length - 1].key : "");
				// Belge sayfasından “Karşılaştır” (cmp=<VerNo>): seçilen sürüm bir öncekiyle karşılaştırılır.
				var iCmp = aCmp.map(function (o) { return o.key; }).indexOf(sCompare);
				if (iCmp > 0) {
					oRv.setProperty("/cmpA", aCmp[iCmp - 1].key);
					oRv.setProperty("/cmpB", sCompare);
				}
				that._iVer = iVer;
				that._refresh();
				oRv.setProperty("/busy", false);
				if (iCmp > 0) {
					that.onCompare();
				}
			}, function (oError) {
				oRv.setProperty("/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		},

		/** Değişiklik listesi, sayaç ve metin yerel karar durumuyla yeniden kurulur. */
		_refresh: function () {
			var that = this, oRv = this._rv();
			var aChanges = ReviewModel.changes((this._aRows || []).map(function (o) {
				return Object.assign({}, o, { State: that._mState[o.ChangeId] || "" });
			}), this._text.bind(this), fmtDate);
			var iPending = ReviewModel.pending(aChanges);
			oRv.setProperty("/changes", aChanges);
			oRv.setProperty("/pending", iPending);
			oRv.setProperty("/pendingText", this._text("rvPending", [iPending]));
			oRv.setProperty("/paras", ReviewModel.docHtml((this._mTexts || {})[this._iVer] || [], aChanges, oRv.getProperty("/show")));
		},

		onShowChanges: function () {
			this._refresh();
		},

		_docAction: function (sName, mParams) {
			var oMain = this._model();
			var oOp = oMain.bindContext("/Document(" + this._rv().getProperty("/docId") + ")/" + NS + sName + "(...)", null,
				{ $$groupId: "$direct" });
			Object.keys(mParams || {}).forEach(function (k) { oOp.setParameter(k, mParams[k]); });
			// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
			return oOp.execute().then(function () {
				var oCtx = oOp.getBoundContext();
				return oCtx ? oCtx.getObject() : undefined;
			});
		},

		/** aIds boşsa bekleyen tümü (sunucuda Ids boş = güncel sürümdeki tüm açık değişiklikler). */
		_decide: function (aIds, bAccept) {
			var that = this;
			var aPending = this._rv().getProperty("/changes").filter(function (o) { return o.pending; }).map(function (o) { return o.id; });
			var aTarget = aIds.length ? aIds : aPending;
			if (!aTarget.length || this._bDeciding) {
				return Promise.resolve(false);
			}
			// Her karar yeni sürüm açar; sonraki karar o sürüm numarasıyla gitmelidir: kararlar sırayla işlenir.
			this._bDeciding = true;
			this._rv().setProperty("/busy", true);
			var fnDone = function () {
				that._bDeciding = false;
				that._rv().setProperty("/busy", false);
			};
			return this._docAction("decideChanges", { Ids: aIds.join(","), Accept: bAccept, Note: "", VerNo: this._iVer }).then(function () {
				aTarget.forEach(function (sId) { that._mState[sId] = bAccept ? "A" : "R"; });
				return that._followVersion();
			}).then(function () {
				fnDone();
				that._refresh();
				return true;
			}, function (oError) {
				fnDone();
				MessageBox.error(WfApi.message(oError));
				return false;
			});
		},

		/**
		 * Karar yeni ara sürüm açar: ekran güncel sürüme (DocWork.CurVer) geçer, sonraki karar o sürümle gider (eski sürüme
		 * karar sunucuda 133). Kararlı satırlar yerel A/R durumlarıyla listede kalır; metin yeni sürümünkidir.
		 */
		_followVersion: function () {
			var that = this, oCollab = this._model("collab"), sDocId = this._rv().getProperty("/docId");
			return oCollab.bindContext("/DocWork(" + sDocId + ")").requestObject().then(function (oWork) {
				var iVer = oWork && oWork.CurVer;
				if (!iVer || iVer === that._iVer) {
					return undefined;
				}
				return WfApi.read(oCollab, "/DocText", [new Filter("DocId", FilterOperator.EQ, sDocId),
					new Filter("VerNo", FilterOperator.EQ, iVer)], [new Sorter("ParaNo")], 2000).then(function (aText) {
					that._mTexts[iVer] = aText;
					that._iVer = iVer;
				});
			});
		},

		onAccept: function (oEvent) {
			this._decide([oEvent.getSource().getBindingContext("rv").getProperty("id")], true);
		},
		onReject: function (oEvent) {
			this._decide([oEvent.getSource().getBindingContext("rv").getProperty("id")], false);
		},
		onAcceptAll: function () {
			var that = this;
			this._decide([], true).then(function (bDone) {
				if (bDone) {
					MessageToast.show(that._text("rvAllAccepted"));
				}
			});
		},

		onSaveInterim: function () {
			var that = this;
			this._docAction("forceSave").then(function () {
				MessageToast.show(that._text("rvInterimSaved"));
			}, function (oError) {
				MessageBox.error(WfApi.message(oError));
			});
		},

		/** Turu tamamla: açık düzenleyici kapatılıp kaydın sürüme dönmesi beklenir; görev onaylanır. */
		onComplete: function () {
			var that = this, oRv = this._rv(), oTask = this._oTask;
			if (!oTask) {
				MessageToast.show(this._text("rvNoTask"));
				return undefined;
			}
			if (this._oEditorDialog) {
				this._bCompleting = true;
				this._oEditorDialog.close();
			}
			oRv.setProperty("/busy", true);
			return this._waitEditor().then(function () {
				that._bCompleting = false;
				return WfApi.call(that._model("wf"), WfApi.path("Task", { TaskId: oTask.TaskId }), "decide", { Decision: "A", Note: "" });
			}).then(function () {
				oRv.setProperty("/busy", false);
				that._oTask = null;
				oRv.setProperty("/noTask", true);
				MessageToast.show(that._text(oRv.getProperty("/pending") > 0 ? "rvRoundOpen" : "rvRoundDone"));
			}, function (oError) {
				that._bCompleting = false;
				oRv.setProperty("/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		},

		_waitEditor: function () {
			var oCollab = this._model("collab"), sDocId = this._rv().getProperty("/docId"), iEnd = Date.now() + WAIT_MS;
			var sStillEditing = this._text("rvStillEditing");
			var fnCheck = function () {
				var oBinding = oCollab.bindContext("/DocWork(" + sDocId + ")", null, { $$groupId: "$direct" });
				return oBinding.requestObject().then(function (o) {
					if (!o || !o.EditSession) {
						return undefined;
					}
					if (Date.now() >= iEnd) {
						throw new Error(sStillEditing);
					}
					return delay(POLL_MS).then(fnCheck);
				});
			};
			if (!this._rv().getProperty("/editing")) {
				return Promise.resolve();
			}
			MessageToast.show(this._text("rvEditorWait"));
			return fnCheck();
		},

		/** Word'de aç: belge teslim alınır ve güncel sürüm indirilir (değişiklikler Teslim et ile yüklenir). */
		onOpenWord: function () {
			var that = this, sDocId = this._rv().getProperty("/docId"), iVer = this._iVer;
			this._docAction("checkOut").then(function () {
				MessageToast.show(that._text("rvWordOpened"));
				var sUrl = that._model().sServiceUrl + "VersionContent(DocId=" + sDocId + ",VerNo=" + iVer + ",Download=true)/Content";
				window.open(sUrl, "_blank", "noopener");
			}, function (oError) {
				MessageBox.error(WfApi.message(oError));
			});
		},

		/** Tarayıcıda düzenle: editOnline (kip T) + tam ekran OnlyOffice. */
		onEditOnline: function () {
			var that = this;
			this._docAction("editOnline", { EditMode: "T" }).then(function (r) {
				that._rv().setProperty("/editing", true);
				that._openEditor({ apiUrl: r.ApiUrl, config: JSON.parse(r.Config) });
			}, function (oError) {
				MessageBox.error(WfApi.message(oError));
			});
		},

		_openEditor: function (oSettings) {
			var that = this;
			var oEditor = new OfficeEditor({ apiUrl: oSettings.apiUrl, config: oSettings.config, height: "100%" });
			oEditor.attachError(function (oEvt) { MessageBox.error(oEvt.getParameter("message")); });
			var oDialog = new Dialog({
				title: this._text("rvEditOnline"), stretch: true, contentHeight: "100%", verticalScrolling: false, content: [oEditor],
				buttons: [
					new Button({ text: this._text("rvSaveInterim"), press: this.onSaveInterim.bind(this) }),
					new Button({ text: this._text("rvClose"), type: "Emphasized", press: function () { oDialog.close(); } })
				],
				afterOpen: function () { oEditor.open().catch(function () { /* error olayı gösterir */ }); },
				beforeClose: function () { oEditor.close(); },
				afterClose: function () {
					that._oEditorDialog = null;
					oDialog.destroy();
					// Düzenleyicide yapılan değişiklikler yeni sürüm olarak gelir: kayıt bitince ekran yeniden okunur
					// (Turu tamamla kendi akışında bekler ve kararını verir).
					if (!that._bCompleting) {
						that._waitEditor().then(function () {
							var oRv = that._rv();
							return that._openDoc(oRv.getProperty("/docId"), oRv.getProperty("/taskId"), "");
						}, function () { /* 30 sn içinde kaydedilmedi: ekran olduğu gibi kalır */ });
					}
				}
			});
			oEditor.attachRequestClose(function () { oDialog.close(); });
			this._oEditorDialog = oDialog;
			oDialog.open();
		},

		/**
		 * Karşılaştır: iki sürümün paragraf metinleri sözcük düzeyinde. Sunucu DocText'te tek sürüm döndürdüğü için
		 * henüz okunmamış sürümler önce "VerNo eq" ile okunur.
		 */
		onCompare: function () {
			var that = this, oRv = this._rv(), oCollab = this._model("collab"), sDocId = oRv.getProperty("/docId");
			var sA = oRv.getProperty("/cmpA"), sB = oRv.getProperty("/cmpB");
			this._mTexts = this._mTexts || {};
			oRv.setProperty("/busy", true);
			return Promise.all(ReviewModel.missingTexts(this._mTexts, [sA, sB]).map(function (iVer) {
				return WfApi.read(oCollab, "/DocText", [new Filter("DocId", FilterOperator.EQ, sDocId),
					new Filter("VerNo", FilterOperator.EQ, iVer)], [new Sorter("ParaNo")], 2000).then(function (aText) {
					that._mTexts[iVer] = aText;
				});
			})).then(function () {
				oRv.setProperty("/busy", false);
				if (oRv.getProperty("/docId") === sDocId) {
					that._showCompare(sA, sB);
				}
			}, function (oError) {
				oRv.setProperty("/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		},

		_showCompare: function (sA, sB) {
			var oRv = this._rv();
			var mTexts = this._mTexts || {};
			var fnPlain = function (sVer) {
				return (mTexts[sVer] || []).slice().sort(function (a, b) { return a.ParaNo - b.ParaNo; }).map(function (o) {
					return ReviewModel.plain(o.Text);
				});
			};
			var aParas = textDiff.paragraphs(fnPlain(sA), fnPlain(sB));
			var sHtml = aParas.map(function (p) { return "<p>" + ReviewModel.diffHtml(p.parts) + "</p>"; }).join("");
			var fnLabel = function (sKey) {
				var o = oRv.getProperty("/cmpVersions").filter(function (v) { return v.key === sKey; })[0];
				return o ? o.text : sKey;
			};
			var oDialog = new Dialog({
				title: this._text("rvCompareTitle", [fnLabel(sA), fnLabel(sB)]),
				contentWidth: "48rem",
				content: [new VBox({ items: [
					new Text({ text: this._text("rvCompareLegend") }).addStyleClass("sapUiSmallMarginBottom"),
					new FormattedText(this.createId("rvDiffText"), { htmlText: sHtml })
				] }).addStyleClass("sapUiContentPadding")],
				endButton: new Button(this.createId("rvDiffClose"), { text: this._text("rvClose"), press: function () { oDialog.close(); } }),
				afterClose: function () { oDialog.destroy(); }
			});
			this.getView().addDependent(oDialog);
			oDialog.open();
		},

		onOpenDocument: function () {
			this.getOwnerComponent().toDocument(this._rv().getProperty("/docId"));
		}
	});
});
