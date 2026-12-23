sap.ui.define([], function () {
	"use strict";

	// Yeni atamanın gizlilik üst sınırı: "İç" (2); rol ekranından değiştirilebilir. Metin: NUMC alan OData'da Edm.String.
	var DEFAULT_CONF = "2";

	/**
	 * Yetki ekranları (Organizasyon, Roller, Kullanıcılar, Yetki analizi) için saf hesaplar.
	 * Kurallar ZCL_DH_AUTH ile aynı; burada yalnız gösterim (plan M7a Task 5).
	 */
	// Prototip harfi → DocHub eylemi (Ruling 1), matris sütun sırası.
	var ACTIONS = [["V", "RD"], ["D", "DW"], ["U", "UP"], ["E", "CH"], ["X", "DL"], ["P", "PR"], ["S", "SH"], ["F", "WF"],
		["G", "SG"]];
	var RULE_ORDER = ["R", "M", "H"];

	function orgMap(aOrgs) {
		var m = {};
		(aOrgs || []).forEach(function (o) { m[o.OrgId] = o; });
		return m;
	}
	function text(o) {
		return o ? (o.Text || o.Code || "") : "";
	}
	/** @returns {string} "Sektör / Birim" (sektörse yalnız adı) */
	function path(mOrg, sId) {
		var o = mOrg[sId];
		if (!o) { return ""; }
		var p = o.ParentId && mOrg[o.ParentId];
		return p ? text(p) + " / " + text(o) : text(o);
	}
	function subtree(mOrg, sId) {
		var aIds = [sId];
		var aAll = Object.keys(mOrg);
		for (var i = 0; i < aIds.length; i++) {
			for (var j = 0; j < aAll.length; j++) {
				if (mOrg[aAll[j]].ParentId === aIds[i]) { aIds.push(aAll[j]); }
			}
		}
		return aIds;
	}

	/** Ana birimi düğümün altında olan kişiler (atanmış rolden bağımsız). */
	function usersOf(aUsers, aUserRoles, sOrgId, mOrg) {
		var aIds = subtree(mOrg, sOrgId);
		return (aUsers || []).filter(function (u) { return u.OrgId && aIds.indexOf(u.OrgId) >= 0; });
	}

	/** Şirket (sanal kök) > sektör > birim; sayılar alt ağaçtaki kişiler. */
	function orgTree(aOrgs, aUsers) {
		var mOrg = orgMap(aOrgs);
		function node(o) {
			var aKids = (aOrgs || []).filter(function (c) { return c.ParentId === o.OrgId; }).map(node);
			return { id: o.OrgId, kind: o.Kind, text: text(o), code: o.Code, org: o,
				count: usersOf(aUsers, null, o.OrgId, mOrg).length, children: aKids };
		}
		var aRoots = (aOrgs || []).filter(function (o) { return !o.ParentId || !mOrg[o.ParentId]; }).map(node);
		var iCount = (aUsers || []).filter(function (u) { return u.OrgId && mOrg[u.OrgId]; }).length;
		return [{ id: "", kind: "C", text: "", count: iCount, children: aRoots }];
	}

	/** Atamanın kapsamı okunur biçimde: O birim yolu, S sektör, A tüm şirket, B atanan birim. */
	function scopeText(oAssign, oUser, mOrg, fnText) {
		var sScope = oAssign.Scope || "B";
		var sHome = oUser && oUser.OrgId;
		if (sScope === "A") { return fnText("authScopeAll"); }
		if (sScope === "B") { return path(mOrg, oAssign.OrgId); }
		if (!sHome || !mOrg[sHome]) { return fnText("authNoHome"); }
		if (sScope === "O") { return path(mOrg, sHome); }
		var oHome = mOrg[sHome];
		return text(oHome.ParentId ? mOrg[oHome.ParentId] : oHome);
	}

	/** Matris hücresi: izinli ✓; izni olan ama kilitli ✕; izinsiz –. */
	function cell(aEff, sDoctype, sAction) {
		var o = (aEff || []).filter(function (r) { return r.Doctype === sDoctype && r.Action === sAction; })[0];
		if (!o) { return "–"; }
		if (o.Allowed) { return "✓"; }
		return o.Locked && o.Sources ? "✕" : "–";
	}

	function stepTitle(iNo, fnText) {
		return fnText("authStepTitle" + iNo);
	}
	/** Ayrıntı kodu (LOCKED, NOPERM, GRANT:V, FIELDS:a=M,…) → metin. */
	function stepText(oStep, fnText) {
		var sDetail = oStep.Detail || "";
		if (!sDetail) { return fnText(oStep.Outcome === "N" ? "authStepNa" : "authStepOk"); }
		var i = sDetail.indexOf(":");
		var sCode = i < 0 ? sDetail : sDetail.slice(0, i);
		var sArg = i < 0 ? "" : sDetail.slice(i + 1);
		if (sCode === "GRANT") { return fnText("authStep_GRANT", [fnText("authGrant_" + sArg)]); }
		if (sCode === "FIELDS") {
			return fnText("authStep_FIELDS", [sArg.split(",").map(function (s) {
				var a = s.split("=");
				return a[0] + ": " + fnText("authRule_" + a[1]);
			}).join(", ")]);
		}
		return fnText("authStep_" + sCode);
	}

	/** Rolün bir alandaki uygulama izinleri: {kod: değer}. */
	function appFlags(aRoleApp, sArea) {
		var m = {};
		(aRoleApp || []).forEach(function (r) {
			if (r.Area === sArea) { m[r.Code] = r.Value; }
		});
		return m;
	}
	/**
	 * Satırı hiç olmayan alan eski (tam) davranışa döner. Önceden ayarlanmış bir alanın bütün izinleri
	 * kaldırılırsa "NONE" (0) satırı yazılır: alan ayarlı kalır, hiçbir kod izinli olmaz.
	 * @param {object[]} aOld rolün kayıtlı RoleApp satırları
	 * @param {string[]} aAreas korunacak alanlar (REG, SHARE)
	 * @param {object[]} aNew hedef satırlar (yerinde tamamlanır)
	 * @returns {object[]} aNew
	 */
	function keepArea(aOld, aAreas, aNew) {
		aAreas.forEach(function (sArea) {
			var fnIn = function (r) { return r.Area === sArea; };
			if ((aOld || []).some(fnIn) && !aNew.some(fnIn)) {
				aNew.push({ Area: sArea, Code: "NONE", Value: 0 });
			}
		});
		return aNew;
	}
	/** Yazılacak satırlar: doğru ya da sıfırdan büyük değerler (işaretler 1). */
	function appRows(mFlags, sArea, sRoleId) {
		return Object.keys(mFlags).filter(function (k) { return !!mFlags[k]; }).map(function (k) {
			return { RoleId: sRoleId, Area: sArea, Code: k, Value: mFlags[k] === true ? 1 : Number(mFlags[k]) };
		});
	}

	/** Alan kuralları sırası (en serbest önce): R salt okunur, M maskele, H gizle. */
	function ruleRank(s) {
		return RULE_ORDER.indexOf(s);
	}

	/**
	 * Satır kümesi farkı (taslağa yazılacaklar): anahtar yalnız yenide → add, yalnız eskide → del, Value değişti → upd.
	 * @returns {{add: object[], del: object[], upd: object[]}}
	 */
	function diff(aOld, aNew, fnKey) {
		var mOld = {}, mNew = {};
		(aOld || []).forEach(function (r) { mOld[fnKey(r)] = r; });
		(aNew || []).forEach(function (r) { mNew[fnKey(r)] = r; });
		return {
			add: (aNew || []).filter(function (r) { return !mOld[fnKey(r)]; }),
			del: (aOld || []).filter(function (r) { return !mNew[fnKey(r)]; }),
			upd: (aNew || []).filter(function (r) {
				var o = mOld[fnKey(r)];
				return o && r.Value !== undefined && Number(o.Value) !== Number(r.Value);
			})
		};
	}

	/** Matris satırları ({Doctype, RD: true, …}) → RolePerm satırları, eylem sırası ACTIONS'taki gibi. */
	function permRows(aMatrix) {
		var a = [];
		(aMatrix || []).forEach(function (m) {
			ACTIONS.forEach(function (p) {
				if (m[p[1]]) { a.push({ Doctype: m.Doctype, Action: p[1] }); }
			});
		});
		return a;
	}

	// Kabinet izin harfleri ve bitleri (V=1, C=2, U=4, A=8, X=16).
	var CAB = ["V", "C", "U", "A", "X"];
	function cabBits(mFlags) {
		return CAB.reduce(function (n, c, i) { return n + (mFlags && mFlags[c] ? 1 << i : 0); }, 0);
	}
	function cabFlags(iBits) {
		var m = {};
		CAB.forEach(function (c, i) { m[c] = (Number(iBits) & (1 << i)) !== 0; });
		return m;
	}

	/**
	 * Kişiye rol atama gövdesi (UserRole taslağı). conf_level NUMC(1) olduğundan OData'da Edm.String'dir.
	 * @param {string} sUname kullanıcı
	 * @param {{role: string, scope: string, org: string, from: string, to: string}} oAssign atama formu
	 * @param {string} sZero sıfır GUID (birim kapsamı dışında OrgId)
	 * @returns {object} UserRole POST gövdesi
	 */
	function assignBody(sUname, oAssign, sZero) {
		return { Uname: sUname, RoleId: oAssign.role, OrgId: oAssign.scope === "B" ? oAssign.org : sZero, Scope: oAssign.scope,
			InclSub: true, ConfLevel: DEFAULT_CONF, ValidFrom: oAssign.from || null, ValidTo: oAssign.to || null };
	}

	return {
		ACTIONS: ACTIONS,
		CAB: CAB,
		diff: diff,
		permRows: permRows,
		cabBits: cabBits,
		cabFlags: cabFlags,
		orgMap: orgMap,
		path: path,
		subtree: subtree,
		usersOf: usersOf,
		orgTree: orgTree,
		scopeText: scopeText,
		cell: cell,
		stepTitle: stepTitle,
		stepText: stepText,
		keepArea: keepArea,
		appFlags: appFlags,
		appRows: appRows,
		ruleRank: ruleRank,
		assignBody: assignBody
	};
});
