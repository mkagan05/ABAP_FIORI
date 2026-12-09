sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/m/MessageToast",
	"zdh/main/model/Menu",
	"zdh/lib/AppNav"
], function (Controller, MessageToast, Menu, AppNav) {
	"use strict";

	return Controller.extend("zdh.main.controller.Shell", {
		onInit: function () {
			this._fnHash = this._syncSelection.bind(this);
			window.addEventListener("hashchange", this._fnHash);
			this._syncSelection();
		},

		onExit: function () {
			window.removeEventListener("hashchange", this._fnHash);
		},

		text: function (sKey) {
			return sKey ? this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey) : "";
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

		/** Genel arama: belge gezginini açar ve metni filtre çubuğunun arama alanına yazar. */
		onSearch: function (oEvent) {
			var sText = (oEvent.getParameter("query") || "").trim();
			if (oEvent.getParameter("clearButtonPressed") || !sText) {
				return;
			}
			AppNav.setListSearch(sText);
			this.getOwnerComponent().navToItem("explorer");
		},

		onTasks: function () {
			this.getOwnerComponent().navToItem("tasks");
		},

		onNotifications: function () {
			MessageToast.show(this.text("noNotifications"));
		},

		onLanguage: function (oEvent) {
			this.getOwnerComponent().switchLanguage(oEvent.getParameter("selectedItem").getKey());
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
