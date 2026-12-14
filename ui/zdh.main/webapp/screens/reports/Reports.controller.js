sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Sorter",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"sap/m/Column",
	"sap/m/ColumnListItem",
	"sap/m/Text",
	"./ReportModel",
	"zdh/main/screens/dash/DashModel"
], function (Controller, JSONModel, Sorter, Filter, FilterOperator, DateFormat, MessageToast, MessageBox, Column,
	ColumnListItem, Text, ReportModel, DashModel) {
	"use strict";

	/**
	 * Raporlar (prototip "reports"): solda rapor listesi, süzgeç çubuğu, grafik + tablo, Excel ve e-posta
	 * aboneliği. Veri ZUI_DH_RPT custom entity'lerinden; karma "reports?r=<rapor>" doğrudan açar.
	 */
	return Controller.extend("zdh.main.screens.reports.Reports", {
		onInit: function () {
			this.getView().setModel(new JSONModel({
				list: [], key: "", code: "", title: "", hint: "", option: null, empty: false, emptyText: "",
				ui: { period: "12", sector: "", repo: "", doctype: "" }, sectors: [], repos: [], types: [],
				sub: {}
			}), "rep");
			this._oCtx = { typeNames: {}, repoNames: {} };
			this._pLists = null;
			this.getOwnerComponent().getRouter().getRoute("reports").attachPatternMatched(this._onMatched, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		/** bMain: ana servis (varsayılan model); yoksa rapor servisi. */
		_rows: function (sPath, iMax, aFilters, aSorters, bMain) {
			var oComp = this.getOwnerComponent();
			return (bMain ? oComp.getModel() : oComp.getModel("rpt")).bindList(sPath, null, aSorters, aFilters).requestContexts(0, iMax)
				.then(function (aCtx) {
					return aCtx.map(function (c) { return c.getObject(); });
				}, function () {
					return [];
				});
		},

		/** Süzgeç seçenekleri ve adlar bir kez okunur. */
		_lists: function () {
			var that = this, oModel = this.getView().getModel("rep");
			if (!this._pLists) {
				this._pLists = Promise.all([
					this._rows("/RptSector", 2000), this._rows("/Repo", 100, [new Filter("IsActiveEntity", FilterOperator.EQ, true)]), this._rows("/DocTypeName", 500),
					// ZDH_CONFIG ana serviste (ZUI_DH_MAIN) durur; rapor servisinde yok.
					this._rows("/Config", 1, [new Filter("ConfKey", FilterOperator.EQ, "STORAGE_CAP_GB"),
						new Filter("IsActiveEntity", FilterOperator.EQ, true)], null, true)
				]).then(function (a) {
					var sAll = that._text("rptAll"), mSector = {};
					a[0].forEach(function (o) { mSector[o.SectorId] = o.SectorText || o.SectorId; });
					a[1].forEach(function (o) { that._oCtx.repoNames[o.RepoId] = o.Descr; });
					a[2].forEach(function (o) { that._oCtx.typeNames[o.Doctype] = o.Text; });
					that._oCtx.capGb = a[3][0] ? Number(a[3][0].ConfValue) || 0 : 0;
					oModel.setProperty("/sectors", [{ key: "", text: sAll }].concat(Object.keys(mSector).map(function (k) {
						return { key: k, text: mSector[k] };
					}).sort(function (x, y) { return x.text.localeCompare(y.text); })));
					oModel.setProperty("/repos", [{ key: "", text: sAll }].concat(a[1].map(function (o) {
						return { key: o.RepoId, text: o.RepoId + " · " + (o.Descr || "") };
					})));
					oModel.setProperty("/types", [{ key: "", text: sAll }].concat(a[2].map(function (o) {
						return { key: o.Doctype, text: o.Text || o.Doctype };
					})));
				});
			}
			return this._pLists;
		},

		_onMatched: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {},
				oComponent = this.getOwnerComponent(),
				that = this;
			return Promise.resolve(oComponent.adminChecked).then(function (bAdmin) {
				var aList = ReportModel.visible(!!bAdmin).map(function (r) {
						return { key: r.key, code: r.code, title: that._text(r.title), hint: that._text(r.hint) };
					}),
					sKey = ReportModel.keyFromParam(oQuery.r);
				if (!aList.some(function (r) { return r.key === sKey; })) {
					sKey = "vol";
				}
				that.getView().getModel("rep").setProperty("/list", aList);
				return that._lists().then(function () {
					return that._show(sKey);
				});
			});
		},

		_show: function (sKey) {
			var oModel = this.getView().getModel("rep"),
				oList = this.byId("reportList"),
				oItem = oList.getItems().filter(function (i) { return i.data("report") === sKey; })[0],
				oReport = ReportModel.REPORTS.filter(function (r) { return r.key === sKey; })[0],
				sToday = DashModel.today(),
				aFilters = ReportModel.filterFor(oModel.getProperty("/ui"), sToday),
				that = this;
			if (oItem) {
				oList.setSelectedItem(oItem);
			}
			oModel.setProperty("/key", sKey);
			oModel.setProperty("/code", oReport.code);
			oModel.setProperty("/title", this._text(oReport.title));
			oModel.setProperty("/hint", this._text(oReport.hint));
			return Promise.all(ReportModel.sets(sKey).map(function (sSet) {
				return sSet === "KpiSnap"
					// Yeniden eskiye ve son 12 ayla sınırlı: yıllar sonra ilk 500 gün gelmesin.
					? that._rows("/KpiSnap", 500, [new Filter("Kpi", FilterOperator.EQ, "BYTES"),
						new Filter("SnapDate", FilterOperator.GE, ReportModel.snapFrom(sToday))], [new Sorter("SnapDate", true)])
					: that._rows("/" + sSet, 5000, aFilters);
			})).then(function (aResults) {
				var oData = {}, oCtx = Object.assign({ today: sToday }, that._oCtx), oOption;
				ReportModel.sets(sKey).forEach(function (sSet, i) { oData[sSet] = aResults[i]; });
				oOption = ReportModel.option(sKey, oData, that._text.bind(that), oCtx);
				oModel.setProperty("/empty", !oOption);
				oModel.setProperty("/emptyText", oOption ? "" : that._text("rptNoFlowData"));
				oModel.setProperty("/option", oOption);
				that._aColumns = ReportModel.columns(sKey, oData, that._text.bind(that), oCtx);
				oModel.setProperty("/rows", ReportModel.rows(sKey, oData, oCtx));
				that._buildTable();
			});
		},

		_buildTable: function () {
			var oTable = this.byId("reportTable");
			oTable.unbindItems();
			oTable.destroyColumns();
			this._aColumns.forEach(function (c) {
				oTable.addColumn(new Column({ header: new Text({ text: c.label }), hAlign: c.type === "string" ? "Begin" : "End" }));
			});
			oTable.bindItems({
				path: "rep>/rows",
				templateShareable: false,
				template: new ColumnListItem({ cells: this._aColumns.map(function (c) {
					return new Text({ text: { path: "rep>" + c.key, formatter: function (v) { return ReportModel.format(v, c.type); } } });
				}) })
			});
		},

		onSelectReport: function (oEvent) {
			this.getOwnerComponent().getRouter().navTo("reports", { "?query": { r: oEvent.getParameter("listItem").data("report") } });
		},

		onApply: function () {
			var that = this;
			return this._show(this.getView().getModel("rep").getProperty("/key")).then(function () {
				MessageToast.show(that._text("rptUpdated"));
			});
		},

		/** Tablo satırları Excel'e (sap.ui.export, gerektiğinde yüklenir). */
		onExcel: function () {
			var oModel = this.getView().getModel("rep"), aColumns = this._aColumns;
			sap.ui.require(["sap/ui/export/Spreadsheet"], function (Spreadsheet) {
				var oSheet = new Spreadsheet({
					workbook: { columns: aColumns.map(function (c) {
						return { label: c.label, property: c.key, type: c.type === "string" ? "String" : "Number",
							scale: c.type === "percent" ? 2 : undefined };
					}) },
					dataSource: oModel.getProperty("/rows"),
					fileName: oModel.getProperty("/title") + ".xlsx"
				});
				oSheet.build().finally(function () {
					oSheet.destroy();
				});
			});
		},

		onSubscribe: function () {
			var oModel = this.getView().getModel("rep"), oDay = DateFormat.getDateInstance({ pattern: "EEEE" }), aDays = [], aHours = [], i;
			for (i = 0; i < 7; i++) {
				aDays.push({ key: String(i + 1), text: oDay.format(new Date(2024, 0, 1 + i)) });   // 01.01.2024 Pazartesi
			}
			for (i = 0; i < 24; i++) {
				aHours.push({ key: String(i), text: String(i).padStart(2, "0") + ":00" });
			}
			oModel.setProperty("/sub", { days: aDays, hours: aHours, day: "1", hour: "8" });
			if (!this._pDialog) {
				this._pDialog = this.loadFragment({ name: "zdh.main.screens.reports.Subscribe" });
			}
			this._pDialog.then(function (oDialog) {
				oDialog.open();
			});
		},

		onSubscribeCancel: function () {
			this.byId("subDialog").close();
		},

		/**
		 * ZDH_RPT_SUB satırı: süzgeç "SECTOR=..;REPO=..;TYPE=.." (ZCL_DH_MAIL=>sub_filter).
		 * Aynı rapor, gün ve saatte kişinin aboneliği varsa yenisi açılmaz, o güncellenir.
		 */
		onSubscribeSave: function () {
			var oModel = this.getView().getModel("rep"), oUi = oModel.getProperty("/ui"), oSub = oModel.getProperty("/sub"),
				sDay = oSub.days[Number(oSub.day) - 1].text, sHour = oSub.hours[Number(oSub.hour)].text,
				oRpt = this.getOwnerComponent().getModel("rpt"),
				oData = {
					// Uname arka uçta salt okunur; oluşturan kullanıcı yazılır.
					Report: oModel.getProperty("/code"),
					Filter: "SECTOR=" + oUi.sector + ";REPO=" + oUi.repo + ";TYPE=" + oUi.doctype,
					Weekday: Number(oSub.day),
					Hour: Number(oSub.hour),
					Active: true
				},
				that = this;
			this.byId("subDialog").close();
			return oRpt.bindList("/ReportSub", null, null, [new Filter("Report", FilterOperator.EQ, oData.Report),
				new Filter("Weekday", FilterOperator.EQ, oData.Weekday), new Filter("Hour", FilterOperator.EQ, oData.Hour)])
				.requestContexts(0, 1).then(function (aCtx) {
					var oCtx;
					if (aCtx.length) {
						return Promise.all([aCtx[0].setProperty("Filter", oData.Filter), aCtx[0].setProperty("Active", true)]);
					}
					oCtx = oRpt.bindList("/ReportSub").create(oData);
					return oCtx.created().catch(function (oError) {
						// Başarısız oluşturma kuyrukta kalıp bir sonraki istekte yeniden gönderilmesin.
						oCtx.delete().catch(function () { /* zaten silindi */ });
						throw oError;
					});
				}).then(function () {
					MessageToast.show(that._text("rptSubSaved", [sDay, sHour]));
				}, function (oError) {
					MessageBox.error(oError.message);
				});
		}
	});
});
