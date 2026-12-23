/* global QUnit */
sap.ui.define(["zdh/main/screens/designer/Expr"], function (Expr) {
	"use strict";

	// ZCL_DH_WF_EXPR ltcl_expr ortamı: TUTAR = 1500 (N), AD = 'Ali' (S); belge türü ZFI_INV, indeks BUKRS = 7350.
	function env() {
		return Expr.env({
			defs: [{ name: "TUTAR", type: "N" }, { name: "AD", type: "S" }],
			vars: { TUTAR: "1500", AD: "Ali" },
			values: { DOCTYPE: "ZFI_INV", BUKRS: "7350" }
		});
	}
	function run(s) {
		return Expr.evaluate(s, env());
	}
	function fail(s) {
		try {
			run(s);
		} catch (e) {
			return e;
		}
		return null;
	}

	QUnit.module("Expr (ZCL_DH_WF_EXPR istemci kopyası)");

	QUnit.test("öncelik: 1 + 2 * 3 = 7, parantez, tekli eksi", function (assert) {
		assert.deepEqual(run("1 + 2 * 3"), { kind: "N", value: 7 });
		assert.equal(run("(1+2)*3").value, 9);
		assert.equal(run("-2 * 3 + 10 / 4").value, -3.5);
	});

	QUnit.test("tırnak içinde işleç ve '' kaçışı tek parça metin", function (assert) {
		assert.deepEqual(run("'A AND B' & 'O''Neil'"), { kind: "S", value: "A AND BO'Neil" });
	});

	QUnit.test("IF kısa devre: seçilmeyen dal değerlendirilmez", function (assert) {
		assert.deepEqual(run("IF(TRUE,1,1/0)"), { kind: "N", value: 1 });
		assert.equal(run("IF(TUTAR < 10, 'az', 'çok')").value, "çok");
	});

	QUnit.test("1/0 hata (181), bilinmeyen değişken (179), bilinmeyen fonksiyon (193)", function (assert) {
		var e = fail("1/0");
		assert.ok(e instanceof Error, "Error");
		assert.equal(e.msgno, "181");
		e = fail("X + 1");
		assert.equal(e.msgno, "179");
		assert.deepEqual(e.args, ["X"]);
		assert.equal(fail("FOO(1)").msgno, "193");
	});

	QUnit.test("karşılaştırma: iki taraf sayıysa sayısal, değilse harf duyarsız metin", function (assert) {
		assert.deepEqual(run("'10' > '9'"), { kind: "B", value: true });
		assert.strictEqual(run("'b' > 'A'").value, true);
		assert.strictEqual(run("'ali' = AD").value, true);
		assert.strictEqual(run("TUTAR <> 1500").value, false);
	});

	QUnit.test("mantık: AND, OR, NOT; mantıksal olmayan işlenen hata", function (assert) {
		assert.strictEqual(run("TUTAR > 1000 AND NOT ISEMPTY(AD)").value, true);
		assert.strictEqual(run("TUTAR > 2000 OR FALSE").value, false);
		assert.strictEqual(run("FALSE AND 1/0 = 1").value, false, "AND kısa devre");
		assert.equal(fail("1 AND TRUE").msgno, "178");
	});

	QUnit.test("sözdizimi hatası konumu (178, .position)", function (assert) {
		var e = fail("1 +");
		assert.equal(e.msgno, "178");
		assert.strictEqual(e.position, 4);
		assert.equal(fail("'açık").msgno, "178");
		assert.equal(fail("(1 + 2").msgno, "178");
		assert.equal(fail("DOC.NOPE").msgno, "178");
		assert.equal(fail("1 < 2 < 3").msgno, "178", "karşılaştırma zincirlenmez");
		assert.equal(fail("LEN(1, 2)").msgno, "178", "bağımsız değişken sayısı");
	});

	QUnit.test("sınırlar: 1000 karakter, derinlik 20 (182)", function (assert) {
		assert.equal(fail(new Array(1002).join("1")).msgno, "182");
		var s21 = new Array(22).join("(") + "1" + new Array(22).join(")");
		assert.equal(fail(s21).msgno, "182");
		var s20 = new Array(21).join("(") + "1" + new Array(21).join(")");
		assert.equal(run(s20).value, 1);
	});

	QUnit.test("belge, indeks alanları ve fonksiyonlar", function (assert) {
		assert.strictEqual(run("DOC.DOCTYPE = 'zfi_inv' AND IDX.BUKRS = 7350").value, true);
		assert.equal(run("UPPER(AD) & LOWER('X') & '|' & TRIM('  a b  ') & '|'").value, "ALIx|a b|");
		assert.equal(run("LEN(AD) + NUM('2.5')").value, 5.5);
		assert.equal(run("STR(TUTAR / 4)").value, "375");
		assert.equal(run("ROUND(10 / 3, 2)").value, 3.33);
		assert.strictEqual(run("CONTAINS(AD, 'LI') AND STARTS(AD, 'a')").value, true);
		assert.equal(run("SUBSTR('ABCDEF',2,3)").value, "BCD");
		assert.deepEqual(run("ADDDAYS('20261230',3)"), { kind: "D", value: "20270102" });
		assert.equal(run("TODAY()").kind, "D");
		assert.equal(run("IDX.YOK").value, "", "olmayan indeks alanı boş metin");
	});

	QUnit.test("toText: düz ondalık, üssüz", function (assert) {
		assert.equal(Expr.toText({ kind: "N", value: 12.5 }), "12.5");
		assert.equal(Expr.toText({ kind: "N", value: 1500 }), "1500");
		assert.equal(Expr.toText({ kind: "N", value: 1.25e-4 }), "0.000125");
		assert.equal(Expr.toText({ kind: "N", value: 1e21 }), "1000000000000000000000");
		assert.equal(Expr.toText({ kind: "N", value: 0.1 + 0.2 }), "0.3", "kayan nokta gürültüsü yok");
		assert.equal(Expr.toText({ kind: "B", value: true }), "TRUE");
		assert.equal(Expr.toText(run("ROUND(1500,-2)")), "1500");
	});

	QUnit.test("check: değerlendirmeden sözdizimi, değişken ve fonksiyon hataları", function (assert) {
		assert.deepEqual(Expr.check("TUTAR + 1", ["TUTAR"]), []);
		assert.deepEqual(Expr.check("X + 1", ["TUTAR"]).map(function (e) { return e.msgno; }), ["179"]);
		assert.deepEqual(Expr.check("FOO(1)", []).map(function (e) { return e.msgno; }), ["193"]);
		assert.deepEqual(Expr.check("1 +", []).map(function (e) { return e.msgno; }), ["178"]);
	});

	QUnit.test("refs: ifadenin başvurduğu değişkenler, belge ve indeks alanları", function (assert) {
		assert.deepEqual(Expr.refs("TUTAR > 1 AND DOC.DOCTYPE = 'X' AND IDX.bukrs = 'A' AND 'IDX.NO' <> ''"),
			{ vars: ["TUTAR"], doc: ["DOCTYPE"], idx: ["BUKRS"] });
		assert.deepEqual(Expr.refs("1 +"), { vars: [], doc: [], idx: [] }, "ayrıştırılamayan");
	});

	QUnit.test("store: değişken tipine göre saklama (ZCL_DH_WF_VARS to_stored), uymazsa 192", function (assert) {
		assert.equal(Expr.store("T", "N", { kind: "S", value: "12.50" }), "12.5");
		assert.equal(Expr.store("T", "B", { kind: "S", value: "true" }), "TRUE");
		assert.equal(Expr.store("T", "D", { kind: "S", value: "20261218" }), "20261218");
		assert.equal(Expr.store("T", "N", { kind: "S", value: "" }), "", "NULL her tipe");
		assert.equal(Expr.store("T", "S", { kind: "N", value: 3 }), "3");
		var e;
		try {
			Expr.store("T", "D", { kind: "S", value: "20261332" });
		} catch (x) {
			e = x;
		}
		assert.equal(e && e.msgno, "192");
	});

	QUnit.test("isVarName: ^[A-Z][A-Z0-9_]{0,29}$ ve ayrılmış adlar", function (assert) {
		assert.ok(Expr.isVarName("TUTAR_1"));
		assert.notOk(Expr.isVarName("1A"));
		assert.notOk(Expr.isVarName("tutar"), "büyük harf");
		assert.notOk(Expr.isVarName("A" + new Array(31).join("B")), "30 karakterden uzun");
		["DOC", "IDX", "TRUE", "FALSE", "NULL", "AND", "OR", "NOT"].forEach(function (s) {
			assert.notOk(Expr.isVarName(s), s);
		});
	});
});
