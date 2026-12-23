sap.ui.define(["zdh/upload/model/CsvImport", "zdh/upload/model/ValueFormat"], function (CsvImport, ValueFormat) {
	"use strict";

	function file(sName) {
		return { name: sName, type: "application/pdf", file: new Blob(["x"]) };
	}
	var mCatalog = {
		types: {
			ZINV: { conf: 2, defs: [
				{ name: "LIFNR", type: "text", required: true, items: [] },
				{ name: "WRBTR", type: "number", required: false, items: [] },
				{ name: "BLDAT", type: "date", required: false, items: [] },
				{ name: "CITY", type: "list", required: false, items: [{ key: "TAS", text: "Tashkent" }] }
			] },
			ZCON: { conf: 3, defs: [] }
		},
		orgs: { "EN-HK": "00000000-0000-0000-0000-0000000006a0" }
	};
	var aFiles = [file("f1.pdf"), file("f2.pdf"), file("f3.pdf")];

	QUnit.module("CsvImport.parse");

	QUnit.test("tırnaklı alan: ayırıcı, satır sonu ve \"\" kaçışı", function (assert) {
		var o = CsvImport.parse('Dosya;Baslik\r\nf1.pdf;"Ödeme; ""acil""\nikinci satır"\r\nf2.pdf;Düz\n');
		assert.deepEqual(o.header, ["Dosya", "Baslik"], "başlık");
		assert.deepEqual(o.rows, [["f1.pdf", "Ödeme; \"acil\"\nikinci satır"], ["f2.pdf", "Düz"]], "satırlar");
		assert.deepEqual(o.lines, [2, 4], "kaynak satır numaraları (tırnak içi satır sonu sayılır)");
	});

	QUnit.test("BOM ve ayırıcı: ilk satırdan ; ya da , sezilir", function (assert) {
		var o = CsvImport.parse("﻿Dosya,Tur,Baslik\nf1.pdf,ZINV,\"A, B\"");
		assert.deepEqual(o.header, ["Dosya", "Tur", "Baslik"], "BOM atılır, virgül ayırıcı");
		assert.deepEqual(o.rows, [["f1.pdf", "ZINV", "A, B"]]);
		var o2 = CsvImport.parse("Dosya;Tur\nf1.pdf;ZINV,ZCON");
		assert.deepEqual(o2.rows, [["f1.pdf", "ZINV,ZCON"]], "noktalı virgül ayırıcıyken virgül değerdedir");
	});

	QUnit.test("boş satır yok sayılır", function (assert) {
		var o = CsvImport.parse("Dosya;Tur\n\nf1.pdf;ZINV\n;\n   \nf2.pdf;ZCON\n");
		assert.deepEqual(o.rows, [["f1.pdf", "ZINV"], ["f2.pdf", "ZCON"]]);
		assert.deepEqual(o.lines, [3, 6]);
	});

	QUnit.module("CsvImport.plan");

	QUnit.test("plan: geçerli satır indeks, birim ve varsayılan gizlilikle hazır", function (assert) {
		var p = CsvImport.plan(CsvImport.parse("dosya;TUR;Baslik;Birim;lifnr;WRBTR;BLDAT;CITY\n" +
			"f1.pdf;zinv;Fatura 1;EN-HK;V100;1.234,56;08.12.2026;TAS\nf2.pdf;ZCON;;;;;;"), aFiles, mCatalog);
		assert.strictEqual(p.ready, 2, "iki satır hazır");
		assert.strictEqual(p.errors, 0);
		var r = p.rows[0];
		assert.strictEqual(r.status, "ok");
		assert.strictEqual(r.line, 2);
		assert.strictEqual(r.file, aFiles[0], "dosya adıyla eşleşir");
		assert.strictEqual(r.docType, "ZINV", "tür büyük harfe çevrilir");
		assert.strictEqual(r.title, "Fatura 1");
		assert.strictEqual(r.orgId, "00000000-0000-0000-0000-0000000006a0");
		assert.strictEqual(r.conf, 2, "türün varsayılan gizliliği");
		assert.deepEqual(r.index, [{ Fieldname: "LIFNR", ValueC: "V100" }, { Fieldname: "WRBTR", ValueC: "1234.56" },
			{ Fieldname: "BLDAT", ValueC: "2026-12-08" }, { Fieldname: "CITY", ValueC: "TAS" }], "sayı ve tarih sunucu biçiminde");
		assert.strictEqual(p.rows[1].title, "f2", "başlık boşsa dosya adı (uzantısız)");
		assert.strictEqual(p.rows[1].orgId, "", "birim boş");
		assert.strictEqual(p.rows[1].conf, 3);
	});

	QUnit.test("plan: Türkçe harfli sabit başlıklar tanınır; dosya adı büyük/küçük harfe bakmadan eşleşir", function (assert) {
		var p = CsvImport.plan(CsvImport.parse("Dosya;Tür;Başlık;BİRİM;Gizlilik;LIFNR\nF1.PDF;ZINV;Sözleşme;EN-HK;4;V1\n" +
			"f2.pdf;ZCON;İkinci;;;"), aFiles, mCatalog);
		assert.strictEqual(p.ready, 2, JSON.stringify(p.rows.map(function (r) { return r.error; })));
		var r = p.rows[0];
		assert.strictEqual(r.file, aFiles[0], "F1.PDF → f1.pdf");
		assert.strictEqual(r.docType, "ZINV");
		assert.strictEqual(r.title, "Sözleşme");
		assert.strictEqual(r.orgId, "00000000-0000-0000-0000-0000000006a0");
		assert.strictEqual(r.conf, 4);
		assert.deepEqual(r.warnings, [], "sabit sütunlar indeks alanı sayılmaz");
		var aTwo = [file("Rapor.pdf"), file("rapor.pdf")];
		var q = CsvImport.plan(CsvImport.parse("DOSYA;TUR\nrapor.pdf;ZCON\nRAPOR.pdf;ZCON"), aTwo, mCatalog);
		assert.strictEqual(q.rows[0].file, aTwo[1], "tam eşleşme önce gelir");
		assert.strictEqual(q.rows[1].error.key, "csvErrNoFile", "harf farkıyla birden çok dosya varsa eşleşmez");
	});

	QUnit.test("plan: dosya yok / tür bilinmiyor / birim bilinmiyor / zorunlu boş / geçersiz sayı / listede yok", function (assert) {
		var p = CsvImport.plan(CsvImport.parse("Dosya;Tur;Birim;LIFNR;WRBTR;BLDAT;CITY;Gizlilik\n" +
			"yok.pdf;ZINV;;V1;;;;\n" +
			"f1.pdf;ZXXX;;V1;;;;\n" +
			"f1.pdf;ZINV;HQ-XX;V1;;;;\n" +
			"f1.pdf;ZINV;;;;;;\n" +
			"f1.pdf;ZINV;;V1;1.5;;;\n" +
			"f1.pdf;ZINV;;V1;;31.02.2026;;\n" +
			"f1.pdf;ZINV;;V1;;;IST;\n" +
			"f1.pdf;ZINV;;V1;;;;7\n" +
			";ZINV;;V1;;;;"), aFiles, mCatalog);
		assert.deepEqual(p.rows.map(function (r) { return r.error && r.error.key; }), ["csvErrNoFile", "csvErrNoType",
			"csvErrNoOrg", "csvErrRequired", "csvErrNumber", "csvErrDate", "csvErrList", "csvErrConf", "csvErrNoFile"]);
		assert.deepEqual(p.rows[2].error.args, ["HQ-XX"], "hata metni argümanı");
		assert.deepEqual(p.rows[3].error.args, ["LIFNR"]);
		assert.deepEqual(p.rows[6].error.args, ["CITY", "IST"]);
		assert.strictEqual(p.ready, 0);
		assert.strictEqual(p.errors, 9);
		assert.ok(p.rows.every(function (r) { return r.status === "error"; }));
	});

	QUnit.test("türde olmayan sütun uyarı: satır hazır, değer yazılmaz", function (assert) {
		var p = CsvImport.plan(CsvImport.parse("Dosya;Tur;LIFNR;KOSTL\nf1.pdf;ZINV;V1;4711\nf2.pdf;ZCON;;"), aFiles, mCatalog);
		assert.strictEqual(p.rows[0].status, "ok");
		assert.deepEqual(p.rows[0].index, [{ Fieldname: "LIFNR", ValueC: "V1" }], "KOSTL yazılmaz");
		assert.deepEqual(p.rows[0].warnings, [{ key: "csvWarnColumn", args: ["KOSTL"] }]);
		assert.deepEqual(p.rows[1].warnings, [], "boş değerli bilinmeyen sütun uyarı vermez");
		assert.strictEqual(p.rows[1].status, "ok", "ZCON'da LIFNR boş: uyarı yok");
	});

	QUnit.test("500 satır sınırı", function (assert) {
		assert.strictEqual(CsvImport.MAX_ROWS, 500);
		var a = ["Dosya;Tur"];
		for (var i = 0; i < 501; i++) {
			a.push("f1.pdf;ZCON");
		}
		var p = CsvImport.plan(CsvImport.parse(a.join("\n")), aFiles, mCatalog);
		assert.strictEqual(p.tooMany, 501, "fazlası reddedilir");
		assert.deepEqual(p.rows, []);
		assert.strictEqual(p.ready, 0);
		a.pop();
		assert.strictEqual(CsvImport.plan(CsvImport.parse(a.join("\n")), aFiles, mCatalog).ready, 500, "tam 500 kabul");
	});

	QUnit.test("typeCodes: tür sütunu Türkçe başlıkla da bulunur, kodlar tekil ve büyük harf", function (assert) {
		assert.deepEqual(CsvImport.typeCodes(CsvImport.parse("Dosya;Tür;Başlık\na.pdf;invoice;A\nb.pdf;INVOICE;B\nc.pdf;Contract;C\nd.pdf;;D")),
			["INVOICE", "CONTRACT"]);
		assert.deepEqual(CsvImport.typeCodes(CsvImport.parse("DOSYA;TÜR\na.pdf;invoice")), ["INVOICE"]);
		assert.deepEqual(CsvImport.typeCodes(CsvImport.parse("Dosya;Baslik\na.pdf;A")), [], "tür sütunu yok");
	});

	QUnit.test("plan: başlık verilmezse dosya adından gelen başlık 120 karakterde kesilir", function (assert) {
		var sLong = new Array(131).join("x");
		var p = CsvImport.plan(CsvImport.parse("Dosya;Tur\n" + sLong + ".pdf;INVOICE"), [file(sLong + ".pdf")],
			{ types: { INVOICE: { conf: 2, defs: [] } }, orgs: {} });
		assert.strictEqual(p.rows[0].title.length, 120);
	});

	QUnit.module("ValueFormat");

	QUnit.test("sayı ve tarih çevrilir", function (assert) {
		assert.strictEqual(ValueFormat.number("1.234,56"), "1234.56");
		assert.strictEqual(ValueFormat.number("-12"), "-12");
		assert.strictEqual(ValueFormat.number("1 234,5"), "1234.5", "boşluk binlik");
		assert.strictEqual(ValueFormat.number("1.5"), "", "nokta yalnız binlik");
		assert.strictEqual(ValueFormat.number("abc"), "");
		assert.strictEqual(ValueFormat.date("8.12.2026"), "2026-12-08");
		assert.strictEqual(ValueFormat.date("29.02.2025"), "", "takvimde yok");
		assert.strictEqual(ValueFormat.date("2026-12-08"), "", "yalnız GG.AA.YYYY");
	});

	QUnit.test("UTF-8 olmayan dosya sezilir", function (assert) {
		// Windows-1254 "Başlık" UTF-8 diye okununca U+FFFD olur
		assert.ok(CsvImport.badEncoding("Dosya;Tur;Ba\uFFFDl\uFFFDk"), "değiştirme karakteri");
		assert.notOk(CsvImport.badEncoding("Dosya;Tur;Başlık;Название"), "geçerli UTF-8");
	});
});
