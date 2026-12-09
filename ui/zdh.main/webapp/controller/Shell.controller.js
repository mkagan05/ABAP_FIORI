sap.ui.define(["sap/ui/core/mvc/Controller", "zdh/main/model/Menu"], function (Controller, Menu) {
	"use strict";

	var GROUP_ICONS = { content: "sap-icon://documents", config: "sap-icon://wrench", auth: "sap-icon://locked", system: "sap-icon://it-system" };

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

		groupIcon: function (sKey) {
			return GROUP_ICONS[sKey] || "";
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

		_syncSelection: function () {
			var sKey = Menu.keyFromHash(window.location.hash);
			var oView = this.getOwnerComponent().getModel("view");
			if (sKey) {
				oView.setProperty("/selectedKey", sKey);
			}
			// Bağlama yazılmadan seçili kalmış grup başlığını düzelt.
			this.byId("sideNav").setSelectedKey(oView.getProperty("/selectedKey"));
		}
	});
});
