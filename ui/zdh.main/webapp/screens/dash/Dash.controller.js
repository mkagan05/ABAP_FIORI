sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Sorter",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"zdh/lib/KpiTile",
	"zdh/lib/chartOptions",
	"./DashModel"
], function (Controller, JSONModel, Sorter, MessageToast, MessageBox, KpiTile, chartOptions, DashModel) {
	"use strict";

	var CARDS = ["inflow", "repo", "sector", "activity"];

	/** @returns {string} kullanıcının yerel bugünü YYYY-MM-DD */
	function today() {
		var d = new Date();
		return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
	}

	/**
	 * Gösterge paneli (prototip "dash"): KPI kutucukları gece görüntüsünden (ZC_DH_KpiSnap), grafikler
	 * rapor servisinden (ZUI_DH_RPT), son etkinlik görünür belgelerin denetim kaydından. Kart görünürlüğü
	 * kullanıcı başına ZDH_DASH'te saklanır.
	 */
	return Controller.extend("zdh.main.screens.dash.Dash", {
		onInit: function () {
			this.getView().setModel(new JSONModel({ hidden: {}, charts: {}, activity: [], repoHint: "" }), "dash");
			this._aTiles = DashModel.kpiTiles([], this._text.bind(this)).map(function (o) {
				var oTile = new KpiTile(this.createId("kpi" + o.key), { press: this.onKpi.bind(this, o.target) });
				this.byId("dashKpis").addItem(oTile);
				return oTile;
			}, this);
			this._applyTiles([]);
			var oRouter = this.getOwnerComponent().getRouter();
			oRouter.getRoute("home").attachPatternMatched(this._load, this);
			oRouter.getRoute("dash").attachPatternMatched(this._load, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		/** @returns {Promise<object[]>} küme satırları; hata ya da yetkisizlikte boş liste (panel çökmesin) */
		_rows: function (sPath, iMax, aSorters) {
			return this.getOwnerComponent().getModel("rpt").bindList(sPath, null, aSorters).requestContexts(0, iMax)
				.then(function (aCtx) {
					return aCtx.map(function (c) { return c.getObject(); });
				}, function () {
					return [];
				});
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
				this._rows("/Repo", 100),
				this._rows("/RptSector", 2000),
				this._rows("/DocTypeName", 500),
				this._rows("/RecentActivity", 6, [new Sorter("Ts", true)]),
				this._rows("/Dash", 1)
			]).then(function (a) {
				var oModel = that.getView().getModel("dash"),
					oDonut = DashModel.repoDonut(a[2], that._names(a[3], "RepoId", "Descr")),
					oMonthly = DashModel.monthly(a[1], DashModel.months(today())),
					oSector = DashModel.sectorMatrix(a[4], that._names(a[5], "Doctype", "Text"));
				that._applyTiles(a[0]);
				oModel.setProperty("/charts", {
					inflow: chartOptions.stackedBar(oMonthly.categories, oMonthly.series),
					repo: chartOptions.donut(oDonut.items, { unit: "GB" }),
					sector: chartOptions.stackedBar(oSector.categories, oSector.series, { horizontal: true })
				});
				oModel.setProperty("/repoHint", that._text("dashRepoHint", [oDonut.totalTb]));
				oModel.setProperty("/activity", DashModel.activity(a[6], that._text.bind(that)));
				oModel.setProperty("/hidden", that._hiddenFrom(a[7][0]));
			});
		},

		_applyTiles: function (aSnap) {
			DashModel.kpiTiles(aSnap, this._text.bind(this)).forEach(function (o, i) {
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
				return oList.create({ Uname: sUname, Hidden: sHidden }).created();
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
