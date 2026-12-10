sap.ui.define([
	"sap/ui/core/UIComponent",
	"zdh/lib/AppNav",
	"zdh/main/model/Menu",
	"sap/ui/core/Core",
	"zdh/lib/ODataHttp",
	"zdh/main/model/AppPaths",
	"zdh/main/model/LanguagePref",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator"
], function (UIComponent, AppNav, Menu, Core, ODataHttp, AppPaths, LanguagePref, Filter, FilterOperator) {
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
			this._oHttp = new ODataHttp(this.getManifestEntry("/sap.app/dataSources/mainService/uri"));
			this.getModel("view").setData({
				expanded: true, selectedKey: "dash", tabs: [], tab: "", soon: {}, admin: false,
				language: LanguagePref.normalize(this._uiLanguage()), initials: "", uname: "", taskCount: "", notifCount: ""
			});
			this._mCounts = {};
			this._setMenu(false);
			AppNav.setShell(this);
			this.getRouter().attachRouteMatched(this._onRouteMatched, this);
			// DocHub dili (ZDH_USER_PREF) iç içe uygulamalar yüklenmeden arayüze uygulanır.
			this.languageApplied = this._applyUserLanguage().then(function () {
				this.getRouter().initialize();
			}.bind(this));
			this.adminChecked = this._checkAdmin();
			// Açık görev ve okunmamış bildirim sayısı: açılışta, dakikada bir ve değişince
			// ("tasksChanged", "notifChanged").
			this.getEventBus().subscribe("zdh", "tasksChanged", this.refreshTaskCount, this);
			this.getEventBus().subscribe("zdh", "notifChanged", this.refreshNotifCount, this);
			this.getEventBus().subscribe("zdh", "ackChanged", this.refreshAckCount, this);
			this._iTaskTimer = setInterval(function () {
				this.refreshTaskCount();
				this.refreshNotifCount();
				this.refreshAckCount();
			}.bind(this), 60000);
			this.refreshTaskCount();
			this.refreshNotifCount();
			this.refreshAckCount();
		},

		_setMenu: function (bAdmin, mApp) {
			var aGroups = Menu.build(bAdmin, mApp);
			this.getModel("menu").setData({ groups: aGroups, items: Menu.withBadges(Menu.flatten(aGroups), this._mCounts) });
		},

		/**
		 * Kullanıcının açık görev sayısı (ZC_DH_Task yalnız atanana ve vekiline görünür): menü rozeti ve
		 * üst çubuktaki görev düğmesi. Servis yoksa sessizce boş kalır.
		 * @returns {Promise<number>} sayı
		 */
		refreshTaskCount: function () {
			var that = this, oWf = this.getModel("wf");
			var oBinding = oWf.bindList("/Task", null, null, [new Filter("Status", FilterOperator.EQ, "O")], { $count: true });
			return oBinding.requestContexts(0, 1).then(function () {
				var iCount = oBinding.getCount() || 0;
				that._mCounts.tasks = iCount;
				that.getModel("view").setProperty("/taskCount", Menu.badgeText(iCount));
				var oMenu = that.getModel("menu");
				oMenu.setProperty("/items", Menu.withBadges(oMenu.getProperty("/items"), that._mCounts));
				oBinding.destroy();
				return iCount;
			}, function () {
				oBinding.destroy();
				return 0;
			});
		},

		/**
		 * Bekleyen okuma onayım (QAck IsMine, Status P; gecikmiş dahil): Kalite paneli menü rozeti ("ackChanged").
		 * @returns {Promise<number>} sayı
		 */
		refreshAckCount: function () {
			var that = this;
			var oBinding = this.getModel("qm").bindList("/QAck", null, null, [new Filter("IsMine", FilterOperator.EQ, true),
				new Filter("Status", FilterOperator.EQ, "P")], { $count: true });
			return oBinding.requestContexts(0, 1).then(function () {
				var iCount = oBinding.getCount() || 0;
				that._mCounts.qpanel = iCount;
				var oMenu = that.getModel("menu");
				oMenu.setProperty("/items", Menu.withBadges(oMenu.getProperty("/items"), that._mCounts));
				oBinding.destroy();
				return iCount;
			}, function () {
				oBinding.destroy();
				return 0;
			});
		},

		/**
		 * Okunmamış bildirim sayısı (NotifCount yalnız kendi satırını döndürür): zil rozeti.
		 * @returns {Promise<number>} sayı
		 */
		refreshNotifCount: function () {
			var that = this, oBinding = this.getModel("collab").bindList("/NotifCount");
			return oBinding.requestContexts(0, 1).then(function (a) {
				var iCount = a[0] ? Number(a[0].getProperty("Unread")) || 0 : 0;
				that.getModel("view").setProperty("/notifCount", Menu.badgeText(iCount));
				oBinding.destroy();
				return iCount;
			}, function () {
				oBinding.destroy();
				return 0;
			});
		},

		_uiLanguage: function () {
			// ui5lint-disable-next-line no-deprecated-api -- hedef sürüm 1.108: Localization 1.120'de geldi
			return Core.getConfiguration().getLanguage();
		},

		_applyUserLanguage: function () {
			var oView = this.getModel("view"),
				that = this;
			return LanguagePref.current(this._oHttp).then(function (o) {
				oView.setProperty("/uname", o.uname);
				oView.setProperty("/initials", that._initials(o.uname));
				if (o.lang && LanguagePref.normalize(that._uiLanguage()) !== o.lang) {
					// ui5lint-disable-next-line no-deprecated-api -- hedef sürüm 1.108
					Core.getConfiguration().setLanguage(o.lang);
				}
				oView.setProperty("/language", o.lang || LanguagePref.normalize(that._uiLanguage()));
			});
		},

		/** @returns {string} profil düğmesi için baş harfler (Launchpad kullanıcısı, yoksa SAP kullanıcı adı) */
		_initials: function (sUname) {
			var oContainer = sap.ui.require("sap/ushell/Container"),
				sName = "";
			try {
				sName = oContainer && oContainer.getUser ? oContainer.getUser().getFullName() : "";
			} catch (e) {
				sName = "";
			}
			var aWords = (sName || sUname || "").trim().split(/\s+/).filter(Boolean);
			return aWords.length > 1 ? (aWords[0][0] + aWords[aWords.length - 1][0]).toUpperCase() :
				(aWords[0] || "").slice(0, 2).toUpperCase();
		},

		/**
		 * Üst çubuktaki dil seçimi: tercihi kaydeder ve sayfayı yeniden yükler (veri çevirileri de yeni dille gelir).
		 * @param {string} sLang tr | en | ru | uz
		 * @returns {Promise} kaydedilince çözülür
		 */
		switchLanguage: function (sLang) {
			var sUname = this.getModel("view").getProperty("/uname");
			return LanguagePref.save(this._oHttp, sUname, sLang).then(function () {
				window.location.reload();
			});
		},

		exit: function () {
			clearInterval(this._iTaskTimer);
			this.getEventBus().unsubscribe("zdh", "tasksChanged", this.refreshTaskCount, this);
			this.getEventBus().unsubscribe("zdh", "notifChanged", this.refreshNotifCount, this);
			this.getEventBus().unsubscribe("zdh", "ackChanged", this.refreshAckCount, this);
			AppNav.clearShell();
			AppNav.setListStatus("");
		},

		/** Çöp kutusu, belge gezgininin Status = T süzgeçli hâlidir (aynı bileşen örneği). */
		_onRouteMatched: function (oEvent) {
			var sName = oEvent.getParameter("name");
			AppNav.setListStatus(sName === "trash" ? "T" : "");
			if (sName === "soon") {
				this._showSoon(oEvent.getParameter("arguments").key);
			}
		},

		/** Yapım aşamasındaki ekran: başlık ve prototipteki açıklama. */
		_showSoon: function (sKey) {
			var oItem = Menu.item(sKey),
				oBundle = this.getModel("i18n").getResourceBundle();
			this.getModel("view").setProperty("/soon", {
				title: oItem ? oBundle.getText(oItem.textKey) : sKey,
				lead: oItem ? oBundle.getText("lead_" + sKey) : ""
			});
		},

		/** Yönetici menüsü: AdminCheck yalnız ZDH_APP 02 yetkilisine satır döndürür. */
		_checkAdmin: function () {
			var that = this;
			return this.getModel().bindList("/AdminCheck").requestContexts(0, 1).then(function (aContexts) {
				var bAdmin = aContexts.length > 0;
				that._setMenu(bAdmin);
				that.getModel("view").setProperty("/admin", bAdmin);
				if (bAdmin) {
					return true;
				}
				return that.languageApplied.then(that._appPerms.bind(that)).then(function (mApp) {
					that._setMenu(false, mApp);
					return false;
				});
			}, function () {
				return false;
			});
		},

		/**
		 * Kişinin geçerli rollerindeki uygulama izinleri (ZDH_ROLE_APP, alan APP): {DTYPE: 1, ROLE: 1, …}.
		 * Hiç satır yoksa boş nesne (yalnız PFCG yöneticisi yönetim öğelerini görür). Okunamazsa boş.
		 * @returns {Promise<object>} izin haritası
		 */
		_appPerms: function () {
			var oHttp = this._oHttp, sUname = this.getModel("view").getProperty("/uname");
			if (!sUname) {
				return Promise.resolve({});
			}
			var sToday = new Date().toISOString().slice(0, 10);
			var sUser = encodeURIComponent("Uname eq '" + sUname.replace(/'/g, "''") + "' and IsActiveEntity eq true");
			var sApp = encodeURIComponent("Area eq 'APP' and IsActiveEntity eq true");
			return Promise.all([oHttp.get("UserRole?$filter=" + sUser), oHttp.get("RoleApp?$filter=" + sApp + "&$top=5000")])
				.then(function (a) {
					var mRoles = {}, mApp = {};
					(a[0].value || []).forEach(function (r) {
						if ((!r.ValidFrom || r.ValidFrom <= sToday) && (!r.ValidTo || r.ValidTo >= sToday)) {
							mRoles[r.RoleId] = true;
						}
					});
					(a[1].value || []).forEach(function (r) {
						if (mRoles[r.RoleId] && Number(r.Value) > 0) {
							mApp[r.Code] = Math.max(mApp[r.Code] || 0, Number(r.Value));
						}
					});
					return mApp;
				}, function () {
					return {};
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

		/**
		 * Belge sayfasına karmayla git (navToAdminPath ile aynı neden): gezgin bileşeni zaten açıksa bileşen
		 * hedef bilgisi FE 1.108 RouterProxy'de "sHash.split is not a function" hatası verir.
		 * @param {string} sDocId belge kimliği
		 */
		toDocument: function (sDocId) {
			window.location.hash = this.documentHash(sDocId);
		},

		/**
		 * Yönetim ekranına derin bağlantı karmasıyla git ("<niyet>&/admin&/a/<varlık>"). Üst yönlendiriciye
		 * bileşen hedef bilgisi (componentTargetInfo) vermek, yönetim bileşeni ilk kez yüklenirken Fiori
		 * Elements yönlendirmesini başlatılmadan bozar; karma ise bileşen açılırken kendi rotasını eşleştirir.
		 * @param {string} sPath yönetim uygulamasındaki liste karması (varlık kümesi adı)
		 */
		navToAdminPath: function (sPath) {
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
				this.navToAdminPath(oItem.target.path);
			} else if (oItem.target.route === "soon") {
				this.getRouter().navTo("soon", { key: oItem.target.key });
			} else {
				this.getRouter().navTo(oItem.target.route);
			}
		}
	});
});
