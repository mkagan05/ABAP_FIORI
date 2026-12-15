sap.ui.define([
	"./QualityBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"zdh/lib/chartOptions",
	"./QualityModel"
], function (QualityBase, JSONModel, MessageToast, chartOptions, QualityModel) {
	"use strict";

	var TONE = { neutral: "None", warn: "Warning", bad: "Error", good: "Success", info: "Information" };

	function donut(aItems) {
		return chartOptions.donut(aItems.map(function (x) { return { name: x.text, value: x.value }; }));
	}

	/**
	 * Kalite paneli (prototip "qpanel", plan M6): 6 KPI, bekleyen okuma onaylarım ("Okudum, anladım"),
	 * gözden geçirme takvimi, okuma onayı durumu (hatırlatma) ve kategori/durum halkaları. Veri ZUI_DH_QM.
	 */
	return QualityBase.extend("zdh.main.screens.quality.QualityPanel", {
		onInit: function () {
			this._oState = new JSONModel({
				busy: false, saving: false, kpis: [], mine: [], mineText: "", calendar: [], ackStatus: [], ackRow: {},
				charts: { cat: null, st: null }
			});
			this.getView().setModel(this._oState, "qp");
			this.getOwnerComponent().getRouter().getRoute("qpanel").attachPatternMatched(this._refresh, this);
		},

		_refresh: function () {
			var that = this, oHttp = this._http(), oState = this._oState, fnText = this._text.bind(this);
			oState.setProperty("/busy", true);
			return Promise.all([
				oHttp.get(QualityModel.DOC_PATH),
				oHttp.get(QualityModel.CR_PATH),
				oHttp.get("QAck?$filter=" + encodeURIComponent("IsMine eq true and Status eq 'P'") + "&$orderby=DueDate&$top=1000")
			]).then(function (a) {
				var aDocs = a[0].value || [], aCrs = a[1].value || [], aMine = QualityModel.myAcks(a[2].value || []);
				oState.setProperty("/kpis", QualityModel.panelKpis(aDocs, aCrs, fnText).map(function (k) {
					return Object.assign(k, { tone: TONE[k.state] });
				}));
				oState.setProperty("/mine", aMine.map(function (r) {
					return Object.assign({}, r, { revText: fnText("qdRev", [r.Rev]), due: that._date(r.DueDate),
						statusText: fnText("qaSt" + r.StatusShown), valueState: that.VALUE_STATE[QualityModel.statusState(r.StatusShown, "ack")] });
				}));
				oState.setProperty("/mineText", fnText("qpOpen", [aMine.length]));
				oState.setProperty("/calendar", QualityModel.calendar(aDocs, new Date(), fnText).map(function (r) {
					return Object.assign(r, { valueState: that.VALUE_STATE[r.state] });
				}));
				oState.setProperty("/ackStatus", QualityModel.ackStatus(aDocs).map(function (r) {
					return Object.assign(r, { revText: fnText("qdRev", [r.rev]), valueState: that.VALUE_STATE[r.state] });
				}));
				oState.setProperty("/charts", { cat: donut(QualityModel.byCategory(aDocs, fnText)),
					st: donut(QualityModel.byStatus(aDocs, fnText)) });
				oState.setProperty("/busy", false);
			}).catch(this._fail.bind(this));
		},

		onKpi: function (oEvent) {
			var sGo = oEvent.getSource().getBindingContext("qp").getProperty("go");
			if (sGo) {
				this.getOwnerComponent().navToItem(sGo);
			}
		},

		onDocs: function () {
			this.getOwnerComponent().navToItem("qdocs");
		},

		onNewCr: function () {
			this.getOwnerComponent().getRouter().navTo("qcr", { "?query": { "new": "1" } });
		},

		onRead: function (oEvent) {
			this.getOwnerComponent().toDocument(oEvent.getSource().getBindingContext("qp").getProperty("DocId"));
		},

		onAck: function (oEvent) {
			this._oState.setProperty("/ackRow", oEvent.getSource().getBindingContext("qp").getObject());
			this._dialog("AckConfirm").then(function (o) { o.open(); });
		},

		onAckConfirm: function (oEvent) {
			var that = this, oState = this._oState, r = oState.getProperty("/ackRow"), oDialog = oEvent.getSource().getParent();
			oState.setProperty("/saving", true);
			this._http().post("QAck(QdocId=" + r.QdocId + ",Rev=" + r.Rev + ",Uname='" + encodeURIComponent(r.Uname) + "')/" + this.NS +
				"acknowledge", {}).then(function () {
				oState.setProperty("/saving", false);
				oDialog.close();
				MessageToast.show(that._text("qpAcked"));
				that.getOwnerComponent().getEventBus().publish("zdh", "ackChanged");
				return that._refresh();
			}).catch(function (e) {
				oDialog.close();
				that._fail(e);
			});
		},

		onCalendar: function (oEvent) {
			var sId = oEvent.getSource().getBindingContext("qp").getProperty("id");
			this.getOwnerComponent().getRouter().navTo("qdocs", { "?query": { id: this._short(sId) } });
		},

		onRemind: function (oEvent) {
			var that = this, sId = oEvent.getSource().getBindingContext("qp").getProperty("id");
			this._http().post("QDoc(" + sId + ")/" + this.NS + "remind", {}, "*").then(function (o) {
				MessageToast.show(that._text("qdReminded", [o.ItemCount]));
			}).catch(this._fail.bind(this));
		}
	});
});
