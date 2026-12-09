/* global QUnit */
sap.ui.define(["zdh/main/model/Menu"], function (Menu) {
	"use strict";

	function keys(aGroups) {
		return aGroups.map(function (oGroup) {
			return oGroup.key + ":" + oGroup.items.map(function (o) { return o.key; }).join(",");
		});
	}

	QUnit.module("Menu");

	QUnit.test("yönetici prototipteki grupları ve yapılmış öğeleri görür", function (assert) {
		assert.deepEqual(keys(Menu.build(true)), [
			"content:docs,cabinet,upload",
			"config:doctypes,cabinettpl,valuelists,repos,config",
			"auth:org,roles,users",
			"system:audit,accesslog,trash,settings"
		]);
	});

	QUnit.test("yönetici olmayan yalnız içerik, çöp kutusu ve ayarlarını görür", function (assert) {
		assert.deepEqual(keys(Menu.build(false)), [
			"content:docs,cabinet,upload",
			"system:trash,settings"
		]);
	});

	QUnit.test("her öğenin metni ve simgesi var", function (assert) {
		Menu.build(true).forEach(function (oGroup) {
			assert.ok(oGroup.textKey, oGroup.key);
			oGroup.items.forEach(function (o) {
				assert.ok(o.textKey && o.icon && o.route, o.key);
			});
		});
	});

	QUnit.test("yönetim sayfaları yönetim bileşeninin yollarına gider", function (assert) {
		assert.deepEqual(Menu.item("doctypes").target, { route: "admin", path: "DocType" });
		assert.deepEqual(Menu.item("settings").target, { route: "admin", path: "UserPref" });
		assert.deepEqual(Menu.item("docs").target, { route: "docs" });
	});

	QUnit.test("karmadan seçili menü öğesi bulunur", function (assert) {
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/docs&/d/Document(DocId=1)"), "docs");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/trash"), "trash");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/DocType(Doctype='X',IsActiveEntity=true)"), "doctypes");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/UserRole"), "users");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/cabinet"), "cabinet");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage"), "docs");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/"), "");
	});
});
