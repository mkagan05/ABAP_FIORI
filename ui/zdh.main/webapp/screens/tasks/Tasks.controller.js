sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/ui/model/Sorter",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"./TaskModel",
	"zdh/main/model/WfApi"
], function (Controller, Fragment, JSONModel, Filter, FilterOperator, Sorter, DateFormat, MessageToast, MessageBox, TaskModel,
	WfApi) {
	"use strict";

	var TIME = DateFormat.getTimeInstance({ pattern: "HH:mm" });
	var DATE = DateFormat.getDateInstance({ style: "medium" });
	var ISO = DateFormat.getDateInstance({ pattern: "yyyy-MM-dd" });

	/**
	 * Görevlerim (prototip "tasks"): solda açık görevler, sağda belge önizlemesi, indeks alanları, karar
	 * düğmeleri ve akış geçmişi. Veri ZUI_DH_WF (model "wf"); belge ZUI_DH_MAIN. "tasks?t=<görev>" seçer.
	 */
	return Controller.extend("zdh.main.screens.tasks.Tasks", {
		onInit: function () {
			this.getView().setModel(new JSONModel(this._blank()), "tk");
			this._mTasks = {};
			this._oFmt = {
				text: this._text.bind(this),
				time: function (o) { return TIME.format(o); },
				date: function (o) { return DATE.format(o); }
			};
			this.getOwnerComponent().getRouter().getRoute("tasks").attachPatternMatched(this._onMatched, this);
		},

		_blank: function () {
			return {
				items: [], selId: "", sel: {}, hint: "", flowChip: "", timeline: [], index: [], note: "", noteState: "None",
				previewSrc: "", canA: false, canR: false, canB: false, busy: false, empty: false,
				users: [], subst: { user: "", from: "", to: "" }, fwd: { user: "" }
			};
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_wf: function () {
			return this.getOwnerComponent().getModel("wf");
		},

		_onMatched: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			this._load(oQuery.t);
		},

		/** Açık görevleri okur (son tarihe göre), sTaskId ya da ilk görevi seçer. */
		_load: function (sTaskId) {
			var that = this, oTk = this.getView().getModel("tk");
			oTk.setProperty("/busy", true);
			return WfApi.read(this._wf(), "/Task", [new Filter("Status", FilterOperator.EQ, "O")],
				[new Sorter("DueAt", false)], 200).then(function (aTasks) {
				var oNow = new Date();
				that._mTasks = {};
				aTasks.forEach(function (o) { that._mTasks[o.TaskId] = o; });
				oTk.setProperty("/items", aTasks.map(function (o) { return TaskModel.listItem(o, oNow, that._oFmt); }));
				oTk.setProperty("/empty", aTasks.length === 0);
				oTk.setProperty("/busy", false);
				var sId = that._mTasks[sTaskId] ? sTaskId : aTasks.length ? aTasks[0].TaskId : "";
				return sId ? that._select(sId) : undefined;
			}, function (oError) {
				oTk.setProperty("/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		},

		onSelect: function (oEvent) {
			var oItem = oEvent.getParameter("listItem");
			this._select(oItem.getBindingContext("tk").getProperty("id"));
		},

		/** Ayrıntı: başlık, ipucu, karar düğmeleri, önizleme, indeks, geçmiş. */
		_select: function (sId) {
			var that = this, oTk = this.getView().getModel("tk"), o = this._mTasks[sId];
			var oItem = oTk.getProperty("/items").filter(function (x) { return x.id === sId; })[0];
			oTk.setProperty("/selId", sId);
			oTk.setProperty("/sel", o);
			oTk.setProperty("/note", "");
			oTk.setProperty("/noteState", "None");
			oTk.setProperty("/flowChip", this._text("tkFlowVer", [o.FlowName, o.FlowVer]));
			oTk.setProperty("/hint", this._text("tkHint", [o.FromName || o.FromUser, oItem.age, oItem.due]));
			["A", "R", "B"].forEach(function (d) { oTk.setProperty("/can" + d, (o.Decisions || "A").indexOf(d) >= 0); });
			oTk.setProperty("/timeline", []);
			oTk.setProperty("/index", []);
			oTk.setProperty("/previewSrc", "");
			this._markList(sId);
			var oWf = this._wf();
			return Promise.all([
				WfApi.read(oWf, "/WfLog", [new Filter("InstId", FilterOperator.EQ, o.InstId)], [new Sorter("LogNo")], 500),
				WfApi.call(oWf, WfApi.path("Flow", { FlowId: o.FlowId, Ver: o.FlowVer }), "getGraph").then(function (r) {
					return JSON.parse(r.Graph);
				}).catch(function () { return null; }),
				this._doc(o.DocId)
			]).then(function (a) {
				if (oTk.getProperty("/selId") !== sId) {
					return;
				}
				oTk.setProperty("/timeline", TaskModel.timeline(a[0], a[1], o.StepId, that._oFmt));
				oTk.setProperty("/index", a[2].index);
				oTk.setProperty("/previewSrc", a[2].src);
				that.byId("taskPreview").setSrc(a[2].src);
			}, function (oError) {
				MessageBox.error(WfApi.message(oError));
			});
		},

		_markList: function (sId) {
			var oList = this.byId("taskList");
			oList.getItems().forEach(function (oItem) {
				if (oItem.getBindingContext("tk").getProperty("id") === sId) {
					oList.setSelectedItem(oItem);
				}
			});
		},

		/** Belgenin geçerli sürümü (önizleme yolu) ve ilk 6 indeks alanı; belge görünmüyorsa boş. */
		_doc: function (sDocId) {
			var oMain = this.getOwnerComponent().getModel();
			var sUrl = oMain.sServiceUrl;
			var pDoc = oMain.bindContext("/Document(" + sDocId + ")").requestObject().catch(function () { return null; });
			var pIdx = WfApi.read(oMain, "/DocIndex", [new Filter("DocId", FilterOperator.EQ, sDocId)], null, 6).catch(function () {
				return [];
			});
			return Promise.all([pDoc, pIdx]).then(function (a) {
				return {
					src: a[0] && a[0].CurVer ? sUrl + "VersionContent(DocId=" + sDocId + ",VerNo=" + a[0].CurVer + ",Download=false)/Content" : "",
					index: a[1].map(function (r) {
						return { label: r.FieldText || r.Fieldname, value: r.ValueC || r.ValueN || r.ValueD || "" };
					})
				};
			});
		},

		onDecide: function (oEvent) {
			var sDecision = oEvent.getSource().data("decision");
			var oTk = this.getView().getModel("tk"), o = oTk.getProperty("/sel");
			var sNote = (oTk.getProperty("/note") || "").trim();
			if (TaskModel.needsNote(sDecision) && !sNote) {
				oTk.setProperty("/noteState", "Error");
				this.byId("taskNote").focus();
				MessageToast.show(this._text("tkNoteRequired"));
				return;
			}
			oTk.setProperty("/busy", true);
			var that = this;
			WfApi.call(this._wf(), WfApi.path("Task", { TaskId: o.TaskId }), "decide", { Decision: sDecision, Note: sNote })
				.then(function () {
					MessageToast.show(that._text("tkDecided", [that._text("tkDecText" + sDecision)]));
					that._changed();
					return that._load();
				}, function (oError) {
					oTk.setProperty("/busy", false);
					MessageBox.error(WfApi.message(oError));
				});
		},

		/** Görev sayısı değişti: menü rozeti ve üst çubuk yenilenir. */
		_changed: function () {
			this.getOwnerComponent().getEventBus().publish("zdh", "tasksChanged");
		},

		onOpenDoc: function () {
			this.getOwnerComponent().toDocument(this.getView().getModel("tk").getProperty("/sel/DocId"));
		},

		onOpenReview: function () {
			var o = this.getView().getModel("tk").getProperty("/sel");
			this.getOwnerComponent().getRouter().navTo("review", { "?query": { d: o.DocId, t: o.TaskId } });
		},

		/** Kullanıcı listesi (vekâlet ve devretme seçimi) bir kez okunur. */
		_users: function () {
			var oTk = this.getView().getModel("tk");
			if (!this._pUsers) {
				this._pUsers = WfApi.read(this._wf(), "/UserName", null, [new Sorter("Name")], 2000).then(function (a) {
					oTk.setProperty("/users", a);
				}, function () {
					this._pUsers = null;
				}.bind(this));
			}
			return this._pUsers;
		},

		_dialog: function (sName) {
			var that = this;
			this._mDialogs = this._mDialogs || {};
			if (!this._mDialogs[sName]) {
				this._mDialogs[sName] = Fragment.load({
					id: this.getView().getId(), name: "zdh.main.screens.tasks." + sName, controller: this
				}).then(function (oDialog) {
					that.getView().addDependent(oDialog);
					return oDialog;
				});
			}
			return this._mDialogs[sName];
		},

		onDialogClose: function (oEvent) {
			oEvent.getSource().getParent().close();
		},

		onForward: function () {
			this.getView().getModel("tk").setProperty("/fwd/user", "");
			this._users();
			this._dialog("Forward").then(function (oDialog) { oDialog.open(); });
		},

		onForwardSave: function () {
			var that = this, oTk = this.getView().getModel("tk"), sUser = oTk.getProperty("/fwd/user");
			if (!sUser) {
				return;
			}
			var o = oTk.getProperty("/sel");
			this.byId("forwardDialog").close();
			oTk.setProperty("/busy", true);
			WfApi.call(this._wf(), WfApi.path("Task", { TaskId: o.TaskId }), "forward", { ToUser: sUser }).then(function () {
				MessageToast.show(that._text("tkForwarded", [that._userName(sUser)]));
				that._changed();
				return that._load();
			}, function (oError) {
				oTk.setProperty("/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		},

		_userName: function (sUser) {
			var oUser = this.getView().getModel("tk").getProperty("/users").filter(function (u) { return u.Uname === sUser; })[0];
			return oUser ? oUser.Name : sUser;
		},

		onSubst: function () {
			var oToday = new Date();
			this.getView().getModel("tk").setProperty("/subst", {
				user: "", from: ISO.format(oToday), to: ISO.format(new Date(oToday.getTime() + 4 * 86400000))
			});
			this._users();
			this._dialog("Subst").then(function (oDialog) { oDialog.open(); });
		},

		/** Vekâlet: ZC_DH_Subst satırı (Uname = oturum kullanıcısı; arka uç doğrular). */
		onSubstSave: function () {
			var that = this, oTk = this.getView().getModel("tk"), oSubst = oTk.getProperty("/subst");
			if (!oSubst.user || !oSubst.from || !oSubst.to) {
				MessageToast.show(this._text("tkSubstMissing"));
				return;
			}
			var sMe = this.getOwnerComponent().getModel("view").getProperty("/uname");
			var oBinding = this._wf().bindList("/Subst", null, null, null, { $$updateGroupId: "subst" });
			var oCtx = oBinding.create({ Uname: sMe, DateFrom: oSubst.from, Subst: oSubst.user, DateTo: oSubst.to });
			this._wf().submitBatch("subst");
			oCtx.created().then(function () {
				that.byId("substDialog").close();
				MessageToast.show(that._text("tkSubstSaved", [DATE.format(ISO.parse(oSubst.from)), DATE.format(ISO.parse(oSubst.to)),
					that._userName(oSubst.user)]));
			}, function (oError) {
				// Başarısız taslak satır listede kalmasın: yeniden kaydetmek yeni satır açar.
				oCtx.delete().catch(function () { /* zaten silindi */ });
				if (!oError.canceled) {
					MessageBox.error(WfApi.message(oError));
				}
			});
		}
	});
});
