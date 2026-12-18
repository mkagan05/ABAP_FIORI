sap.ui.define([], function () {
	"use strict";

	/**
	 * Sol menü: prototipteki (ui/prototype/core.js MENU) 7 grup ve öğeler, aynı sıra ve anahtarlarla.
	 * also: bu öğeye ait başka yönetim sayfaları (varlık kümeleri; karmadan seçim için).
	 * target.route: kabuğun yolu; target.path: yönetim bileşenindeki liste karması (varlık kümesi);
	 * target.route "soon": ekran henüz yapım aşamasında (yer tutucu sayfa). route ile path birlikteyse menü kabuk
	 * ekranını açar; path yalnız o varlığın yönetim sayfasının hangi öğeye ait olduğunu söyler (karmadan seçim).
	 * tabs: aynı menü öğesinin altındaki yönetim sayfaları (üst çubukta sekme olarak görünür).
	 * admin: yalnız ZDH_APP 02 yetkilisine (AdminCheck) gösterilir; asıl denetim arka uçtadır.
	 */
	var GROUPS = [
		{ key: "general", textKey: "grpGeneral", icon: "sap-icon://home", items: [
			{ key: "dash", textKey: "navDash", icon: "sap-icon://business-objects-experience", route: "dash" },
			{ key: "tasks", textKey: "navTasks", icon: "sap-icon://task", route: "tasks" },
			{ key: "reports", textKey: "navReports", icon: "sap-icon://bar-chart", route: "reports" }
		] },
		{ key: "content", textKey: "grpContent", icon: "sap-icon://documents", items: [
			{ key: "explorer", textKey: "navExplorer", icon: "sap-icon://search", route: "explorer" },
			{ key: "cabinets", textKey: "navCabinets", icon: "sap-icon://folder", route: "cabinets" },
			{ key: "evrak", textKey: "navEvrak", icon: "sap-icon://inbox", route: "registry" },
			{ key: "upload", textKey: "navUpload", icon: "sap-icon://upload", route: "upload" },
			{ key: "shares", textKey: "navShares", icon: "sap-icon://share-2", route: "shares" }
		] },
		{ key: "quality", textKey: "grpQuality", icon: "sap-icon://quality-issue", items: [
			{ key: "qpanel", textKey: "navQPanel", icon: "sap-icon://shield", route: "qpanel" },
			{ key: "qdocs", textKey: "navQDocs", icon: "sap-icon://course-book", route: "qdocs" },
			{ key: "qcr", textKey: "navQCr", icon: "sap-icon://request", route: "qcr" },
			{ key: "qack", textKey: "navQAck", icon: "sap-icon://accept", route: "qack" }
		] },
		{ key: "config", textKey: "grpConfig", icon: "sap-icon://wrench", admin: true, items: [
			{ key: "doctypes", textKey: "navDocTypes", icon: "sap-icon://tag", app: "DTYPE", route: "doctypes", path: "DocType",
				also: ["ValueList"] },
			{ key: "cabtpl", textKey: "navCabTpl", icon: "sap-icon://grid", route: "cabtpl", path: "CabinetTpl" },
			{ key: "repos", textKey: "navRepos", icon: "sap-icon://it-host", app: "REPO", route: "repos", path: "Repo" }
		] },
		{ key: "workflow", textKey: "grpWorkflow", icon: "sap-icon://process", items: [
			{ key: "designer", textKey: "navDesigner", icon: "sap-icon://org-chart", admin: true, app: "FLOW", route: "designer" },
			{ key: "review", textKey: "navReview", icon: "sap-icon://inspection", route: "review" },
			{ key: "flows", textKey: "navFlows", icon: "sap-icon://line-charts", admin: true, app: "FLOW", route: "flows" },
			// SAP fonksiyonu ve kod sınıfı izin listeleri (ZDH_WF_FUNC, ZDH_WF_ACTION): yalnız ZDH_ADMIN bakar.
			{ key: "flowfuncs", textKey: "navFlowFuncs", icon: "sap-icon://syntax", admin: true, app: "FLOW", route: "flowfuncs" }
		] },
		{ key: "auth", textKey: "grpAuth", icon: "sap-icon://locked", admin: true, items: [
			{ key: "org", textKey: "navOrg", icon: "sap-icon://org-chart", app: "ORG", route: "org" },
			{ key: "roles", textKey: "navRoles", icon: "sap-icon://shield", app: "ROLE", route: "roles" },
			{ key: "users", textKey: "navUsers", icon: "sap-icon://group", app: "ROLE", route: "users" },
			{ key: "effective", textKey: "navEffective", icon: "sap-icon://key", app: "ROLE", route: "effective" }
		] },
		{ key: "system", textKey: "grpSystem", icon: "sap-icon://it-system", items: [
			{ key: "integ", textKey: "navInteg", icon: "sap-icon://connected", admin: true, route: "integ" },
			{ key: "audit", textKey: "navAudit", icon: "sap-icon://activity-items", admin: true, app: "AUDIT", route: "audit",
				path: "Audit" },
			{ key: "trash", textKey: "navTrash", icon: "sap-icon://delete", route: "trash" },
			{ key: "config", textKey: "navConfig", icon: "sap-icon://action-settings", admin: true, route: "config", path: "Config" }
		] }
	];

	function adminPath(oItem) {
		return oItem.path || (oItem.tabs && oItem.tabs[0].path);
	}

	function target(oItem) {
		if (oItem.route) {
			return { route: oItem.route };
		}
		var sPath = adminPath(oItem);
		return sPath ? { route: "admin", path: sPath } : { route: "soon", key: oItem.key };
	}

	function withTarget(oItem) {
		var oCopy = Object.assign({}, oItem);
		oCopy.target = target(oItem);
		return oCopy;
	}

	function eachItem(fn) {
		GROUPS.forEach(function (oGroup) {
			oGroup.items.forEach(fn);
		});
	}

	/** @returns {string} karmadaki yönetim varlık kümesi adı ("…&/admin&/a/<Varlık>(…)") */
	function adminEntity(aParts) {
		return ((aParts[2] || "").replace(/^a\//, "").match(/^[A-Za-z]+/) || [""])[0];
	}

	var Menu = {
		/**
		 * @param {boolean} bAdmin kullanıcı yönetici mi (ZDH_APP 02)
		 * @param {object} [mApp] kişinin rollerindeki APP izinleri ({DTYPE: 1, …}); şimdilik öğe açmaz
		 * @returns {object[]} görünen gruplar ve öğeleri (hedefleriyle); boş kalan grup gösterilmez
		 */
		build: function (bAdmin, mApp) { // eslint-disable-line no-unused-vars
			// Yönetici grubundaki ya da yönetici işaretli öğe yalnız PFCG yöneticisine (ZDH_APP 02). APP kodları
			// (rolde saklanır) sunucuda zorlanana dek öğe açmaz: arka uç bu ekranları yalnız yöneticiye verir
			// (M7a final Ruling).
			function visible(oGroup, o) {
				return bAdmin || (!oGroup.admin && !o.admin);
			}
			return GROUPS.map(function (oGroup) {
				return {
					key: oGroup.key,
					textKey: oGroup.textKey,
					icon: oGroup.icon,
					items: oGroup.items.filter(function (o) {
						return visible(oGroup, o);
					}).map(withTarget)
				};
			}).filter(function (oGroup) {
				return oGroup.items.length > 0;
			});
		},

		/**
		 * Sol menü için düz liste (UI5 1.108'de NavigationListGroup yok): grup başlığı + öğeleri.
		 * @param {object[]} aGroups build() sonucu
		 * @returns {object[]} {key, textKey, icon, header}
		 */
		flatten: function (aGroups) {
			var aFlat = [];
			aGroups.forEach(function (oGroup) {
				aFlat.push({ key: "grp:" + oGroup.key, textKey: oGroup.textKey, icon: "", header: true });
				oGroup.items.forEach(function (o) {
					aFlat.push({ key: o.key, textKey: o.textKey, icon: o.icon, header: false });
				});
			});
			return aFlat;
		},

		/**
		 * Rozet metni: 0 ya da boş → "", 99'dan büyük → "99+".
		 * @param {number} iCount sayı
		 * @returns {string} metin
		 */
		badgeText: function (iCount) {
			var i = Number(iCount) || 0;
			return i <= 0 ? "" : i > 99 ? "99+" : String(i);
		},

		/**
		 * Düz listeye rozetler (kopya): mCounts = { öğe anahtarı: sayı }.
		 * @param {object[]} aFlat flatten() sonucu
		 * @param {object} mCounts sayılar
		 * @returns {object[]} badge alanlı yeni liste
		 */
		withBadges: function (aFlat, mCounts) {
			return aFlat.map(function (o) {
				return Object.assign({}, o, { badge: Menu.badgeText(mCounts[o.key]) });
			});
		},

		/** @returns {object|undefined} menü öğesi (hedefiyle) */
		item: function (sKey) {
			var oFound;
			eachItem(function (o) {
				if (o.key === sKey) {
					oFound = withTarget(o);
				}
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
			var sRoute = (aParts[1] || "").split("?")[0];
			var sKey = "";
			if (sRoute === "") {
				return "dash";
			}
			if (sRoute === "docs") {
				return "explorer";
			}
			if (sRoute.indexOf("soon/") === 0) {
				return Menu.item(sRoute.slice(5)) ? sRoute.slice(5) : "";
			}
			if (sRoute !== "admin") {
				eachItem(function (o) {
					if (o.route === sRoute) {
						sKey = o.key;
					}
				});
				return sKey;
			}
			var sEntity = adminEntity(aParts);
			eachItem(function (o) {
				var bTab = (o.tabs || []).some(function (t) {
					return t.path === sEntity;
				}) || (o.also || []).indexOf(sEntity) >= 0;
				if (sEntity && (o.path === sEntity || bTab)) {
					sKey = o.key;
				}
			});
			return sKey;
		},

		/**
		 * @param {string} sHash location.hash
		 * @returns {string} yönetim sayfalarında karmadaki varlık kümesi (alt sekme anahtarı); değilse ""
		 */
		tabFromHash: function (sHash) {
			var aParts = (sHash || "").split("&/");
			return (aParts[1] || "").split("?")[0] === "admin" ? adminEntity(aParts) : "";
		}
	};
	return Menu;
});
