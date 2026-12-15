sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Sorter",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"./SharesModel",
	"zdh/main/model/Once"
], function (Controller, JSONModel, Sorter, DateFormat, MessageToast, MessageBox, SharesModel, Once) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_collab.v0001.";
	var DAY = DateFormat.getDateInstance({ pattern: "d MMM" });

	function read(oModel, sPath, aSorters, iTop) {
		return oModel.bindList(sPath, null, aSorters).requestContexts(0, iTop).then(function (a) {
			return a.map(function (c) { return c.getObject(); });
		});
	}

	/**
	 * Paylaşımlar (prototip "shares"): KPI'lar, paylaşım tablosu (iptal, yöneticide onay/red), dış paylaşım
	 * kuralları ve son 14 günün açılışları. Veri ZUI_DH_COLLAB (model "collab").
	 */
	return Controller.extend("zdh.main.screens.shares.Shares", {
		onInit: function () {
			this.getView().setModel(new JSONModel({
				busy: false, kpis: SharesModel.kpiTiles(null, this._text.bind(this)), rows: [], rules: [], chart: {}
			}), "sh");
			this.getOwnerComponent().getRouter().getRoute("shares").attachPatternMatched(this._load, this);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_collab: function () {
			return this.getOwnerComponent().getModel("collab");
		},

		_load: function () {
			var that = this, oSh = this.getView().getModel("sh"), oCollab = this._collab(), fnText = this._text.bind(this);
			var oComponent = this.getOwnerComponent();
			oSh.setProperty("/busy", true);
			var sError = "";
			function soft(p) {
				return p.catch(function (oError) {
					sError = oError.message || String(oError);
					return [];
				});
			}
			return Promise.all([
				soft(read(oCollab, "/ShareKpi", null, 1)),
				soft(read(oCollab, "/Share", [new Sorter("CreatedAt", true)], 500)),
				soft(read(oCollab, "/ShareRules", null, 1)),
				soft(read(oCollab, "/ShareOpenDaily", [new Sorter("StatDate")], 14)),
				soft(read(oCollab, "/UserName", null, 1000)),
				oComponent.adminChecked || Promise.resolve(false)
			]).then(function (a) {
				var mUsers = {};
				a[4].forEach(function (u) { mUsers[u.Uname] = u.Name; });
				oSh.setProperty("/kpis", SharesModel.kpiTiles(a[0][0], fnText));
				oSh.setProperty("/rows", SharesModel.rows(a[1], fnText, mUsers, !!a[5]));
				oSh.setProperty("/rules", SharesModel.rulesRows(a[2][0], fnText));
				oSh.setProperty("/chart", SharesModel.openChart(a[3], fnText, function (s) {
					return DAY.format(new Date(s + "T00:00:00"));
				}));
				oSh.setProperty("/busy", false);
				if (sError) {
					MessageBox.error(sError);
				}
			});
		},

		_row: function (oEvent) {
			return oEvent.getSource().getBindingContext("sh").getObject();
		},

		onOpenDoc: function (oEvent) {
			var sDocId = this._row(oEvent).docId;
			if (sDocId) {
				this.getOwnerComponent().toDocument(sDocId);
			}
		},

		/** Bağlı eylem (revoke / approve / reject), sonra liste yeniden okunur. */
		_act: function (oRow, sAction, sDoneKey) {
			var that = this;
			return Once.run(this, "act:" + oRow.id, function () {
				var oOp = that._collab().bindContext("/Share(" + oRow.id + ")/" + NS + sAction + "(...)", null, { $$groupId: "$direct" });
				// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
				return oOp.execute().then(function () {
					MessageToast.show(that._text(sDoneKey));
					return that._load();
				}, function (oError) {
					MessageBox.error(oError.message || String(oError));
				});
			});
		},

		onRevoke: function (oEvent) {
			var oRow = this._row(oEvent), that = this;
			MessageBox.confirm(this._text("shRevokeAsk", [oRow.target, oRow.recipient]), {
				emphasizedAction: MessageBox.Action.OK,
				onClose: function (sAction) {
					if (sAction === MessageBox.Action.OK) {
						that._act(oRow, "revoke", "shRevoked");
					}
				}
			});
		},

		onApprove: function (oEvent) {
			return this._act(this._row(oEvent), "approve", "shApproved");
		},

		onReject: function (oEvent) {
			return this._act(this._row(oEvent), "reject", "shRejected");
		},

		onEditRules: function () {
			this.getOwnerComponent().navToItem("roles");
		}
	});
});
