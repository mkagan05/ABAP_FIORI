sap.ui.define([
	"sap/ui/core/UIComponent",
	"zdh/lib/AppNav",
	"zdh/main/model/Menu",
	"zdh/main/model/AppPaths"
], function (UIComponent, AppNav, Menu, AppPaths) {
	"use strict";

	/**
	 * DocHub ana uygulama: Launchpad'de tek kutucuk (DocHub-manage). Sol menü + içerik alanı; diğer
	 * uygulamalar (belge gezgini, dolap, yükleme, yönetim) iç içe yönlendirmeyle içerik alanında açılır.
	 * Kendini zdh.lib.AppNav'a kabuk olarak kaydeder: belgeye gitmek kabuğun içinde kalır.
	 */
	return UIComponent.extend("zdh.main.Component", {
		metadata: { manifest: "json" },

		init: function () {
			var mPaths = AppPaths.missing(sap.ui.require.toUrl);
			if (Object.keys(mPaths).length) {
				sap.ui.loader.config({ paths: mPaths });
			}
			UIComponent.prototype.init.apply(this, arguments);
			this.getModel("view").setData({ expanded: true, selectedKey: "docs" });
			this.getModel("menu").setData({ groups: Menu.build(false) });
			AppNav.setShell(this);
			this.getRouter().attachRouteMatched(this._onRouteMatched, this);
			this.getRouter().initialize();
			this.adminChecked = this._checkAdmin();
		},

		exit: function () {
			AppNav.clearShell();
			AppNav.setListStatus("");
		},

		/** Çöp kutusu, belge gezgininin Status = T süzgeçli hâlidir (aynı bileşen örneği). */
		_onRouteMatched: function (oEvent) {
			AppNav.setListStatus(oEvent.getParameter("name") === "trash" ? "T" : "");
		},

		/** Yönetici menüsü: AdminCheck yalnız ZDH_APP 02 yetkilisine satır döndürür. */
		_checkAdmin: function () {
			var oMenu = this.getModel("menu");
			return this.getModel().bindList("/AdminCheck").requestContexts(0, 1).then(function (aContexts) {
				var bAdmin = aContexts.length > 0;
				oMenu.setProperty("/groups", Menu.build(bAdmin));
				return bAdmin;
			}, function () {
				return false;
			});
		},

		/** @returns {string} Launchpad niyeti ("#DocHub-manage&/") ya da uygulama tek başınaysa "#" */
		_hashPrefix: function () {
			var sIntent = (window.location.hash || "").split("&/")[0];
			return /^#[A-Za-z0-9]+-[A-Za-z0-9]+/.test(sIntent) ? sIntent.split("?")[0] + "&/" : "#";
		},

		/** @returns {string} kabuğun içindeki belge sayfası karması */
		documentHash: function (sDocId) {
			return this._hashPrefix() + "docs&/d/Document(DocId=" + sDocId + ")";
		},

		toDocument: function (sDocId) {
			this.getRouter().navTo("docs", {}, {
				explorer: { route: "DocumentObjectPage", parameters: { key: "DocId=" + sDocId } }
			});
		},

		/**
		 * Yönetim ekranına derin bağlantı karmasıyla git ("<niyet>&/admin&/a/<varlık>"). Üst yönlendiriciye
		 * bileşen hedef bilgisi (componentTargetInfo) vermek, yönetim bileşeni ilk kez yüklenirken Fiori
		 * Elements yönlendirmesini başlatılmadan bozar; karma ise bileşen açılırken kendi rotasını eşleştirir.
		 * @param {string} sPath yönetim uygulamasındaki liste karması (varlık kümesi adı)
		 */
		_navToAdmin: function (sPath) {
			window.location.hash = this._hashPrefix() + "admin&/a/" + sPath;
		},

		/**
		 * Menü öğesine git.
		 * @param {string} sKey Menu öğe anahtarı
		 */
		navToItem: function (sKey) {
			var oItem = Menu.item(sKey);
			if (!oItem) {
				return;
			}
			if (oItem.target.path) {
				this._navToAdmin(oItem.target.path);
			} else {
				this.getRouter().navTo(oItem.target.route);
			}
		}
	});
});
