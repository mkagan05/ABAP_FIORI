sap.ui.define([], function () {
	"use strict";

	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";

	function key(sUname, bActive) {
		return "UserPref(Uname='" + encodeURIComponent(sUname.replace(/'/g, "''")).replace(/%27/g, "'") +
			"',IsActiveEntity=" + bActive + ")";
	}

	/**
	 * DocHub dil tercihi (ZDH_USER_PREF, taslaklı UserPref). Veri çevirileri (belge türü, klasör, alan adları)
	 * bu tercihe göre gelir; arayüz dili de açılışta buna ayarlanır.
	 * @namespace
	 */
	var LanguagePref = {
		LANGS: ["tr", "en", "ru", "uz"],

		/**
		 * @param {string} sLang dil etiketi (ör. "ru-RU")
		 * @returns {string} desteklenen ISO kodu; değilse "en"
		 */
		normalize: function (sLang) {
			var s = (sLang || "").slice(0, 2).toLowerCase();
			return LanguagePref.LANGS.indexOf(s) >= 0 ? s : "en";
		},

		/**
		 * @param {{get: function(string): Promise}} oHttp zdh.lib.ODataHttp
		 * @returns {Promise<{uname: string, lang: string}>} oturum kullanıcısı ve DocHub dili; okunamazsa boş
		 */
		current: function (oHttp) {
			return oHttp.get("UserLang?$top=1").then(function (o) {
				var oRow = ((o && o.value) || [])[0] || {};
				return { uname: oRow.Uname || "", lang: oRow.Lang || "" };
			}, function () {
				return { uname: "", lang: "" };
			});
		},

		/**
		 * Dil tercihini yazar. Kullanıcının kendi taslağı varsa (profil sayfasında yarım kalmış düzenleme) dil o taslağa
		 * yazılır; yoksa satır varsa Edit → PATCH → Activate, satır yoksa taslak oluştur → Activate.
		 * Bir adım reddedilirse taslak atılır: sonraki deneme temiz başlar.
		 * @param {{get: function, post: function, patch: function, del: function}} oHttp zdh.lib.ODataHttp
		 * @param {string} sUname oturum kullanıcısı
		 * @param {string} sLang tr | en | ru | uz
		 * @returns {Promise} kaydedilince çözülür; kullanıcı bilinmiyorsa code = "NO_USER" ile reddedilir
		 */
		save: function (oHttp, sUname, sLang) {
			if (!sUname) {
				var oNoUser = new Error("UserLang");
				oNoUser.code = "NO_USER";
				return Promise.reject(oNoUser);
			}
			var sActive = key(sUname, true), sDraft = key(sUname, false), bDraft = false;
			function exists(sPath) {
				return oHttp.get(sPath).then(function () { return true; }, function (oError) {
					if (oError && oError.status !== 404) {
						throw oError;
					}
					return false;
				});
			}
			return exists(sDraft).then(function (bOwnDraft) {
				if (bOwnDraft) {
					bDraft = true;
					return oHttp.patch(sDraft, { Lang: sLang });
				}
				return exists(sActive).then(function (bActive) {
					if (!bActive) {
						return oHttp.post("UserPref", { Uname: sUname, Lang: sLang }).then(function () { bDraft = true; });
					}
					return oHttp.post(sActive + "/" + NS + "Edit", { PreserveChanges: true }).then(function () {
						bDraft = true;
						return oHttp.patch(sDraft, { Lang: sLang });
					});
				});
			}).then(function () {
				return oHttp.post(sDraft + "/" + NS + "Activate", {});
			}).catch(function (oError) {
				if (!bDraft) {
					throw oError;
				}
				return oHttp.del(sDraft).catch(function () { return null; }).then(function () { throw oError; });
			});
		}
	};
	return LanguagePref;
});
