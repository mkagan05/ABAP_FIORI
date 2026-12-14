sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Sorter",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"zdh/lib/KpiTile",
	"zdh/lib/chartOptions",
	"zdh/main/model/WfApi",
	"zdh/main/screens/tasks/TaskModel",
	"./DashModel"
], function (Controller, JSONModel, Sorter, Filter, FilterOperator, DateFormat, MessageToast, MessageBox, KpiTile,
	chartOptions, WfApi, TaskModel, DashModel) {
	"use strict";

	var CARDS = ["inflow", "repo", "sector", "flow", "srv", "tasks", "activity"],
		TIME = DateFormat.getTimeInstance({ style: "short" }),
		DATE = DateFormat.getDateInstance({ style: "medium" });

	/**
	 * Gösterge paneli (prototip "dash"): KPI kutucukları gece görüntüsünden (ZC_DH_KpiSnap), grafikler
	 * rapor servisinden (ZUI_DH_RPT), son etkinlik görünür belgelerin denetim kaydından. Kart görünürlüğü
	 * kullanıcı başına ZDH_DASH'te saklanır. Bekleyen onay, SLA, akış durumu ve bekleyen işlerim canlıdır
	 * (ZUI_DH_WF); akış servisi okunamazsa gece görüntüsü kalır.
	 */
	return Controller.extend("zdh.main.screens.dash.Dash", {
		onInit: function () {
			this.getView().setModel(new JSONModel({ hidden: {}, charts: {}, activity: [], tasks: [], repoHint: "" }), "dash");
			this._aTiles = DashModel.kpiTiles([], this._text.bind(this)).map(function (o) {
				var oTile = new KpiTile(this.createId("kpi" + o.key), { press: this.onKpi.bind(this, o.target) });
				this.byId("dashKpis").addItem(oTile);
				return oTile;
			}, this);
			this._oFmt = {
				text: this._text.bind(this),
				time: function (o) { return TIME.format(o); },
				date: function (o) { return DATE.format(o); }
			};
			this._applyTiles([]);
			var oRouter = this.getOwnerComponent().getRouter();
			oRouter.getRoute("home").attachPatternMatched(this._load, this);
			oRouter.getRoute("dash").attachPatternMatched(this._load, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		/** @returns {Promise<object[]>} küme satırları; hata ya da yetkisizlikte boş liste (panel çökmesin) */
		_rows: function (sPath, iMax, aSorters, aFilters) {
			return this.getOwnerComponent().getModel("rpt").bindList(sPath, null, aSorters, aFilters).requestContexts(0, iMax)
				.then(function (aCtx) {
					return aCtx.map(function (c) { return c.getObject(); });
				}, function () {
					return [];
				});
		},

		/** @returns {Promise<object[]>} akış servisinden satırlar; yetkisizlikte boş liste */
		_wfRows: function (sPath, aFilters, aSorters, iMax) {
			return WfApi.read(this.getOwnerComponent().getModel("wf"), sPath, aFilters, aSorters, iMax).catch(function () {
				return [];
			});
		},

		/** @returns {object|undefined} canlı akış değerleri {pend, late, sla}; KPI okunamadıysa undefined */
		_live: function (aKpi, aBottle) {
			var oKpi = aKpi[0];
			if (!oKpi) {
				return undefined;
			}
			return {
				pend: aBottle.reduce(function (n, o) { return n + Number(o.OnTime || 0) + Number(o.Risk || 0) + Number(o.Late || 0); }, 0),
				late: Number(oKpi.LateSteps || 0),
				sla: oKpi.SlaPct === null || oKpi.SlaPct === undefined ? undefined : Number(oKpi.SlaPct)
			};
		},

		_names: function (aRows, sKey, sText) {
			var m = {};
			aRows.forEach(function (o) { m[o[sKey]] = o[sText]; });
			return m;
		},

		_load: function () {
			var that = this;
			return Promise.all([
				this._rows("/KpiSnap", 500, [new Sorter("SnapDate", true)]),
				this._rows("/RptVolume", 5000),
				this._rows("/RptRepo", 100),
				// Repo taslaklı BO: süzülmezse yöneticinin açık taslağı da listeye girer.
				this._rows("/Repo", 100, null, [new Filter("IsActiveEntity", FilterOperator.EQ, true)]),
				this._rows("/RptSector", 2000),
				this._rows("/DocTypeName", 500),
				this._rows("/RecentActivity", 6, [new Sorter("Ts", true)]),
				this._rows("/Dash", 1),
				this._wfRows("/FlowKpi", null, null, 1),
				this._wfRows("/FlowBottleneck", null, null, 50),
				this._wfRows("/FlowInstance", [new Filter("Status", FilterOperator.EQ, "R")], null, 1000),
				this._wfRows("/Task", [new Filter("Status", FilterOperator.EQ, "O")], [new Sorter("DueAt", false)], 5),
				this._rows("/RptServerMs", 3000)
			]).then(function (a) {
				var oModel = that.getView().getModel("dash"),
					oDonut = DashModel.repoDonut(a[2], that._names(a[3], "RepoId", "Descr")),
					oMonthly = DashModel.monthly(a[1], DashModel.months(DashModel.today())),
					oSector = DashModel.sectorMatrix(a[4], that._names(a[5], "Doctype", "Text"));
				var oNow = new Date();
				that._applyTiles(a[0], that._live(a[8], a[9]));
				oModel.setProperty("/charts", {
					inflow: chartOptions.stackedBar(oMonthly.categories, oMonthly.series),
					repo: chartOptions.donut(oDonut.items, { unit: "GB" }),
					sector: chartOptions.stackedBar(oSector.categories, oSector.series, { horizontal: true }),
					flow: DashModel.flowStatus(a[10], that._text.bind(that)),
					srv: DashModel.serverMs(a[12])
				});
				oModel.setProperty("/tasks", a[11].map(function (o) { return TaskModel.listItem(o, oNow, that._oFmt); }));
				oModel.setProperty("/repoHint", that._text("dashRepoHint", [oDonut.totalTb]));
				oModel.setProperty("/activity", DashModel.activity(a[6], that._text.bind(that)));
				oModel.setProperty("/hidden", that._hiddenFrom(a[7][0]));
			});
		},

		_applyTiles: function (aSnap, oLive) {
			DashModel.kpiTiles(aSnap, this._text.bind(this), oLive).forEach(function (o, i) {
				this._aTiles[i].setLabel(o.label).setValue(o.value).setNote(o.note).setTone(o.tone)
					.setSparkColor(o.sparkColor).setSpark(o.spark);
			}, this);
		},

		_hiddenFrom: function (oDash) {
			var m = {};
			((oDash && oDash.Hidden) || "").split(",").forEach(function (s) {
				if (CARDS.indexOf(s) >= 0) {
					m[s] = true;
				}
			});
			return m;
		},

		onToggleCard: function (oEvent) {
			var sKey = oEvent.getParameter("item").getKey(),
				oModel = this.getView().getModel("dash");
			oModel.setProperty("/hidden/" + sKey, !oModel.getProperty("/hidden/" + sKey));
		},

		/** Gizli kartları kullanıcının ZDH_DASH satırına yazar (yoksa oluşturur). */
		onSaveLayout: function () {
			var oRpt = this.getOwnerComponent().getModel("rpt"),
				mHidden = this.getView().getModel("dash").getProperty("/hidden"),
				sHidden = CARDS.filter(function (s) { return mHidden[s]; }).join(","),
				sUname = this.getOwnerComponent().getModel("view").getProperty("/uname"),
				oList = oRpt.bindList("/Dash"),
				that = this;
			return oList.requestContexts(0, 1).then(function (aCtx) {
				if (aCtx.length) {
					return aCtx[0].setProperty("Hidden", sHidden);
				}
				var oCtx = oList.create({ Uname: sUname, Hidden: sHidden });
				return oCtx.created().catch(function (oError) {
					// Başarısız oluşturma kuyrukta kalıp yeniden gönderilmesin.
					oCtx.delete().catch(function () { /* zaten silindi */ });
					throw oError;
				});
			}).then(function () {
				MessageToast.show(that._text("dashLayoutSaved"));
			}, function (oError) {
				MessageBox.error(oError.message);
			});
		},

		onKpi: function (sTarget) {
			this.getOwnerComponent().navToItem(sTarget);
		},

		onUpload: function () {
			this.getOwnerComponent().navToItem("upload");
		},

		onTask: function (oEvent) {
			var sId = oEvent.getSource().getBindingContext("dash").getProperty("id");
			this.getOwnerComponent().getRouter().navTo("tasks", { "?query": { t: sId } });
		},

		onAllTasks: function () {
			this.getOwnerComponent().navToItem("tasks");
		},

		onAudit: function () {
			this.getOwnerComponent().navToItem("audit");
		},

		onActivity: function (oEvent) {
			var sDocId = oEvent.getSource().getBindingContext("dash").getProperty("docId");
			if (sDocId) {
				this.getOwnerComponent().toDocument(sDocId);
			}
		}
	});
});
