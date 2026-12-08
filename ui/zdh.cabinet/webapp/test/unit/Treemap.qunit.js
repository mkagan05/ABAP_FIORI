sap.ui.define(["zdh/cabinet/model/Treemap", "zdh/cabinet/model/CabinetState"], function (Treemap, CabinetState) {
	"use strict";

	QUnit.module("Treemap");

	QUnit.test("treemap built from FolderUsage (value=size, name=text)", function (assert) {
		var aUsage = [
			{ FolderId: "A", Uname: "U", DocCount: 3, TotalSize: "3000" },
			{ FolderId: "B", Uname: "U", DocCount: 1, TotalSize: 9000 },
			{ FolderId: "C", Uname: "U", DocCount: 2, TotalSize: null },
			{ FolderId: "D", Uname: "U", DocCount: 1, TotalSize: 10 }
		];
		var aData = Treemap.build(aUsage, { A: "Finance", B: "HR", C: "Empty" });
		assert.deepEqual(aData, [
			{ id: "B", name: "HR", value: 9000, docCount: 1 },
			{ id: "A", name: "Finance", value: 3000, docCount: 3 },
			{ id: "D", name: "D", value: 10, docCount: 1 }
		], "büyükten küçüğe, boyutsuzlar dışarıda, metin yoksa kimlik");
		var oOption = Treemap.option(aData, "en");
		assert.strictEqual(oOption.series[0].type, "treemap");
		assert.strictEqual(oOption.series[0].data, aData);
		assert.strictEqual(oOption.series[0].nodeClick, false, "yakınlaştırma yok: tıklama seçim içindir");
		assert.ok(oOption.tooltip.formatter({ data: aData[1] }).indexOf("Finance") >= 0, "ipucu");
	});

	QUnit.test("treemap click selects folder", function (assert) {
		var oState = new CabinetState();
		oState.selectFromChart({ name: "HR", value: 9000, data: { id: "B", name: "HR" } });
		assert.strictEqual(oState.getProperty("/selectedId"), "B");
		assert.strictEqual(oState.getProperty("/selectedText"), "HR");
		oState.selectFromChart({ name: "x", data: null });
		assert.strictEqual(oState.getProperty("/selectedId"), "B", "kimliksiz tıklama seçimi değiştirmez");
		oState.select("A", "Finance");
		assert.strictEqual(oState.getProperty("/selectedText"), "Finance");
	});
});
