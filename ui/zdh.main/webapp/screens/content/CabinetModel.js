sap.ui.define([], function () {
	"use strict";

	// Kabinet izin bitleri (ZCL_DH_CAB_AUTH): V görüntüle, C klasör oluştur, U belge ekle, A yetki yönet, X sil.
	var BITS = { V: 1, C: 2, U: 4, A: 8, X: 16 };
	var LETTERS = ["V", "C", "U", "A", "X"];

	function letters(iBits) {
		return LETTERS.filter(function (s) { return (Number(iBits) & BITS[s]) !== 0; });
	}

	function aclRow(oAcl, sSource) {
		var o = {
			who: oAcl.PrincipalText || oAcl.Principal,
			kind: oAcl.PrincipalKind === "R" ? "role" : "user",
			perms: oAcl.Effect === "D" ? ["D"] : ["V"],
			source: sSource
		};
		// Bu klasörün kendi kuralı geri alınabilir: revokeFolder anahtarı.
		if (sSource === "here") {
			o.rule = { PrincipalKind: oAcl.PrincipalKind, Principal: oAcl.Principal, Effect: oAcl.Effect || "A" };
		}
		return o;
	}

	return {
		/**
		 * Düz klasör listesinden ağaç. Ebeveyni listede olmayan klasör köktür (görünmeyen üst).
		 * @returns {Array<{id, name, level, lvlSeq, count, nodes, folder}>} count = kendi + alt klasörlerin belge sayısı
		 */
		tree: function (aFolders) {
			var mNode = {};
			(aFolders || []).forEach(function (o) {
				mNode[o.FolderId] = { id: o.FolderId, name: o.Name, level: o.LvlName || "", lvlSeq: o.LvlSeq,
					count: 0, nodes: [], folder: o };
			});
			var aRoots = [];
			(aFolders || []).forEach(function (o) {
				var oParent = o.ParentId && mNode[o.ParentId];
				(oParent ? oParent.nodes : aRoots).push(mNode[o.FolderId]);
			});
			function count(n) {
				n.count = Number(n.folder.DocCount || 0) + n.nodes.reduce(function (s, c) { return s + count(c); }, 0);
				return n.count;
			}
			aRoots.forEach(count);
			return aRoots;
		},

		/** @returns {Array<{id, name}>} kökten klasöre (dahil); bilinmeyen kimlikte boş */
		path: function (mById, sId) {
			var a = [];
			var o = mById[sId];
			while (o && a.length < 64) {
				a.unshift({ id: o.FolderId, name: o.Name });
				o = o.ParentId ? mById[o.ParentId] : null;
			}
			return a;
		},

		/**
		 * Klasörün altında açılacak düzey: şablonda sırası daha büyük bir düzey varsa üst veri alanları, yoksa serbest ad.
		 * @returns {{mode: "meta"|"free", level?: object, fields?: string[]}}
		 */
		nextLevel: function (oFolder, aLevels) {
			if (!oFolder || !oFolder.TplId) { return { mode: "free" }; }
			// Sıra numaraları ardışık olmayabilir (silinen düzeyin sırası yeniden verilmez): kendinden büyük ilk düzey.
			var iSeq = Number(oFolder.LvlSeq || 0);
			var oLevel = (aLevels || []).filter(function (l) {
				return l.TplId === oFolder.TplId && Number(l.Seq) > iSeq;
			}).sort(function (a, b) { return Number(a.Seq) - Number(b.Seq); })[0];
			if (!oLevel) { return { mode: "free" }; }
			var aFields = String(oLevel.Meta || "").split(";").map(function (s) { return s.trim(); })
				.filter(function (s) { return !!s; });
			return { mode: "meta", level: oLevel, fields: aFields };
		},

		/**
		 * "Klasör yetkileri" satırları (Ruling 12). Kaynak kodları: cab (kabinetten), here (bu klasörde),
		 * parent (üst klasörden), tpl (şablondan). Tür: role, user, dyn. İzinler harf (D = engelli).
		 * @param {object} oFolder seçili klasör
		 * @param {object[]} aAncestors kökten ebeveyne üst klasörler
		 * @param {object[]} aAcl CabFolderAcl satırları
		 * @param {object[]} aRolePerms CabRolePerm satırları
		 * @param {object} [oLevel] klasörün şablon düzeyi (DynAuth)
		 */
		aclRows: function (oFolder, aAncestors, aAcl, aRolePerms, oLevel) {
			var aRows = (aRolePerms || []).filter(function (r) { return r.RootId === oFolder.RootId; })
				.map(function (r) { return { who: r.RoleText, kind: "role", perms: letters(r.Bits), source: "cab" }; });
			function aclOf(sId) { return (aAcl || []).filter(function (a) { return a.FolderId === sId; }); }
			aclOf(oFolder.FolderId).forEach(function (a) { aRows.push(aclRow(a, "here")); });
			if (!oFolder.NoInherit) {
				var aUp = (aAncestors || []).slice().reverse();
				for (var i = 0; i < aUp.length; i++) {
					aclOf(aUp[i].FolderId).forEach(function (a) { aRows.push(aclRow(a, "parent")); });
					if (aUp[i].NoInherit) { break; }
				}
			}
			if ((oLevel && oLevel.DynAuth) || oFolder.DynAuth) {
				aRows.push({ who: "", kind: "dyn", perms: ["V", "U"], source: "tpl" });
			}
			return aRows;
		},

		/** @returns {boolean} izin bitlerinde harf var mı */
		can: function (iPerms, sLetter) {
			return !!BITS[sLetter] && (Number(iPerms) & BITS[sLetter]) !== 0;
		},

		letters: letters
	};
});
