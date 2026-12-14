sap.ui.define(["zdh/upload/model/IndexForm"], function (IndexForm) {
	"use strict";

	var aFields = [
		{ Fieldname: "CITY", Ftype: "C", Flen: 60, Required: false, Vlist: "CITIES", Seq: 4, Text: "City" },
		{ Fieldname: "VENDOR", Ftype: "C", Flen: 10, Required: true, Vlist: "", Seq: 1, Text: "Vendor" },
		{ Fieldname: "AMOUNT", Ftype: "N", Flen: 15, Required: false, Vlist: "", Seq: 2, Text: "Amount" },
		{ Fieldname: "DOCDATE", Ftype: "D", Flen: 10, Required: true, Vlist: "", Seq: 3, Text: "Date" }
	];
	var mLists = { CITIES: [{ key: "IST", text: "Istanbul" }, { key: "TAS", text: "Tashkent" }] };

	QUnit.module("IndexForm");

	QUnit.test("IndexForm builds required/number/date/list fields", function (assert) {
		var aDefs = IndexForm.build(aFields, mLists);
		assert.deepEqual(aDefs.map(function (d) { return d.name; }), ["VENDOR", "AMOUNT", "DOCDATE", "CITY"], "Seq sırası");
		assert.deepEqual(aDefs.map(function (d) { return d.type; }), ["text", "number", "date", "list"], "türler");
		assert.deepEqual(aDefs.map(function (d) { return d.required; }), [true, false, true, false], "zorunluluk");
		assert.strictEqual(aDefs[0].maxLength, 10, "uzunluk");
		assert.strictEqual(aDefs[0].label, "Vendor", "etiket");
		assert.deepEqual(aDefs[3].items, mLists.CITIES, "değer listesi");
		assert.deepEqual(IndexForm.build([{ Fieldname: "X", Ftype: "C", Flen: 0, Vlist: "NONE", Seq: 1 }], {})[0].items, [], "bilinmeyen liste boş");
		assert.strictEqual(IndexForm.build([{ Fieldname: "X", Ftype: "C", Flen: 0, Seq: 1 }], {})[0].label, "X", "metin yoksa alan adı");
	});

	QUnit.test("required empty blocks submit", function (assert) {
		var aDefs = IndexForm.build(aFields, mLists);
		assert.deepEqual(IndexForm.missing(aDefs, { VENDOR: "  ", AMOUNT: "5" }), ["VENDOR", "DOCDATE"], "boş ve boşluklu zorunlular");
		assert.deepEqual(IndexForm.missing(aDefs, { VENDOR: "V100", DOCDATE: "2026-12-08" }), [], "tamam");
		assert.deepEqual(IndexForm.toIndex(aDefs, { VENDOR: " V100 ", AMOUNT: "", DOCDATE: "2026-12-08", CITY: "IST" }), [
			{ Fieldname: "VENDOR", ValueC: "V100" },
			{ Fieldname: "DOCDATE", ValueC: "2026-12-08" },
			{ Fieldname: "CITY", ValueC: "IST" }
		], "boşlar gönderilmez, değerler kırpılır");
		assert.strictEqual(IndexForm.toDupJson(aDefs, { VENDOR: "V100", CITY: "IST" }),
			'[{"field":"VENDOR","value":"V100"},{"field":"CITY","value":"IST"}]', "mükerrer anahtar JSON'u");
	});

	QUnit.test("fill: SAP değerleri yalnız tanımlı alanlara yazılır, listede olmayan değer atlanır", function (assert) {
		var aDefs = [{ name: "BUKRS", type: "text" }, { name: "BLDAT", type: "date" },
			{ name: "WAERS", type: "list", items: [{ key: "UZS", text: "UZS" }] }];
		var mOut = IndexForm.fill(aDefs, { BUKRS: "1000", KEEP: "x" }, [
			{ Fieldname: "BUKRS", ValueC: "2000" }, { Fieldname: "BLDAT", ValueC: "2026-11-28" },
			{ Fieldname: "WAERS", ValueC: "USD" }, { Fieldname: "XYZ", ValueC: "1" }]);
		assert.deepEqual(mOut, { BUKRS: "2000", BLDAT: "2026-11-28", KEEP: "x" });
	});
});
