/* global QUnit */
sap.ui.define(["zdh/main/model/EntityKey"], function (EntityKey) {
	"use strict";

	var G = "0a1b2c3d-0000-4000-8000-00000000000f";

	QUnit.module("EntityKey");

	QUnit.test("sayı anahtar tırnaksız gider (Edm.Int32: Seq='1' Gateway'de 400)", function (assert) {
		assert.equal(EntityKey.path("CabinetLevel", { TplId: G, Seq: 1, IsActiveEntity: false }),
			"CabinetLevel(TplId=" + G + ",Seq=1,IsActiveEntity=false)");
	});

	QUnit.test("metin tırnaklı ve URL kodlu; tek tırnak ikilenir", function (assert) {
		assert.equal(EntityKey.path("User", { Uname: "EXT/O'NEIL#1", IsActiveEntity: true }),
			"User(Uname='EXT%2FO''NEIL%231',IsActiveEntity=true)");
	});

	QUnit.test("yalnız tam GUID tırnaksız; GUID'e benzeyen metin tırnaklı kalır", function (assert) {
		assert.equal(EntityKey.path("Role", { RoleId: G }), "Role(RoleId=" + G + ")");
		assert.equal(EntityKey.path("DocType", { Doctype: "DEADBEEF-X" }), "DocType(Doctype='DEADBEEF-X')");
	});

	QUnit.test("short: tek anahtarda yalnız değer, çokluda adlı", function (assert) {
		assert.equal(EntityKey.short("Server", { ServerId: "CS01" }), "Server('CS01')");
		assert.equal(EntityKey.short("IntCfg", { Code: "CS", IsActiveEntity: true }), "IntCfg(Code='CS',IsActiveEntity=true)");
	});
});
