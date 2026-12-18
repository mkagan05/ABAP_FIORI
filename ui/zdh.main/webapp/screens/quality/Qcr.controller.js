sap.ui.define([
	"./QualityBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"./QualityModel"
], function (QualityBase, JSONModel, MessageToast, QualityModel) {
	"use strict";

	var TONE = { neutral: "None", warn: "Warning", bad: "Error", good: "Success", info: "Information" };

	/**
	 * Değişiklik talepleri (prototip "qcr", plan M6): 4 KPI, talep listesi, ayrıntı ve karar (Kabul et / notlu Reddet),
	 * yeni talep penceresi (?new=1 ile açılır; ?id= ile talep seçilir). Veri ZUI_DH_QM QCr.
	 */
	return QualityBase.extend("zdh.main.screens.quality.Qcr", {
		onInit: function () {
			var fnText = this._text.bind(this);
			this._oState = new JSONModel({
				busy: false, saving: false, kpis: [], crs: [], rows: [], selId: "", sel: {}, note: "", nw: {}, err: {}, qdocs: [],
				reasons: ["D", "I", "M", "A", "O"].map(function (k) { return { key: k, text: fnText("qcReason" + k) }; }),
				prios: ["N", "H"].map(function (k) { return { key: k, text: fnText("qcPrio" + k) }; })
			});
			this.getView().setModel(this._oState, "qc");
			this.getOwnerComponent().getRouter().getRoute("qcr").attachPatternMatched(this._onMatched, this);
		},

		_onMatched: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {};
			var that = this;
			return this._refresh(this._guid(oQuery.id)).then(function () {
				if (oQuery["new"]) {
					that.onNew();
				}
			}).catch(this._fail.bind(this));
		},

		_refresh: function (sId) {
			var that = this, oState = this._oState, fnText = this._text.bind(this);
			oState.setProperty("/busy", true);
			return Promise.all([this._http().get(QualityModel.CR_PATH), this._http().get(QualityModel.DOC_PATH)]).then(function (a) {
				var aCrs = a[0].value || [];
				oState.setProperty("/crs", aCrs);
				oState.setProperty("/qdocs", (a[1].value || []).filter(function (d) { return d.Status !== "W"; }));
				oState.setProperty("/kpis", QualityModel.crKpis(aCrs, new Date(), fnText).map(function (k) {
					return Object.assign(k, { tone: TONE[k.state] });
				}));
				oState.setProperty("/rows", aCrs.map(function (c) {
					var sDec = c.DecAt ? [c.DecByName, that._date(c.DecAt), c.DecNote].filter(Boolean).join(" · ") : "";
					return Object.assign({}, c, { at: that._date(c.CreatedAt), reasonText: fnText("qcReason" + c.Reason),
						prioText: fnText("qcPrio" + c.Prio), statusText: fnText("qcSt" + c.Status), decText: sDec,
						valueState: that.VALUE_STATE[QualityModel.statusState(c.Status, "cr")] });
				}));
				oState.setProperty("/busy", false);
				var sSel = sId || oState.getProperty("/selId"), aRows = oState.getProperty("/rows");
				that._select(aRows.some(function (r) { return r.CrId === sSel; }) ? sSel : (aRows[0] && aRows[0].CrId));
			});
		},

		_select: function (sId) {
			var oState = this._oState;
			var oRow = oState.getProperty("/rows").filter(function (r) { return r.CrId === sId; })[0];
			oState.setProperty("/selId", oRow ? sId : "");
			oState.setProperty("/sel", oRow || {});
			oState.setProperty("/note", "");
			oState.setProperty("/err", {});
		},

		onSelect: function (oEvent) {
			this._select(oEvent.getParameter("listItem").getBindingContext("qc").getProperty("CrId"));
		},

		onFieldChange: function (oEvent) {
			var oSource = oEvent.getSource();
			if (oSource.getValueState() === "Error") {
				oSource.setValueState("None");
			}
		},

		onOpenQdoc: function () {
			this.getOwnerComponent().getRouter().navTo("qdocs", { "?query": { id: this._short(this._oState.getProperty("/sel/QdocId")) } });
		},

		_decide: function (sAction, fnToast) {
			var that = this, oState = this._oState, oCr = oState.getProperty("/sel");
			oState.setProperty("/saving", true);
			return this._http().post("QCr(" + oCr.CrId + ")/" + this.NS + sAction, { Note: (oState.getProperty("/note") || "").trim() })
				.then(function () {
					oState.setProperty("/saving", false);
					return that._refresh(oCr.CrId);
				}).then(function () {
					MessageToast.show(fnToast(oCr));
				}).catch(this._fail.bind(this));
		},

		onAccept: function () {
			var that = this;
			this._decide("accept", function (oCr) { return that._text("qcAccepted", [oCr.QdocCode]); });
		},

		onReject: function () {
			var that = this;
			if (!(this._oState.getProperty("/note") || "").trim()) {
				this._oState.setProperty("/err/Note", "Error");
				MessageToast.show(this._text("qcNeedNote"));
				return;
			}
			this._decide("reject", function () { return that._text("qcRejected"); });
		},

		onNew: function () {
			var oState = this._oState, aDocs = oState.getProperty("/qdocs");
			var sDoc = oState.getProperty("/sel/QdocId");
			if (!aDocs.some(function (d) { return d.QdocId === sDoc; })) {
				sDoc = aDocs[0] ? aDocs[0].QdocId : "";
			}
			oState.setProperty("/nw", { QdocId: sDoc, Reason: "D", Prio: "N", Text: "" });
			oState.setProperty("/err", {});
			this._dialog("NewCr").then(function (o) { o.open(); });
		},

		onNewOk: function (oEvent) {
			var that = this, oState = this._oState, o = oState.getProperty("/nw"), oDialog = oEvent.getSource().getParent();
			var sText = (o.Text || "").trim();
			oState.setProperty("/err", { QdocId: o.QdocId ? "None" : "Error", Text: sText ? "None" : "Error" });
			if (!o.QdocId || !sText) {
				return;
			}
			oState.setProperty("/saving", true);
			this._http().post("QCr", { QdocId: o.QdocId, Reason: o.Reason, Prio: o.Prio, Text: sText }).then(function (oNew) {
				oState.setProperty("/saving", false);
				oDialog.close();
				// Numara kaydetmede (ZCL_DH_NUMBER) verilir: yanıt yerine yeniden okunan satırdan alınır.
				return that._refresh(oNew.CrId).then(function () {
					MessageToast.show(that._text("qcCreated", [oState.getProperty("/sel/CrNo") || oNew.CrNo]));
				});
			}).catch(this._fail.bind(this));
		}
	});
});
