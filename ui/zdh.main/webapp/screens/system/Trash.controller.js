sap.ui.define([
	"./SysBase",
	"sap/ui/model/json/JSONModel",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"./SysModel"
], function (SysBase, JSONModel, MessageToast, MessageBox, SysModel) {
	"use strict";

	/**
	 * Çöp kutusu (prototip "trash"): kişinin görebildiği çöpteki belgeler (ZC_DH_Trash; silen, silinme, kalan gün),
	 * geri yükle (Document.restore), seçilenleri kalıcı sil: yönetici onay iletisiyle Document.purge, diğerleri
	 * Document.requestPurge (yöneticilere bildirim).
	 */
	return SysBase.extend("zdh.main.screens.system.Trash", {
		onInit: function () {
			this._oState = new JSONModel({ busy: false, saving: false, rows: [], selected: 0, lead: "" });
			this.getView().setModel(this._oState, "sys");
			this._route("trash", this._load);
		},

		_load: function () {
			var that = this;
			this._oState.setProperty("/lead", this._text("lead_trash"));
			this._oState.setProperty("/busy", true);
			return Promise.all([
				this._all("Trash?$orderby=" + encodeURIComponent("TrashedAt desc") + "&$top=1000"),
				this._all("DocTypeName?$top=1000").catch(function () { return []; }),
				this._all("User?$select=Uname,Name&$top=5000&$filter=" + encodeURIComponent("IsActiveEntity eq true"))
					.catch(function () { return []; })
			]).then(function (a) {
				var mType = {}, mUser = {};
				a[1].forEach(function (t) { mType[t.Doctype] = t.Text; });
				a[2].forEach(function (u) { mUser[u.Uname] = u.Name; });
				that._oState.setProperty("/rows", a[0].map(function (o) {
					var n = Math.max(0, Number(o.DaysLeft || 0));
					return Object.assign({}, o, {
						sub: o.Doctype, type: mType[o.Doctype] || o.Doctype, by: mUser[o.TrashedBy] || o.TrashedBy,
						at: that._dateOfTs(o.TrashedAt), left: that._text("sysDays", [n]), leftState: SysModel.daysState(n)
					});
				}));
				that.byId("trTable").removeSelections(true);
				that._oState.setProperty("/selected", 0);
				that._oState.setProperty("/busy", false);
			}).catch(this._fail.bind(this));
		},

		onSelect: function () {
			this._oState.setProperty("/selected", this.byId("trTable").getSelectedItems().length);
		},

		_docAction: function (sDocId, sAction) {
			// ZR_DH_Document etag master: eylem If-Match ister (C10).
			return this._http().post(this._entity("Document", { DocId: sDocId }) + "/" + this.NS + sAction, {}, "*");
		},

		onRestore: function (oEvent) {
			var that = this, sDocId = oEvent.getSource().getBindingContext("sys").getProperty("DocId");
			this._oState.setProperty("/busy", true);
			return this._docAction(sDocId, "restore").then(function () {
				MessageToast.show(that._text("trRestored"));
				return that._load();
			}).catch(this._fail.bind(this));
		},

		/** Seçilenler sırayla: biri hata verirse durur, o ana kadar silinenler listeden düşer. */
		_each: function (aIds, sAction) {
			var that = this;
			return aIds.reduce(function (p, sId) {
				return p.then(function (n) { return that._docAction(sId, sAction).then(function () { return n + 1; }); });
			}, Promise.resolve(0));
		},

		onPurge: function () {
			var that = this;
			var aIds = this.byId("trTable").getSelectedItems().map(function (i) {
				return i.getBindingContext("sys").getProperty("DocId");
			});
			if (!aIds.length) { return; }
			if (!this._isAdmin()) {
				this._oState.setProperty("/busy", true);
				this._each(aIds, "requestPurge").then(function () {
					that._oState.setProperty("/busy", false);
					MessageToast.show(that._text("trNeedApproval"));
				}).catch(this._fail.bind(this));
				return;
			}
			var sOk = this._text("trConfirmOk");
			MessageBox.warning(this._text("trConfirm", [aIds.length]), {
				title: this._text("trConfirmTitle"),
				actions: [sOk, MessageBox.Action.CANCEL],
				emphasizedAction: sOk,
				onClose: function (sAction) {
					if (sAction !== sOk) { return; }
					that._oState.setProperty("/busy", true);
					that._each(aIds, "purge").then(function (n) {
						MessageToast.show(that._text("trPurged", [n]));
						return that._load();
					}).catch(function (oError) {
						that._fail(oError);
						return that._load();
					});
				}
			});
		}
	});
});
