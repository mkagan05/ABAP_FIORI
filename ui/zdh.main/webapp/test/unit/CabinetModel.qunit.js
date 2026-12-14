/* global QUnit */
sap.ui.define(["zdh/main/screens/content/CabinetModel"], function (CabinetModel) {
	"use strict";

	function f(sId, sParent, sName, iLvl, iDocs, o) {
		return Object.assign({ FolderId: sId, ParentId: sParent, RootId: "R", TplId: "T1", Name: sName, LvlSeq: iLvl,
			LvlName: "", DocCount: iDocs, NoInherit: false, DynAuth: false }, o || {});
	}
	var FOLDERS = [
		f("R", null, "Sözleşmeler", 0, 0),
		f("C1", "R", "Namuna Enerji (2000)", 1, 0, { LvlName: "Şirket" }),
		f("I1", "C1", "Toshkent", 2, 0, { LvlName: "İl" }),
		f("K1", "I1", "SZL-2026-0141", 3, 0, { LvlName: "Sözleşme", DynAuth: true }),
		f("S1", "K1", "Ana sözleşme", 4, 1),
		f("S2", "K1", "Faturalar", 4, 4),
		f("K2", "I1", "SZL-2026-0158", 3, 0, { LvlName: "Sözleşme" }),
		f("S3", "K2", "Ekler", 4, 30),
		f("P", null, "Projeler", 0, 2, { RootId: "P" })
	];
	var LEVELS = [
		{ TplId: "T1", Seq: 2, LvlName: "İl", Meta: "İl;Bölge" },
		{ TplId: "T1", Seq: 1, LvlName: "Şirket", Meta: "Şirket kodu;Şirket adı" },
		{ TplId: "T1", Seq: 3, LvlName: "Sözleşme", Meta: "Sözleşme no; Karşı taraf;;Tutar", DynAuth: true },
		{ TplId: "T2", Seq: 3, LvlName: "Başka", Meta: "X" }
	];

	QUnit.module("CabinetModel");

	QUnit.test("tree sayaçlar özyinelemeli (Sözleşmeler 35)", function (assert) {
		var aTree = CabinetModel.tree(FOLDERS);
		assert.deepEqual(aTree.map(function (n) { return n.name + ":" + n.count; }), ["Sözleşmeler:35", "Projeler:2"]);
		var oIl = aTree[0].nodes[0].nodes[0];
		assert.strictEqual(oIl.name, "Toshkent");
		assert.strictEqual(oIl.level, "İl");
		assert.deepEqual(oIl.nodes.map(function (n) { return n.id + ":" + n.count; }), ["K1:5", "K2:30"]);
		assert.deepEqual(oIl.nodes[0].nodes[1].nodes, [], "yaprak boş dizi");
	});

	QUnit.test("tree: ebeveyni görünmeyen klasör kök olur", function (assert) {
		var aTree = CabinetModel.tree([f("K1", "GIZLI", "SZL", 3, 1), f("S1", "K1", "Ana", 4, 2)]);
		assert.deepEqual(aTree.map(function (n) { return n.id + ":" + n.count; }), ["K1:3"]);
	});

	QUnit.test("path kökten", function (assert) {
		var mById = {};
		FOLDERS.forEach(function (o) { mById[o.FolderId] = o; });
		assert.deepEqual(CabinetModel.path(mById, "S2").map(function (p) { return p.id; }), ["R", "C1", "I1", "K1", "S2"]);
		assert.deepEqual(CabinetModel.path(mById, "R"), [{ id: "R", name: "Sözleşmeler" }]);
		assert.deepEqual(CabinetModel.path(mById, "YOK"), []);
	});

	QUnit.test("nextLevel düzey 3'te meta alanları; son düzeyden sonra free", function (assert) {
		var oNext = CabinetModel.nextLevel(FOLDERS[2], LEVELS);
		assert.strictEqual(oNext.mode, "meta");
		assert.strictEqual(oNext.level.Seq, 3);
		assert.deepEqual(oNext.fields, ["Sözleşme no", "Karşı taraf", "Tutar"]);
		assert.deepEqual(CabinetModel.nextLevel(FOLDERS[0], LEVELS).fields, ["Şirket kodu", "Şirket adı"]);
		assert.deepEqual(CabinetModel.nextLevel(FOLDERS[3], LEVELS), { mode: "free" });
		assert.deepEqual(CabinetModel.nextLevel(FOLDERS[4], LEVELS), { mode: "free" });
		assert.deepEqual(CabinetModel.nextLevel(f("X", null, "x", 0, 0, { TplId: null }), LEVELS), { mode: "free" });
	});

	QUnit.test("nextLevel: sıra numarasında boşluk varsa sonraki düzey, kendinden büyük ilk düzeydir", function (assert) {
		// Şablondan 2. düzey silindi: 1 ve 3 kaldı. 1. düzey klasörünün altı 3. düzeydir.
		var aGap = [
			{ TplId: "T1", Seq: 3, LvlName: "Sözleşme", Meta: "Sözleşme no" },
			{ TplId: "T1", Seq: 1, LvlName: "Şirket", Meta: "Şirket kodu" },
			{ TplId: "T2", Seq: 2, LvlName: "Başka", Meta: "X" }
		];
		var oNext = CabinetModel.nextLevel(f("C1", "R", "Şirket", 1, 0), aGap);
		assert.strictEqual(oNext.mode, "meta");
		assert.strictEqual(oNext.level.Seq, 3);
		// Silinmiş 2. düzeyden kalan klasörün altı da 3. düzeydir.
		assert.strictEqual(CabinetModel.nextLevel(f("I1", "C1", "İl", 2, 0), aGap).level.Seq, 3);
		assert.strictEqual(CabinetModel.nextLevel(f("R", null, "Kök", 0, 0), aGap).level.Seq, 1);
		assert.deepEqual(CabinetModel.nextLevel(f("K1", "C1", "SZL", 3, 0), aGap), { mode: "free" });
	});

	QUnit.test("aclRows kaynakları: rol → Kabinetten devralındı, üst ACL → Üst klasörden devralındı, DYN_AUTH → Şablondan",
		function (assert) {
			var aAcl = [
				{ FolderId: "S1", PrincipalKind: "U", Principal: "EPETROVA", PrincipalText: "Elena Petrova", Effect: "A" },
				{ FolderId: "K1", PrincipalKind: "R", Principal: "R06", PrincipalText: "Stajyer", Effect: "D" },
				{ FolderId: "C1", PrincipalKind: "U", Principal: "AKARIMOV", PrincipalText: "", Effect: "A" },
				{ FolderId: "K2", PrincipalKind: "U", Principal: "BASKA", Effect: "A" }
			];
			var aRole = [
				{ RootId: "R", RoleText: "Belge sorumlusu", Bits: 15 },
				{ RootId: "P", RoleText: "Proje", Bits: 31 },
				{ RootId: "R", RoleText: "Denetçi", Bits: 1 }
			];
			var aAnc = [FOLDERS[0], FOLDERS[1], FOLDERS[2], FOLDERS[3]];
			var aRows = CabinetModel.aclRows(FOLDERS[4], aAnc, aAcl, aRole, null);
			assert.deepEqual(aRows, [
				{ who: "Belge sorumlusu", kind: "role", perms: ["V", "C", "U", "A"], source: "cab" },
				{ who: "Denetçi", kind: "role", perms: ["V"], source: "cab" },
				{ who: "Elena Petrova", kind: "user", perms: ["V"], source: "here",
					rule: { PrincipalKind: "U", Principal: "EPETROVA", Effect: "A" } },
				{ who: "Stajyer", kind: "role", perms: ["D"], source: "parent" },
				{ who: "AKARIMOV", kind: "user", perms: ["V"], source: "parent" }
			]);
			var aDyn = CabinetModel.aclRows(FOLDERS[3], aAnc.slice(0, 3), aAcl, aRole, LEVELS[2]);
			assert.deepEqual(aDyn[aDyn.length - 1], { who: "", kind: "dyn", perms: ["V", "U"], source: "tpl" });
			assert.strictEqual(aDyn[2].source, "here", "K1'in kendi satırı");
			assert.deepEqual(aDyn[2].rule, { PrincipalKind: "R", Principal: "R06", Effect: "D" }, "geri alma anahtarı");
			assert.strictEqual(aRows[3].rule, undefined, "devralınan satır geri alınamaz");
		});

	QUnit.test("aclRows: devralma kapalıysa üst klasör satırları gelmez", function (assert) {
		var aAcl = [{ FolderId: "K1", PrincipalKind: "R", Principal: "R06", Effect: "D" },
			{ FolderId: "C1", PrincipalKind: "U", Principal: "AKARIMOV", Effect: "A" }];
		var oOwn = Object.assign({}, FOLDERS[4], { NoInherit: true });
		var aAnc = [FOLDERS[0], FOLDERS[1], FOLDERS[2], FOLDERS[3]];
		assert.deepEqual(CabinetModel.aclRows(oOwn, aAnc, aAcl, [], null), []);
		// Aradaki klasörde devralma kapalı: onun üstü gelmez.
		var aMid = [FOLDERS[0], FOLDERS[1], FOLDERS[2], Object.assign({}, FOLDERS[3], { NoInherit: true })];
		assert.deepEqual(CabinetModel.aclRows(FOLDERS[4], aMid, aAcl, [], null).map(function (r) { return r.who; }), ["R06"]);
	});

	QUnit.test("can bit", function (assert) {
		assert.ok(CabinetModel.can(31, "X"));
		assert.ok(CabinetModel.can(5, "U"));
		assert.notOk(CabinetModel.can(5, "C"));
		assert.notOk(CabinetModel.can(1, "A"));
		assert.notOk(CabinetModel.can(0, "V"));
		assert.notOk(CabinetModel.can(31, "Q"), "bilinmeyen harf");
	});
});
