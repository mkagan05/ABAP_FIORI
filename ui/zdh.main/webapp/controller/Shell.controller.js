sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Sorter",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageBox",
	"zdh/main/model/Menu",
	"zdh/main/screens/shares/SharesModel"
], function (Controller, Fragment, JSONModel, Sorter, DateFormat, MessageBox, Menu, SharesModel) {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_collab.v0001.";
	var TIME = DateFormat.getDateTimeInstance({ style: "short" });
	var ICON = { TASK: "sap-icon://task", MENTION: "sap-icon://comment", SHARE: "sap-icon://share-2",
		SHARE_READ: "sap-icon://show", SHARE_APPR: "sap-icon://approvals", FOLLOW: "sap-icon://favorite" };

	return Controller.extend("zdh.main.controller.Shell", {
		onInit: function () {
			this.getView().setModel(new JSONModel({ items: [], unread: 0, busy: false }), "nt");
			this._fnHash = this._syncSelection.bind(this);
			window.addEventListener("hashchange", this._fnHash);
			this._syncSelection();
		},

		onExit: function () {
			window.removeEventListener("hashchange", this._fnHash);
		},

		text: function (sKey, aArgs) {
			return sKey ? this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs) : "";
		},

		onToggleMenu: function () {
			var oView = this.getOwnerComponent().getModel("view");
			oView.setProperty("/expanded", !oView.getProperty("/expanded"));
		},

		onItemSelect: function (oEvent) {
			var sKey = oEvent.getParameter("item").getKey();
			if (sKey.indexOf("grp:") === 0) {
				// Grup başlığı yalnız başlıktır; seçimi geri al.
				this._syncSelection();
				return;
			}
			this.getOwnerComponent().getModel("view").setProperty("/selectedKey", sKey);
			this.getOwnerComponent().navToItem(sKey);
		},

		onTabSelect: function (oEvent) {
			this.getOwnerComponent().navToAdminPath(oEvent.getParameter("key"));
		},

		/** Genel arama: belge gezginini ?q= ile açar (M7d Ruling 1); metin gezginin arama kutusuna yazılır. */
		onSearch: function (oEvent) {
			var sText = (oEvent.getParameter("query") || "").trim();
			if (oEvent.getParameter("clearButtonPressed") || !sText) {
				return;
			}
			this.getOwnerComponent().getRouter().navTo("explorer", { "?query": { q: sText } });
		},

		onTasks: function () {
			this.getOwnerComponent().navToItem("tasks");
		},

		/** Zil: son 20 bildirim, okunmamışlar kalın. */
		onNotifications: function (oEvent) {
			var oButton = oEvent.getSource(), that = this;
			if (!this._pNotif) {
				this._pNotif = Fragment.load({ id: this.getView().getId(), name: "zdh.main.view.Notifications", controller: this })
					.then(function (oPopover) {
						that.getView().addDependent(oPopover);
						return oPopover;
					});
			}
			this._loadNotifications();
			return this._pNotif.then(function (oPopover) {
				oPopover.openBy(oButton);
			});
		},

		_collab: function () {
			return this.getOwnerComponent().getModel("collab");
		},

		_loadNotifications: function () {
			var oNt = this.getView().getModel("nt"), that = this;
			oNt.setProperty("/busy", true);
			var oBinding = this._collab().bindList("/Notification", null, [new Sorter("CreatedAt", true)]);
			return oBinding.requestContexts(0, 20).then(function (a) {
				var aItems = a.map(function (c) {
					var o = c.getObject();
					return Object.assign({}, o, {
						text: SharesModel.notifText(o, that.text.bind(that)),
						time: o.CreatedAt ? TIME.format(new Date(o.CreatedAt)) : "",
						icon: ICON[o.Kind] || "sap-icon://bell"
					});
				});
				oNt.setData({ items: aItems, busy: false, unread: aItems.filter(function (o) { return !o.IsRead; }).length });
				oBinding.destroy();
			}, function (oError) {
				oNt.setProperty("/busy", false);
				oBinding.destroy();
				MessageBox.error(oError.message || String(oError));
			});
		},

		_notifChanged: function () {
			this.getOwnerComponent().getEventBus().publish("zdh", "notifChanged");
		},

		_execute: function (sPath) {
			var oOp = this._collab().bindContext(sPath, null, { $$groupId: "$direct" });
			// ui5lint-disable-next-line no-deprecated-api -- 1.108'de invoke() yok
			return oOp.execute();
		},

		/** Bildirime tıklayınca okundu yapılır ve bağlantısına gidilir. */
		onNotifPress: function (oEvent) {
			var o = oEvent.getSource().getBindingContext("nt").getObject(), that = this;
			var oTarget = SharesModel.linkTarget(o.Link);
			var pRead = o.IsRead ? Promise.resolve() : this._execute("/Notification(" + o.NotifId + ")/" + NS + "markRead(...)")
				.then(function () { that._notifChanged(); }, function () { return null; });
			this._pNotif.then(function (oPopover) { oPopover.close(); });
			var oComponent = this.getOwnerComponent();
			if (oTarget && oTarget.kind === "doc") {
				oComponent.toDocument(oTarget.id);
			} else if (oTarget && oTarget.route) {
				oComponent.getRouter().navTo(oTarget.route, oTarget.query ? { "?query": oTarget.query } : {});
			}
			return pRead;
		},

		onAllRead: function () {
			var that = this;
			return this._execute("/Notification/" + NS + "markAllRead(...)").then(function () {
				that._notifChanged();
				return that._loadNotifications();
			}, function (oError) {
				MessageBox.error(oError.message || String(oError));
			});
		},

		onLanguage: function (oEvent) {
			var that = this, oSelect = oEvent.getSource(), oPrevious = oEvent.getParameter("previousSelectedItem");
			return this.getOwnerComponent().switchLanguage(oEvent.getParameter("selectedItem").getKey()).catch(function (oError) {
				// Kaydedilemedi: sayfa yenilenmez; seçim eski dile döner ve neden gösterilir.
				if (oPrevious) {
					oSelect.setSelectedKey(oPrevious.getKey());
				}
				MessageBox.error(that.text("langSaveFailed", [oError.code === "NO_USER" ? that.text("langNoUser") :
					oError.message || String(oError)]));
			});
		},

		onProfile: function () {
			this.getOwnerComponent().navToAdminPath("UserPref");
		},

		_syncSelection: function () {
			var sHash = window.location.hash,
				sKey = Menu.keyFromHash(sHash),
				oView = this.getOwnerComponent().getModel("view"),
				oItem = sKey && Menu.item(sKey);
			if (sKey) {
				oView.setProperty("/selectedKey", sKey);
			}
			oView.setProperty("/tabs", (oItem && oItem.tabs) || []);
			oView.setProperty("/tab", Menu.tabFromHash(sHash));
			// Bağlama yazılmadan seçili kalmış grup başlığını düzelt.
			this.byId("sideNav").setSelectedKey(oView.getProperty("/selectedKey"));
		}
	});
});
