sap.ui.define(["zdh/cabinet/model/FolderTree"], function (FolderTree) {
	"use strict";

	var ROOT = FolderTree.ROOT;
	var mChildren = {};
	mChildren[ROOT] = [{ id: "A", text: "Finance" }, { id: "B", text: "HR" }];
	mChildren.A = [{ id: "A1", text: "Invoices" }];
	mChildren.A1 = [];

	function loader(aCalls) {
		return function (sParent) {
			aCalls.push(sParent);
			return Promise.resolve(mChildren[sParent] || []);
		};
	}

	QUnit.module("FolderTree");

	QUnit.test("tree loads children lazily", function (assert) {
		var aCalls = [];
		var oTree = new FolderTree(loader(aCalls));
		var oModel = oTree.getModel();
		return oTree.loadRoots().then(function () {
			assert.deepEqual(aCalls, [ROOT], "yalnız kökler okundu");
			assert.deepEqual(oModel.getProperty("/nodes").map(function (n) { return n.text; }), ["Finance", "HR"]);
			assert.ok(oModel.getProperty("/nodes/0/nodes/0/placeholder"), "açılabilir görünmesi için yer tutucu");
			return oTree.expand("/nodes/0");
		}).then(function () {
			assert.deepEqual(aCalls, [ROOT, "A"], "açılınca alt klasörler okundu");
			assert.deepEqual(oModel.getProperty("/nodes/0/nodes").map(function (n) { return n.id; }), ["A1"]);
			return oTree.expand("/nodes/0");
		}).then(function () {
			assert.deepEqual(aCalls, [ROOT, "A"], "ikinci açılışta yeniden okunmaz");
			return oTree.expand("/nodes/0/nodes/0");
		}).then(function () {
			assert.deepEqual(oModel.getProperty("/nodes/0/nodes/0/nodes"), [], "yaprak: yer tutucu kalkar");
			mChildren.A = [{ id: "A1", text: "Invoices" }, { id: "A2", text: "Contracts" }];
			return oTree.reloadChildren("A");
		}).then(function () {
			assert.deepEqual(aCalls, [ROOT, "A", "A1", "A"], "değişiklikten sonra üst klasör yeniden okunur");
			assert.deepEqual(oModel.getProperty("/nodes/0/nodes").map(function (n) { return n.id; }), ["A1", "A2"]);
			assert.strictEqual(oTree.pathOf("A2"), "/nodes/0/nodes/1", "yol bulunur");
			return oTree.reloadChildren(ROOT);
		}).then(function () {
			assert.deepEqual(aCalls.slice(-1), [ROOT], "kök yeniden okunur");
		});
	});
});
