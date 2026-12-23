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
	"./FlowsModel",
	"zdh/main/model/WfApi"
], function (Controller, Fragment, JSONModel, Filter, FilterOperator, Sorter, DateFormat, MessageToast, MessageBox, FlowsModel,
	WfApi) {
	"use strict";

	var DAY = DateFormat.getDateInstance({ pattern: "d MMM" });
	var STAMP = DateFormat.getDateTimeInstance({ style: "short" });

	/**
	 * Akış izleme (prototip "flows"): KPI'lar, darboğaz ve günlük grafikleri, akış tanımları, açık örnekler.
	 * Veri ZUI_DH_WF (model "wf"); gecikenlere hatırlatma ve devretme bağlı eylemlerle.
	 */
	return Controller.extend("zdh.main.screens.flows.Flows", {
		onInit: function () {
			this.getView().setModel(new JSONModel({
				busy: false, kpis: FlowsModel.kpiTiles(null, this._text.bind(this)), charts: {}, flows: [], instances: [],
				users: [], fwdUser: "",
				detail: { inst: null, title: "", busy: false, queue: [], vars: [] },
				skip: { title: "", reason: "" }
			}), "fl");
			this.getOwnerComponent().getRouter().getRoute("flows").attachPatternMatched(this._load, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_wf: function () {
			return this.getOwnerComponent().getModel("wf");
		},

		/** Tüm bölümleri birlikte okur; biri düşerse ileti gösterilir, okunanlar yine yazılır. */
		_load: function () {
			var that = this, oFl = this.getView().getModel("fl"), oWf = this._wf(), fnText = this._text.bind(this);
			oFl.setProperty("/busy", true);
			function soft(p) {
				return p.catch(function (oError) {
					that._sError = WfApi.message(oError);
					return null;
				});
			}
			this._sError = "";
			return Promise.all([
				soft(WfApi.read(oWf, "/FlowKpi", null, null, 1)),
				soft(WfApi.read(oWf, "/FlowBottleneck", null, null, 50)),
				soft(WfApi.read(oWf, "/FlowDaily", null, [new Sorter("StatDate")], 60)),
				soft(WfApi.read(oWf, "/Flow", null, null, 500)),
				soft(WfApi.read(oWf, "/FlowInstance", [new Filter("Status", FilterOperator.EQ, "R")],
					[new Sorter("StartedAt")], 500))
			]).then(function (a) {
				oFl.setProperty("/kpis", FlowsModel.kpiTiles(a[0] && a[0][0], fnText));
				oFl.setProperty("/charts", {
					bottleneck: FlowsModel.bottleneckOption(a[1], fnText),
					daily: FlowsModel.dailyOption(a[2], fnText, function (s) {
						return DAY.format(new Date(s + "T00:00:00"));
					})
				});
				oFl.setProperty("/flows", FlowsModel.flowRows(a[3], fnText));
				oFl.setProperty("/instances", FlowsModel.instanceRows(a[4], fnText));
				oFl.setProperty("/busy", false);
				if (that._sError) {
					MessageBox.error(that._sError);
				}
			});
		},

		onOpenDesigner: function (oEvent) {
			this._toDesigner(oEvent.getSource().getBindingContext("fl").getProperty("id"));
		},

		onNewFlow: function () {
			this.getOwnerComponent().getRouter().navTo("designer", { "?query": { "new": "1" } });
		},

		/** Tasarımcı: "designer?f=<akış>". */
		_toDesigner: function (sFlowId) {
			this.getOwnerComponent().getRouter().navTo("designer", { "?query": { f: sFlowId } });
		},

		onInstancePress: function (oEvent) {
			this.getOwnerComponent().toDocument(oEvent.getParameter("listItem").getBindingContext("fl").getProperty("DocId"));
		},

		/** Örnek ayrıntısı: sistem adımları (ZC_DH_WfQueue) ve değişkenler (ZC_DH_WfVar). */
		onInstanceDetail: function (oEvent) {
			var oInst = oEvent.getSource().getBindingContext("fl").getObject(), oFl = this.getView().getModel("fl");
			oFl.setProperty("/detail", {
				inst: { InstId: oInst.InstId }, title: this._text("flDetailTitle", [oInst.FlowName, oInst.DocTitle || oInst.short]),
				busy: true, queue: [], vars: []
			});
			this._fragment("_pDetail", "InstDetail").then(function (oDialog) { oDialog.open(); });
			return this._loadDetail();
		},

		_loadDetail: function () {
			var oFl = this.getView().getModel("fl"), oWf = this._wf(), fnText = this._text.bind(this);
			var sInst = oFl.getProperty("/detail/inst/InstId"), aBy = [new Filter("InstId", FilterOperator.EQ, sInst)];
			oFl.setProperty("/detail/busy", true);
			return Promise.all([
				WfApi.read(oWf, "/WfQueue", aBy, [new Sorter("CreatedAt", true)], 200),
				// Değişkenler yalnız yöneticiye ve akış sahibine görünür; yetkisizlik boş liste sayılır.
				WfApi.read(oWf, "/WfVar", aBy, [new Sorter("Name")], 500).catch(function () { return []; })
			]).then(function (a) {
				oFl.setProperty("/detail/queue", FlowsModel.queueRows(a[0], fnText, function (s) {
					return s ? STAMP.format(new Date(s)) : "";
				}));
				oFl.setProperty("/detail/vars", FlowsModel.varRows(a[1]));
				oFl.setProperty("/detail/busy", false);
			}, function (oError) {
				oFl.setProperty("/detail/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		},

		onDetailClose: function () {
			this.byId("flDetailDialog").close();
		},

		/** Hatalı sistem adımını yeniden kuyruğa al (retrySystemStep); arka uç 190 ile reddedebilir. */
		onQueueRetry: function () {
			return this._sysAction("retrySystemStep", null, "flRetried");
		},

		onQueueSkip: function (oEvent) {
			var oRow = oEvent.getSource().getBindingContext("fl").getObject(), oFl = this.getView().getModel("fl");
			oFl.setProperty("/skip", { title: this._text("flSkipTitle", [oRow.step]), reason: "" });
			this._fragment("_pSkip", "SkipStep").then(function (oDialog) { oDialog.open(); });
		},

		/** Gerekçe arka uçta denetlenir (191); hata olursa pencere açık kalır. */
		onSkipOk: function () {
			var that = this, sReason = this.getView().getModel("fl").getProperty("/skip/reason");
			return this._sysAction("skipSystemStep", { Reason: sReason }, "flSkipped").then(function (bOk) {
				if (bOk) {
					that.byId("flSkipDialog").close();
				}
			});
		},

		/** @returns {Promise<boolean>} eylem başarılı mı; başarılıysa ayrıntı ve liste yenilenir */
		_sysAction: function (sName, mParams, sDoneKey) {
			var that = this, oFl = this.getView().getModel("fl");
			oFl.setProperty("/detail/busy", true);
			return WfApi.call(this._wf(), WfApi.path("FlowInstance", oFl.getProperty("/detail/inst")), sName, mParams, true)
				.then(function () {
					MessageToast.show(that._text(sDoneKey));
					that._load();
					return that._loadDetail().then(function () { return true; });
				}, function (oError) {
					oFl.setProperty("/detail/busy", false);
					MessageBox.error(WfApi.message(oError));
					return false;
				});
		},

		_fragment: function (sProp, sName) {
			var that = this;
			if (!this[sProp]) {
				this[sProp] = Fragment.load({
					id: this.getView().getId(), name: "zdh.main.screens.flows." + sName, controller: this
				}).then(function (oDialog) {
					that.getView().addDependent(oDialog);
					return oDialog;
				});
			}
			return this[sProp];
		},

		/** Geciken (SLA "L") her açık örneğe hatırlatma; sonuç sayısıyla bildirim. */
		onRemindLate: function () {
			var that = this, oFl = this.getView().getModel("fl"), oWf = this._wf();
			var aLate = oFl.getProperty("/instances").filter(function (i) { return i.late; });
			if (!aLate.length) {
				MessageToast.show(this._text("flNoLate"));
				return undefined;
			}
			oFl.setProperty("/busy", true);
			return Promise.all(aLate.map(function (i) {
				return WfApi.call(oWf, WfApi.path("FlowInstance", { InstId: i.InstId }), "remind", null, true).then(function () {
					return 1;
				}, function () { return 0; });
			})).then(function (aOk) {
				oFl.setProperty("/busy", false);
				var n = aOk.reduce(function (s, x) { return s + x; }, 0);
				MessageToast.show(that._text("flReminded", [String(n)]));
				if (n < aLate.length) {
					MessageBox.warning(that._text("flRemindPartial", [String(aLate.length - n)]));
				}
			});
		},

		_selected: function () {
			return this.byId("flowsInst").getSelectedItems().map(function (oItem) {
				return oItem.getBindingContext("fl").getObject();
			});
		},

		onReassign: function () {
			if (!this._selected().length) {
				MessageToast.show(this._text("flSelectFirst"));
				return;
			}
			var that = this, oFl = this.getView().getModel("fl");
			oFl.setProperty("/fwdUser", "");
			if (!this._pUsers) {
				this._pUsers = WfApi.read(this._wf(), "/UserName", null, [new Sorter("Name")], 2000).then(function (a) {
					oFl.setProperty("/users", a);
				}, function () {
					that._pUsers = null;
				});
			}
			if (!this._pDialog) {
				this._pDialog = Fragment.load({
					id: this.getView().getId(), name: "zdh.main.screens.flows.Reassign", controller: this
				}).then(function (oDialog) {
					that.getView().addDependent(oDialog);
					return oDialog;
				});
			}
			this._pDialog.then(function (oDialog) { oDialog.open(); });
		},

		onDialogClose: function (oEvent) {
			oEvent.getSource().getParent().close();
		},

		onReassignSave: function () {
			var that = this, oFl = this.getView().getModel("fl"), sUser = oFl.getProperty("/fwdUser"), oWf = this._wf();
			if (!sUser) {
				return undefined;
			}
			var aSel = this._selected();
			this.byId("reassignDialog").close();
			oFl.setProperty("/busy", true);
			return Promise.all(aSel.map(function (i) {
				return WfApi.call(oWf, WfApi.path("FlowInstance", { InstId: i.InstId }), "reassign", { ToUser: sUser });
			})).then(function () {
				var oUser = oFl.getProperty("/users").filter(function (u) { return u.Uname === sUser; })[0];
				MessageToast.show(that._text("flReassigned", [String(aSel.length), oUser ? oUser.Name : sUser]));
				that.byId("flowsInst").removeSelections(true);
				that.getOwnerComponent().getEventBus().publish("zdh", "tasksChanged");
				return that._load();
			}, function (oError) {
				oFl.setProperty("/busy", false);
				MessageBox.error(WfApi.message(oError));
			});
		}
	});
});
