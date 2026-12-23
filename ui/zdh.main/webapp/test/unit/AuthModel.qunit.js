/* global QUnit */
sap.ui.define(["zdh/main/screens/auth/AuthModel"], function (AuthModel) {
	"use strict";

	function T(sKey, aArgs) {
		return sKey + (aArgs && aArgs.length ? "(" + aArgs.join("|") + ")" : "");
	}
	// Prototipten küçük kesit: EN (EN-MH, EN-SA), TX (TX-MH).
	var ORGS = [
		{ OrgId: "EN", ParentId: null, Kind: "S", Code: "EN", Text: "Enerji" },
		{ OrgId: "TX", ParentId: null, Kind: "S", Code: "TX", Text: "Tekstil" },
		{ OrgId: "EN-MH", ParentId: "EN", Kind: "U", Code: "EN-MH", Text: "Muhasebe" },
		{ OrgId: "EN-SA", ParentId: "EN", Kind: "U", Code: "EN-SA", Text: "Satınalma" },
		{ OrgId: "TX-MH", ParentId: "TX", Kind: "U", Code: "TX-MH", Text: "Muhasebe" }
	];
	var USERS = [
		{ Uname: "ARAKHIMOVA", OrgId: "EN-MH" }, { Uname: "MAYDIN", OrgId: "EN-MH" },
		{ Uname: "EPETROVA", OrgId: "EN-SA" }, { Uname: "ZKOC", OrgId: "EN" }, { Uname: "SALIYEV", OrgId: "TX-MH" },
		{ Uname: "NOHOME", OrgId: null }
	];
	var M = AuthModel.orgMap(ORGS);

	QUnit.module("AuthModel");

	QUnit.test("orgTree sayıları", function (assert) {
		var a = AuthModel.orgTree(ORGS, USERS);
		assert.equal(a.length, 1, "tek kök: şirket");
		assert.equal(a[0].kind, "C");
		assert.equal(a[0].count, 5, "ana birimi olan herkes");
		var oEn = a[0].children.filter(function (n) { return n.id === "EN"; })[0];
		assert.equal(oEn.count, 4, "EN: 4 kişi");
		assert.deepEqual(oEn.children.map(function (n) { return n.id + ":" + n.count; }), ["EN-MH:2", "EN-SA:1"]);
		assert.deepEqual(AuthModel.usersOf(USERS, [], "EN", M).map(function (u) { return u.Uname; }),
			["ARAKHIMOVA", "MAYDIN", "EPETROVA", "ZKOC"]);
	});

	QUnit.test("scopeText dört kapsam", function (assert) {
		var oUser = USERS[0];
		assert.equal(AuthModel.scopeText({ Scope: "O" }, oUser, M, T), "Enerji / Muhasebe");
		assert.equal(AuthModel.scopeText({ Scope: "S" }, oUser, M, T), "Enerji");
		assert.equal(AuthModel.scopeText({ Scope: "A" }, oUser, M, T), "authScopeAll");
		assert.equal(AuthModel.scopeText({ Scope: "B", OrgId: "TX-MH" }, oUser, M, T), "Tekstil / Muhasebe");
		assert.equal(AuthModel.scopeText({ Scope: "O" }, USERS[5], M, T), "authNoHome");
	});

	QUnit.test("cell kilitli ✕, izinsiz –", function (assert) {
		var a = [
			{ Doctype: "ZFI_INV", Action: "RD", Allowed: true, Locked: false, Sources: "r:O:0" },
			{ Doctype: "ZFI_INV", Action: "DL", Allowed: false, Locked: false, Sources: "" },
			{ Doctype: "ZFI_PAY", Action: "RD", Allowed: false, Locked: true, Sources: "r:O:0" }
		];
		assert.equal(AuthModel.cell(a, "ZFI_INV", "RD"), "✓");
		assert.equal(AuthModel.cell(a, "ZFI_INV", "DL"), "–");
		assert.equal(AuthModel.cell(a, "ZFI_PAY", "RD"), "✕");
		assert.equal(AuthModel.cell(a, "ZHR_PER", "RD"), "–", "satır yoksa izinsiz");
	});

	QUnit.test("stepText ayrıntı kodları", function (assert) {
		assert.equal(AuthModel.stepText({ StepNo: 4, Outcome: "F", Detail: "NOHOME" }, T), "authStep_NOHOME");
		assert.equal(AuthModel.stepText({ StepNo: 4, Outcome: "F", Detail: "FOLDER" }, T), "authStep_FOLDER");
		assert.equal(AuthModel.stepText({ StepNo: 6, Outcome: "P", Detail: "GRANT:V" }, T), "authStep_GRANT(authGrant_V)");
		assert.equal(AuthModel.stepText({ StepNo: 7, Outcome: "P", Detail: "FIELDS:IBAN=M,ZZ_SAL=H" }, T),
			"authStep_FIELDS(IBAN: authRule_M, ZZ_SAL: authRule_H)");
		assert.equal(AuthModel.stepText({ StepNo: 2, Outcome: "N", Detail: "" }, T), "authStepNa");
		assert.equal(AuthModel.stepText({ StepNo: 3, Outcome: "P", Detail: "" }, T), "authStepOk");
		assert.equal(AuthModel.stepTitle(5, T), "authStepTitle5");
	});

	QUnit.test("appFlags/appRows gidiş-dönüş", function (assert) {
		var aRows = [
			{ RoleId: "R", Area: "SHARE", Code: "INT", Value: 1 }, { RoleId: "R", Area: "SHARE", Code: "MAXDAYS", Value: 7 },
			{ RoleId: "R", Area: "APP", Code: "ORG", Value: 1 }
		];
		var m = AuthModel.appFlags(aRows, "SHARE");
		assert.deepEqual(m, { INT: 1, MAXDAYS: 7 });
		m.EXT = true;
		m.INT = false;
		assert.deepEqual(AuthModel.appRows(m, "SHARE", "R"), [
			{ RoleId: "R", Area: "SHARE", Code: "MAXDAYS", Value: 7 }, { RoleId: "R", Area: "SHARE", Code: "EXT", Value: 1 }
		]);
	});

	QUnit.test("keepArea: tüm izinleri kaldırılan alan NONE satırıyla kapalı kalır", function (assert) {
		var aOld = [{ Area: "REG", Code: "I", Value: 1 }];
		assert.deepEqual(AuthModel.keepArea(aOld, ["REG", "SHARE"], []), [{ Area: "REG", Code: "NONE", Value: 0 }],
			"önceden satırı olan alan boşalınca NONE");
		assert.deepEqual(AuthModel.keepArea([], ["REG", "SHARE"], []), [], "hiç ayarlanmamış alan eski davranışta kalır");
		assert.deepEqual(AuthModel.keepArea([{ Area: "REG", Code: "NONE", Value: 0 }], ["REG"], [{ Area: "REG", Code: "O", Value: 1 }]),
			[{ Area: "REG", Code: "O", Value: 1 }], "yeni izin işaretlenince NONE kalkar");
	});
	QUnit.test("ACTIONS dokuz eylem, prototip harfiyle", function (assert) {
		assert.equal(AuthModel.ACTIONS.length, 9);
		assert.deepEqual(AuthModel.ACTIONS[4], ["X", "DL"]);
	});
	QUnit.test("diff eklenen, silinen, değişen", function (assert) {
		var fnKey = function (r) { return r.Area + "|" + r.Code; };
		var d = AuthModel.diff([{ Area: "APP", Code: "ORG", Value: 1 }, { Area: "SHARE", Code: "MAXDAYS", Value: 7 }],
			[{ Area: "SHARE", Code: "MAXDAYS", Value: 30 }, { Area: "APP", Code: "ROLE", Value: 1 }], fnKey);
		assert.deepEqual(d.add, [{ Area: "APP", Code: "ROLE", Value: 1 }]);
		assert.deepEqual(d.del, [{ Area: "APP", Code: "ORG", Value: 1 }]);
		assert.deepEqual(d.upd, [{ Area: "SHARE", Code: "MAXDAYS", Value: 30 }]);
	});

	QUnit.test("permRows matristen RolePerm satırları; cabBits harf bitleri", function (assert) {
		var a = AuthModel.permRows([{ Doctype: "*", RD: true, DW: false }, { Doctype: "ZFI_INV", RD: true, WF: true }]);
		assert.deepEqual(a, [{ Doctype: "*", Action: "RD" }, { Doctype: "ZFI_INV", Action: "RD" }, { Doctype: "ZFI_INV", Action: "WF" }]);
		assert.equal(AuthModel.cabBits({ V: true, U: true, X: true }), 21);
		assert.deepEqual(AuthModel.cabFlags(21), { V: true, C: false, U: true, A: false, X: true });
	});

	QUnit.test("assignBody: rol atama gövdesi; gizlilik metin (NUMC = Edm.String), boş tarih null", function (assert) {
		var Z = "00000000-0000-0000-0000-000000000000";
		assert.deepEqual(AuthModel.assignBody("AYSE", { role: "r1", scope: "B", org: "o1", from: "2026-12-14", to: "" }, Z),
			{ Uname: "AYSE", RoleId: "r1", OrgId: "o1", Scope: "B", InclSub: true, ConfLevel: "2", ValidFrom: "2026-12-14",
				ValidTo: null });
		assert.strictEqual(AuthModel.assignBody("AYSE", { role: "r1", scope: "O", org: "o1" }, Z).OrgId, Z,
			"birim kapsamı değilse sıfır GUID");
	});
});
