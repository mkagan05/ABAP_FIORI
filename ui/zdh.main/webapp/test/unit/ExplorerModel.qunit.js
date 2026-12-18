/* global QUnit */
sap.ui.define(["zdh/main/screens/content/ExplorerModel"], function (ExplorerModel) {
	"use strict";

	var TYPES = { WRBTR: "N", BLDAT: "D", NAME1: "C" };
	function only(aConds) {
		return JSON.parse(ExplorerModel.conditionFilter(aConds, TYPES).json);
	}

	QUnit.module("ExplorerModel");

	QUnit.test("koşul değeri çevrilir: binlik nokta, ondalık virgül, GG.AA.YYYY", function (assert) {
		assert.deepEqual(only([{ field: "WRBTR", op: ">", low: "2.840.000" }]), [{ field: "WRBTR", op: "GT", low: "2840000" }]);
		assert.deepEqual(only([{ field: "WRBTR", op: "<", low: "1,5" }]), [{ field: "WRBTR", op: "LT", low: "1.5" }]);
		assert.deepEqual(only([{ field: "BLDAT", op: "=", low: "01.12.2026" }]), [{ field: "BLDAT", op: "EQ", low: "20261201" }]);
		assert.deepEqual(only([{ field: "NAME1", op: "≠", low: "Navoi Metall" }]), [{ field: "NAME1", op: "NE", low: "Navoi Metall" }]);
	});

	QUnit.test("arasında: iki değer BT low/high", function (assert) {
		assert.deepEqual(only([{ field: "BLDAT", op: "arasında", low: "01.11.2026", high: "15.11.2026" }]),
			[{ field: "BLDAT", op: "BT", low: "20261101", high: "20261115" }]);
		var o = ExplorerModel.conditionFilter([{ field: "WRBTR", op: "arasında", low: "1", high: "" }], TYPES);
		assert.deepEqual(o.errors, [0], "arasında ikinci değer zorunlu");
	});

	QUnit.test("geçersiz değer: satır işaretlenir, koşul gönderilmez", function (assert) {
		var o = ExplorerModel.conditionFilter([{ field: "WRBTR", op: ">", low: "abc" }, { field: "BLDAT", op: "=", low: "32.13.2026" },
			{ field: "NAME1", op: "=", low: "x" }], TYPES);
		assert.deepEqual(o.errors, [0, 1]);
		assert.deepEqual(JSON.parse(o.json), [{ field: "NAME1", op: "EQ", low: "x" }]);
	});

	QUnit.test("bozuk binlik gruplama geçersiz sayılır", function (assert) {
		var o = ExplorerModel.conditionFilter([{ field: "WRBTR", op: ">", low: "1.234.56" },
			{ field: "WRBTR", op: ">", low: "12.34" }, { field: "WRBTR", op: ">", low: "-1.234,5" }], TYPES);
		assert.deepEqual(o.errors, [0, 1]);
		assert.deepEqual(JSON.parse(o.json), [{ field: "WRBTR", op: "GT", low: "-1234.5" }]);
	});

	QUnit.test("boş koşul yok sayılır", function (assert) {
		var o = ExplorerModel.conditionFilter([{ field: "WRBTR", op: ">", low: "  " }, { field: "", op: "=", low: "x" }], TYPES);
		assert.equal(o.json, "");
		assert.deepEqual(o.errors, []);
	});

	QUnit.test("içerir → CP, joker eklenir", function (assert) {
		assert.deepEqual(only([{ field: "NAME1", op: "içerir", low: "navoi" }]), [{ field: "NAME1", op: "CP", low: "*navoi*" }]);
	});

	QUnit.test("kayıtlı ölçüt gidiş-dönüş eşit", function (assert) {
		var oState = { q: "Navoi", repo: "Z1", type: "ZFI_INV", sector: "S1", status: "F",
			conds: [{ field: "WRBTR", op: ">", low: "100.000", high: "" }] };
		var oCrit = ExplorerModel.criteria(oState);
		assert.deepEqual(JSON.parse(JSON.stringify(oCrit)), oCrit, "JSON'a yazılabilir");
		assert.deepEqual(ExplorerModel.applyCriteria(JSON.parse(JSON.stringify(oCrit))), oState);
		assert.deepEqual(ExplorerModel.applyCriteria({ type: "ZLG_CTR" }),
			{ q: "", repo: "", type: "ZLG_CTR", sector: "", status: "", conds: [] }, "eksik alanlar boş");
	});

	QUnit.test("queryString: süzgeçler VE, IndexFilter tırnak kaçışlı", function (assert) {
		assert.equal(ExplorerModel.queryString({ repo: "", type: "", sector: "", status: "" }, ""), "");
		assert.equal(ExplorerModel.queryString({ repo: "Z1", type: "ZFI_INV", sector: "00000000-0000-0000-0007-000000000010",
			status: "F" }, "[{\"low\":\"O'Neil\"}]"),
		"RepoId eq 'Z1' and DocType eq 'ZFI_INV' and SectorId eq 00000000-0000-0000-0007-000000000010 and DispStatus eq 'F'" +
			" and IndexFilter eq '[{\"low\":\"O''Neil\"}]'");
	});

	QUnit.test("fieldOptions tekrarsız, aranabilir, tür ve sıra düzeninde", function (assert) {
		var a = ExplorerModel.fieldOptions([
			{ Doctype: "ZFI_INV", Fieldname: "WRBTR", Text: "Tutar", Searchable: true, Seq: 60, Ftype: "N" },
			{ Doctype: "ZFI_INV", Fieldname: "LIFNR", Text: "Satıcı", Searchable: true, Seq: 20, Ftype: "C" },
			{ Doctype: "ZFI_INV", Fieldname: "WAERS", Text: "Para birimi", Searchable: false, Seq: 70, Ftype: "C" },
			{ Doctype: "ZFI_PAY", Fieldname: "WRBTR", Text: "Tutar", Searchable: true, Seq: 40, Ftype: "N" },
			{ Doctype: "ZSD_CTR", Fieldname: "NETWR", Text: "Tutar", Searchable: true, Seq: 50, Ftype: "N" }
		]);
		assert.deepEqual(a, [{ key: "LIFNR", text: "Satıcı", ftype: "C" }, { key: "WRBTR", text: "Tutar", ftype: "N" },
			{ key: "NETWR", text: "Tutar · NETWR", ftype: "N" }]);
	});
});
