/* global QUnit */
sap.ui.define(["zdh/main/model/Menu"], function (Menu) {
	"use strict";

	function keys(aGroups) {
		return aGroups.map(function (oGroup) {
			return oGroup.key + ":" + oGroup.items.map(function (o) { return o.key; }).join(",");
		});
	}

	QUnit.module("Menu");

	QUnit.test("yönetici prototipteki 7 grubu ve 27 öğeyi (akış izin listeleri dahil) prototip sırasıyla görür", function (assert) {
		assert.deepEqual(keys(Menu.build(true)), [
			"general:dash,tasks,reports",
			"content:explorer,cabinets,evrak,upload,shares",
			"quality:qpanel,qdocs,qcr,qack",
			"config:doctypes,cabtpl,repos",
			"workflow:designer,review,flows,flowfuncs",
			"auth:org,roles,users,effective",
			"system:integ,audit,trash,config"
		]);
	});

	QUnit.test("yönetici olmayan yönetim öğelerini görmez", function (assert) {
		assert.deepEqual(keys(Menu.build(false)), [
			"general:dash,tasks,reports",
			"content:explorer,cabinets,evrak,upload,shares",
			"quality:qpanel,qdocs,qcr,qack",
			"workflow:review",
			"system:trash"
		]);
	});

	QUnit.test("akış izin listeleri (flowfuncs) yalnız yöneticiye görünür", function (assert) {
		function has(aGroups) {
			return aGroups.some(function (g) { return g.items.some(function (o) { return o.key === "flowfuncs"; }); });
		}
		assert.ok(has(Menu.build(true)), "yönetici görür");
		assert.notOk(has(Menu.build(false)), "yönetici olmayan görmez");
		assert.notOk(has(Menu.build(false, { FLOW: 1 })), "FLOW izni tek başına açmaz");
	});

	QUnit.test("her öğenin metni ve simgesi var", function (assert) {
		Menu.build(true).forEach(function (oGroup) {
			assert.ok(oGroup.textKey && oGroup.icon, oGroup.key);
			oGroup.items.forEach(function (o) {
				assert.ok(o.textKey && o.icon && o.target, o.key);
			});
		});
	});

	QUnit.test("hedefler: kabuk yolu, yönetim karması ya da yapım aşamasındaki ekran", function (assert) {
		assert.deepEqual(Menu.item("explorer").target, { route: "explorer" });
		assert.deepEqual(Menu.item("cabinets").target, { route: "cabinets" });
		assert.deepEqual(Menu.item("trash").target, { route: "trash" });
		assert.deepEqual(Menu.item("doctypes").target, { route: "doctypes" });
		assert.deepEqual(Menu.item("cabtpl").target, { route: "cabtpl" });
		assert.deepEqual(Menu.item("config").target, { route: "config" });
		assert.deepEqual(Menu.item("integ").target, { route: "integ" });
		assert.deepEqual(Menu.item("repos").target, { route: "repos" });
		assert.deepEqual(Menu.item("audit").target, { route: "audit" });
		assert.deepEqual(Menu.item("dash").target, { route: "dash" });
		assert.deepEqual(Menu.item("reports").target, { route: "reports" });
		assert.deepEqual(Menu.item("tasks").target, { route: "tasks" });
		assert.deepEqual(Menu.item("flows").target, { route: "flows" });
		assert.deepEqual(Menu.item("designer").target, { route: "designer" });
		assert.deepEqual(Menu.item("flowfuncs").target, { route: "flowfuncs" });
		assert.deepEqual(Menu.item("review").target, { route: "review" });
		assert.deepEqual(Menu.item("qpanel").target, { route: "qpanel" });
		assert.deepEqual(Menu.item("qdocs").target, { route: "qdocs" });
		assert.deepEqual(Menu.item("qcr").target, { route: "qcr" });
		assert.deepEqual(Menu.item("qack").target, { route: "qack" });
	});

	QUnit.test("alt sekme yok: belge türleri kendi ekranı (seçim listeleri ekranın düğmesinde); denetim sekmesi içeride", function (assert) {
		assert.notOk(Menu.item("doctypes").tabs, "belge türleri: kendi ekranı");
		assert.deepEqual(Menu.item("doctypes").also, ["ValueList"], "seçim listeleri yönetim sayfası bu öğeye ait");
		assert.notOk(Menu.item("audit").tabs, "denetim: kendi ekranı (erişim günlüğü sekmesi içeride)");
		assert.notOk(Menu.item("users").tabs, "sekmesiz öğe");
	});

	QUnit.test("karmadan seçili menü öğesi bulunur", function (assert) {
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/docs&/d/Document(DocId=1)"), "explorer");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/explorer?q=Navoi"), "explorer", "M7d gezgin rotası");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage"), "dash", "boş karma: gösterge paneli");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/dash"), "dash");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/reports?r=qual"), "reports");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/trash"), "trash");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/cabinets?folder=00000000-0000-0000-000a-000000000004"), "cabinets",
			"M7d kabinet rotası");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/DocType(Doctype='X',IsActiveEntity=true)"), "doctypes");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/ValueList"), "doctypes", "alt sekme üst öğeyi seçer");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/Audit"), "audit");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/Repo"), "repos", "depo tanımları depolar öğesinde");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/Config"), "config");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/audit?doc=X"), "audit");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/doctypes?id=ZFI_INV"), "doctypes");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/cabtpl"), "cabtpl");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/CabinetTpl"), "cabtpl", "FE sayfası da bu öğeye ait");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/integ"), "integ");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/repos"), "repos");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/config"), "config");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/users?u=ARAKHIMOVA"), "users");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/org"), "org");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/soon/effective"), "effective");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/qdocs?id=00000000000000000000000000008c00"), "qdocs");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/qpanel"), "qpanel");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/flowfuncs"), "flowfuncs");
		assert.strictEqual(Menu.keyFromHash("#DocHub-manage&/admin&/a/"), "");
	});

	QUnit.test("karmadan alt sekme bulunur", function (assert) {
		assert.strictEqual(Menu.tabFromHash("#DocHub-manage&/admin&/a/ValueList(1)"), "ValueList");
		assert.strictEqual(Menu.tabFromHash("#DocHub-manage&/docs"), "");
	});

	QUnit.test("düz liste: grup başlığı (simgesiz) ardından simgeli öğeler", function (assert) {
		var aFlat = Menu.flatten(Menu.build(false));
		assert.deepEqual(aFlat.slice(0, 5).map(function (o) { return o.key + "|" + (o.header ? "H" : o.icon); }), [
			"grp:general|H", "dash|sap-icon://business-objects-experience", "tasks|sap-icon://task",
			"reports|sap-icon://bar-chart", "grp:content|H"
		]);
		assert.strictEqual(aFlat[0].icon, "", "başlıkta simge yok");
	});

	QUnit.test("Menu badge from count", function (assert) {
		var aFlat = Menu.flatten(Menu.build(false));
		var aBadged = Menu.withBadges(aFlat, { tasks: 7 });
		assert.strictEqual(aBadged.filter(function (o) { return o.key === "tasks"; })[0].badge, "7");
		assert.strictEqual(aBadged.filter(function (o) { return o.key === "dash"; })[0].badge, "", "sayısız öğe boş");
		assert.strictEqual(aFlat[2].badge, undefined, "girdi değişmez");
		assert.strictEqual(Menu.badgeText(0), "", "sıfır gösterilmez");
		assert.strictEqual(Menu.badgeText(120), "99+");
		assert.strictEqual(Menu.badgeText(undefined), "");
	});
	QUnit.test("APP izni olmayan admin olmayan kullanıcı yetki grubunu görmez", function (assert) {
		function keys(aGroups) {
			return aGroups.map(function (g) { return g.key + ":" + g.items.map(function (o) { return o.key; }).join(","); });
		}
		assert.notOk(keys(Menu.build(false, {})).some(function (s) { return s.indexOf("auth:") === 0; }), "izinsiz: grup yok");
		// M7a final Ruling: APP kodları sunucuda zorlanana dek yönetim öğesi açmaz (boş/403 ekran olmasın).
		assert.notOk(keys(Menu.build(false, { ROLE: 1 })).some(function (s) { return s.indexOf("auth:") === 0; }), "ROLE: kapalı");
		assert.notOk(keys(Menu.build(false, { FLOW: 1 })).some(function (s) { return /designer|flows/.test(s); }), "FLOW: kapalı");
		assert.notOk(keys(Menu.build(false, { DTYPE: 1 })).some(function (s) { return s.indexOf("doctypes") >= 0; }), "DTYPE: kapalı");
		assert.ok(keys(Menu.build(true, {})).indexOf("auth:org,roles,users,effective") >= 0, "PFCG yöneticisi her şeyi görür");
	});
});
