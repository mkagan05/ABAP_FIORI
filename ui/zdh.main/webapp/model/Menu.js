sap.ui.define([], function () {
	"use strict";

	/**
	 * Sol menü: prototipin (MAKİ) grupları, Aşama 1'de yapılmış ekranlarla. Yapılmamış ekranlar
	 * (gösterge paneli, görevler, raporlar, akışlar, paylaşımlar, entegrasyonlar) menüde yok.
	 * target.route: kabuğun yolu; target.child: yönetim bileşenindeki Fiori elements yolu.
	 * admin: yalnız ZDH_APP 02 yetkilisine (AdminCheck) gösterilir; asıl denetim arka uçtadır.
	 */
	var GROUPS = [
		{ key: "content", textKey: "grpContent", items: [
			{ key: "docs", textKey: "navDocs", icon: "sap-icon://documents", target: { route: "docs" } },
			{ key: "cabinet", textKey: "navCabinet", icon: "sap-icon://folder", target: { route: "cabinet" } },
			{ key: "upload", textKey: "navUpload", icon: "sap-icon://upload", target: { route: "upload" } }
		] },
		{ key: "config", textKey: "grpConfig", admin: true, items: [
			{ key: "doctypes", textKey: "navDocTypes", icon: "sap-icon://document-text", entity: "DocType" },
			{ key: "cabinettpl", textKey: "navCabinetTpl", icon: "sap-icon://tree", entity: "CabinetTpl" },
			{ key: "valuelists", textKey: "navValueLists", icon: "sap-icon://list", entity: "ValueList" },
			{ key: "repos", textKey: "navRepos", icon: "sap-icon://database", entity: "Repo" },
			{ key: "config", textKey: "navConfig", icon: "sap-icon://action-settings", entity: "Config" }
		] },
		{ key: "auth", textKey: "grpAuth", admin: true, items: [
			{ key: "org", textKey: "navOrg", icon: "sap-icon://org-chart", entity: "Org" },
			{ key: "roles", textKey: "navRoles", icon: "sap-icon://role", entity: "Role" },
			{ key: "users", textKey: "navUsers", icon: "sap-icon://group", entity: "UserRole" }
		] },
		{ key: "system", textKey: "grpSystem", items: [
			{ key: "audit", textKey: "navAudit", icon: "sap-icon://history", entity: "Audit", admin: true },
			{ key: "accesslog", textKey: "navAccessLog", icon: "sap-icon://shield", entity: "AccessLog", admin: true },
			{ key: "trash", textKey: "navTrash", icon: "sap-icon://delete", target: { route: "trash" } },
			{ key: "settings", textKey: "navSettings", icon: "sap-icon://user-settings", entity: "UserPref" }
		] }
	];

	function withTarget(oItem) {
		var oCopy = Object.assign({}, oItem);
		oCopy.route = oItem.entity ? "admin" : oItem.target.route;
		oCopy.target = oItem.entity ? { route: "admin", path: oItem.entity } : oItem.target;
		return oCopy;
	}

	var Menu = {
		/**
		 * @param {boolean} bAdmin kullanıcı yönetici mi
		 * @returns {object[]} görünen gruplar ve öğeleri
		 */
		build: function (bAdmin) {
			return GROUPS.filter(function (oGroup) {
				return bAdmin || !oGroup.admin;
			}).map(function (oGroup) {
				return {
					key: oGroup.key,
					textKey: oGroup.textKey,
					items: oGroup.items.filter(function (o) {
						return bAdmin || !o.admin;
					}).map(withTarget)
				};
			});
		},

		/** @returns {object|undefined} menü öğesi (hedefiyle) */
		item: function (sKey) {
			var oFound;
			GROUPS.forEach(function (oGroup) {
				oGroup.items.forEach(function (o) {
					if (o.key === sKey) {
						oFound = withTarget(o);
					}
				});
			});
			return oFound;
		},

		/**
		 * Karmadan (FLP: "#DocHub-manage&/<kabuk>&/<önek>/<alt>") seçili öğe.
		 * @param {string} sHash location.hash
		 * @returns {string} öğe anahtarı; bilinmiyorsa ""
		 */
		keyFromHash: function (sHash) {
			var aParts = (sHash || "").split("&/");
			var sRoute = (aParts[1] || "docs").split("?")[0];
			if (sRoute === "" || sRoute === "docs") {
				return "docs";
			}
			if (sRoute !== "admin") {
				return Menu.item(sRoute) ? sRoute : "";
			}
			var sEntity = ((aParts[2] || "").replace(/^a\//, "").match(/^[A-Za-z]+/) || [""])[0];
			var sKey = "";
			GROUPS.forEach(function (oGroup) {
				oGroup.items.forEach(function (o) {
					if (o.entity && o.entity === sEntity) {
						sKey = o.key;
					}
				});
			});
			return sKey;
		}
	};
	return Menu;
});
