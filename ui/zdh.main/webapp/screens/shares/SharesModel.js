sap.ui.define([
	"sap/ui/core/format/NumberFormat",
	"sap/ui/core/format/DateFormat",
	"zdh/lib/chartOptions"
], function (NumberFormat, DateFormat, chartOptions) {
	"use strict";

	// Prototip "shares": iç alıcı tema rengi, dış alıcı mor.
	var VIOLET = "#5D36FF";
	var STATE = { A: "Success", P: "Warning", E: "None", X: "Error", J: "Error" };
	// Bildirim türleri (ZCL_DH_NOTIF=>add çağıranları); alt türlü olanlarda ilk parametre alt türdür.
	var SUBKIND = { SHARE_APPR: true, FOLLOW: true };
	var NOTIF_KEYS = ["ntTASK", "ntMENTION", "ntSHARE", "ntSHARE_READ", "ntSHARE_APPR_ASK", "ntSHARE_APPR_OK",
		"ntSHARE_APPR_NO", "ntFOLLOW_COMMENT", "ntFOLLOW_NEWVER", "ntFOLLOW_FOLDER", "ntFOLLOW", "ntREG", "ntACK", "ntCR", "ntPURGE_REQ", "ntTRASH_DUE", "ntRET_DUE",
		"ntOther"];

	function num(v) {
		var n = Number(v);
		return isNaN(n) ? 0 : n;
	}
	function int(n) {
		return NumberFormat.getIntegerInstance({ groupingEnabled: true }).format(n);
	}
	var DATE = DateFormat.getDateInstance({ style: "medium" });

	/**
	 * Paylaşımlar ekranı ve bildirim zilinin saf hesapları (prototip "shares"). fnText(sKey, aArgs) i18n metni verir.
	 * @namespace zdh.main.screens.shares.SharesModel
	 */
	var SharesModel = {
		VIOLET: VIOLET,
		NOTIF_KEYS: NOTIF_KEYS,

		/** Dört KPI: etkin bağlantı, 24 saatte dolacak, bu hafta açılış, engellenen açılış. */
		kpiTiles: function (oKpi, fnText) {
			var o = oKpi || {}, b = !!oKpi;
			return [
				{ key: "ACTIVE", label: fnText("shKpiActive"), value: b ? int(num(o.Active)) : "",
					note: b ? fnText("shExternal", [int(num(o.ExternalCount))]) : "", tone: "None" },
				// Uzatma isteği M3'te yok.
				{ key: "EXPIRING", label: fnText("shKpiExpiring"), value: b ? int(num(o.Expiring)) : "",
					note: b ? fnText("shExtendReq", ["—"]) : "", tone: "Warning" },
				{ key: "OPENS", label: fnText("shKpiOpens"), value: b ? int(num(o.OpensWeek)) : "",
					note: b ? fnText("shRecipients", [int(num(o.RecipientsWeek))]) : "", tone: "None" },
				{ key: "BLOCKED", label: fnText("shKpiBlocked"), value: b ? int(num(o.BlockedWeek)) : "",
					note: b ? fnText("shBlockedNote") : "", tone: "Error" }
			];
		},

		/**
		 * Tablo satırları.
		 * @param {object[]} aShares Share satırları
		 * @param {function} fnText metin
		 * @param {object} mUsers kullanıcı adı → ad (iç paylaşım alıcısı)
		 * @param {boolean} bAdmin onay/red düğmeleri (asıl denetim arka uçta)
		 * @returns {object[]} satırlar
		 */
		rows: function (aShares, fnText, mUsers, bAdmin) {
			return (aShares || []).map(function (s) {
				var sSt = s.EffStatus || s.Status;
				var sRecipient = s.Kind === "L" && !s.Recipient ? fnText("shAnyone")
					: s.Kind === "I" ? (mUsers && mUsers[s.Recipient]) || s.Recipient : s.Recipient;
				var sPerm = s.Perm === "V" ? "shPermV_" + (s.Kind === "I" ? "I" : "X") : "shPerm" + s.Perm;
				return {
					id: s.ShareId,
					docId: s.TargetKind === "F" ? "" : s.TargetId || "",
					target: s.TargetKind === "F" ? fnText("shFolder", [s.DocTitle]) : s.DocTitle,
					recipient: sRecipient,
					kindText: fnText("shKind" + s.Kind),
					permText: fnText(sPerm),
					locked: !!s.HasPassword,
					expires: s.ExpiresAt ? DATE.format(new Date(s.ExpiresAt)) : "",
					views: num(s.Views),
					status: sSt,
					statusText: fnText("shSt" + sSt),
					statusState: STATE[sSt] || "None",
					canRevoke: sSt === "A" || sSt === "P",
					canDecide: !!bAdmin && sSt === "P"
				};
			});
		},

		/** Son 14 gün açılışları: iç / dış alıcı yığılmış çubuk. fnDay gün etiketini verir. */
		openChart: function (aDaily, fnText, fnDay) {
			var a = (aDaily || []).slice().sort(function (x, y) { return x.StatDate < y.StatDate ? -1 : 1; });
			return chartOptions.stackedBar(a.map(function (r) { return fnDay(r.StatDate); }), [
				{ name: fnText("shInternal"), data: a.map(function (r) { return num(r.Internal); }) },
				{ name: fnText("shExternal2"), data: a.map(function (r) { return num(r.ExternalCount); }), color: VIOLET }
			]);
		},

		/** "Dış paylaşım kuralları" kartı (ShareRules); gizlilik adları conf0…conf4. */
		rulesRows: function (oRules, fnText) {
			var o = oRules || {}, a = [];
			var conf = function (n) { return fnText("conf" + Math.max(0, Math.min(4, num(n)))); };
			if (o.LinksActive === false) {
				a.push({ label: fnText("shRuleExternal"), value: fnText("shLinksOff") });
			}
			a.push({ label: fnText("shRuleMaxDays"), value: fnText("shDays", [num(o.MaxDays)]) });
			a.push({ label: fnText("shRuleNoPw"),
				value: num(o.NoPwMaxConf) === 0 ? fnText("shOnlyConf", [conf(0)]) : fnText("shUpToConf", [conf(o.NoPwMaxConf)]) });
			if (num(o.ExtMaxConf) < 4) {
				a.push({ label: fnText("shRuleBlocked", [conf(num(o.ExtMaxConf) + 1)]), value: fnText("shNoExternal") });
			}
			a.push({ label: fnText("shRuleDomains"),
				value: String(o.Domains || "").split(",").map(function (d) { return d.trim(); }).filter(Boolean).join(", ") ||
					fnText("shAllDomains") });
			if (num(o.ApproveConf) <= 4) {
				a.push({ label: fnText("shRuleApprove"), value: fnText("shApproveFrom", [conf(o.ApproveConf)]) });
			}
			return a;
		},

		/** Bildirim metni: "nt" + Kind (+ "_" + alt tür); parametreler JSON dizisi. */
		notifText: function (oNotif, fnText) {
			var aParams;
			try {
				aParams = JSON.parse(oNotif.Params || "[]");
			} catch (e) {
				aParams = [];
			}
			if (!Array.isArray(aParams)) {
				aParams = [];
			}
			var sKey = "nt" + oNotif.Kind;
			if (SUBKIND[oNotif.Kind] && aParams.length) {
				var sSub = sKey + "_" + aParams[0];
				sKey = NOTIF_KEYS.indexOf(sSub) >= 0 ? sSub : sKey;
				aParams = aParams.slice(1);
			}
			if (NOTIF_KEYS.indexOf(sKey) < 0) {
				sKey = "ntOther";
			}
			return fnText(sKey, aParams.length ? aParams : undefined);
		},

		/**
		 * Bildirim bağlantısı: "doc/<id>" belge, "<rota>?a=b" kabuk rotası.
		 * @param {string} sLink ZDH_NOTIF-LINK
		 * @returns {object|null} {kind: "doc", id} | {kind: "route", route, query}
		 */
		linkTarget: function (sLink) {
			if (!sLink) {
				return null;
			}
			if (sLink.indexOf("doc/") === 0) {
				return { kind: "doc", id: sLink.slice(4) };
			}
			var aParts = sLink.split("?"), oQuery = null;
			if (aParts[1]) {
				oQuery = {};
				aParts[1].split("&").forEach(function (p) {
					var aKv = p.split("=");
					oQuery[decodeURIComponent(aKv[0])] = decodeURIComponent(aKv[1] || "");
				});
			}
			return { kind: "route", route: aParts[0], query: oQuery };
		}
	};
	return SharesModel;
});
