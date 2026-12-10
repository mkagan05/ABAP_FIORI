sap.ui.define([
	"./QualityBase",
	"sap/ui/model/json/JSONModel",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"zdh/lib/chartOptions",
	"zdh/lib/echartsTheme",
	"./QualityModel"
], function (QualityBase, JSONModel, DateFormat, MessageToast, chartOptions, echartsTheme, QualityModel) {
	"use strict";

	var DATETIME = DateFormat.getDateTimeInstance({ style: "short" });
	var C = echartsTheme.colors;
	var ACK_COLOR = { D: C.good, P: C.warn, L: C.bad };

	/**
	 * Okuma onayları (prototip "qack", plan M6): duruma / dokümana / aylara göre grafikler ve onay listesi
	 * (QAck DCL: kendi satırları ve CH yetkilisinin dokümanları), Excel'e aktarma. Veri ZUI_DH_QM QAck.
	 */
	return QualityBase.extend("zdh.main.screens.quality.Qack", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, rows: [], charts: { st: null, doc: null, month: null } });
			this.getView().setModel(this._oState, "qa");
			this.getOwnerComponent().getRouter().getRoute("qack").attachPatternMatched(this._refresh, this);
		},

		_refresh: function () {
			var that = this, oState = this._oState, fnText = this._text.bind(this);
			oState.setProperty("/busy", true);
			return this._http().get(QualityModel.ACK_PATH).then(function (o) {
				var aAcks = o.value || [];
				oState.setProperty("/rows", aAcks.map(function (a) {
					return { code: a.QdocCode, title: a.QdocTitle, rev: fnText("qdRev", [a.Rev]), user: a.UserName || a.Uname,
						due: that._date(a.DueDate), at: a.AckAt ? DATETIME.format(new Date(a.AckAt)) : "—",
						statusText: fnText("qaSt" + a.StatusShown),
						valueState: that.VALUE_STATE[QualityModel.statusState(a.StatusShown, "ack")] };
				}));
				var oCh = QualityModel.ackCharts(aAcks, new Date(), fnText);
				oState.setProperty("/charts", {
					st: chartOptions.donut(oCh.byStatus.map(function (x) { return { name: x.text, value: x.value, color: ACK_COLOR[x.key] }; })),
					doc: chartOptions.stackedBar(oCh.byDoc.map(function (x) { return x.key; }),
						[{ name: fnText("qaChDocSub"), data: oCh.byDoc.map(function (x) { return x.value; }) }], { horizontal: true }),
					month: chartOptions.stackedBar(oCh.byMonth.map(function (x) { return x.text; }),
						[{ name: fnText("qaStD"), data: oCh.byMonth.map(function (x) { return x.value; }) }])
				});
				oState.setProperty("/busy", false);
			}).catch(this._fail.bind(this));
		},

		onExcel: function () {
			var that = this, fnText = this._text.bind(this), aRows = this._oState.getProperty("/rows");
			sap.ui.require(["sap/ui/export/Spreadsheet"], function (Spreadsheet) {
				var oSheet = new Spreadsheet({
					workbook: { columns: [["qaColCode", "code"], ["qaColDoc", "title"], ["qaColRev", "rev"], ["qaColUser", "user"],
						["qaColDue", "due"], ["qaColAt", "at"], ["qaColStatus", "statusText"]].map(function (c) {
						return { label: fnText(c[0]), property: c[1], type: "String" };
					}) },
					dataSource: aRows,
					fileName: fnText("navQAck") + ".xlsx"
				});
				oSheet.build().then(function () {
					MessageToast.show(that._text("qaExcelDone"));
				}).finally(function () {
					oSheet.destroy();
				});
			});
		}
	});
});
