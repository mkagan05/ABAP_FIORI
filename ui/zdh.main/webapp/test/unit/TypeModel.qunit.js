/* global QUnit */
sap.ui.define(["zdh/main/screens/types/TypeModel"], function (TypeModel) {
	"use strict";

	QUnit.module("TypeModel");

	QUnit.test("kpis: sayı, alan, eksik oranı 0,13 ve Warning, saklama yılı", function (assert) {
		var aFields = [{ Required: true }, { Required: true }, { Required: false }];
		var o = TypeModel.kpis({ RepoId: "Z1", RetentionMonths: 120 }, aFields, { DocCount: 402100, Missing: 512 });
		assert.deepEqual(o, { docs: 402100, repo: "Z1", fields: 3, required: 2, missing: 512, ratio: "0.13", state: "Warning",
			years: 10 });
		var oNone = TypeModel.kpis({ RepoId: "ZE", RetentionMonths: 0 }, [], null);
		assert.equal(oNone.docs, 0);
		assert.equal(oNone.ratio, "0.00", "belge yoksa oran 0, bölme hatası yok");
		assert.equal(oNone.state, "Good", "KpiTile tonu");
	});

	QUnit.test("ftypeText, retYears", function (assert) {
		assert.equal(TypeModel.ftypeText("C"), "CHAR");
		assert.equal(TypeModel.ftypeText("N"), "NUMC");
		assert.equal(TypeModel.ftypeText("D"), "DATS");
		assert.equal(TypeModel.retYears(120), 10);
		assert.equal(TypeModel.retYears(0), 0);
	});

	QUnit.test("placeholders iki alan; boş kalıp", function (assert) {
		assert.deepEqual(TypeModel.placeholders("{Şirket adı} ({Şirket kodu})"), ["Şirket adı", "Şirket kodu"]);
		assert.deepEqual(TypeModel.placeholders(""), []);
	});

	QUnit.test("previewRows K1: şablon + 3 düzey + 5 alt klasör", function (assert) {
		var oTpl = { name: "Sözleşme dosyası", levels: [
			{ LvlName: "Şirket", NamePattern: "{Şirket adı} ({Şirket kodu})", AutoSub: "" },
			{ LvlName: "İl", NamePattern: "{İl}", AutoSub: "" },
			{ LvlName: "Sözleşme", NamePattern: "{Sözleşme no} · {Karşı taraf}", AutoSub: JSON.stringify(
				["Ana sözleşme", "Ekler ve protokoller", "Yazışmalar", "Faturalar", "Teminatlar"].map(function (n) {
					return { name: n, types: [] };
				})) }] };
		var a = TypeModel.previewRows(oTpl, TypeModel.SAMPLES);
		assert.equal(a.length, 9);
		assert.deepEqual(a[0], { depth: 0, text: "Sözleşme dosyası", sub: false });
		assert.deepEqual(a[1], { depth: 1, text: "Namuna Enerji (2000)", sub: false });
		assert.equal(a[3].text, "SZL-2026-0141 · Toshkent Energo Servis");
		assert.deepEqual(a[4], { depth: 4, text: "Ana sözleşme", sub: true });
	});

	QUnit.test("preview_missing_sample_keeps_name: örneksiz alan adıyla, alt klasörsüz son düzey", function (assert) {
		var a = TypeModel.previewRows({ name: "T", levels: [{ LvlName: "Bölüm", NamePattern: "{Bölüm kodu} - {Yıl}",
			AutoSub: "" }] }, TypeModel.SAMPLES);
		assert.equal(a.length, 2);
		assert.equal(a[1].text, "Bölüm kodu - 2026", "Yıl örneği var, Bölüm kodu yok");
	});

	QUnit.test("openModeDefault", function (assert) {
		assert.equal(TypeModel.openModeDefault("SAP T001 · otomatik"), "S");
		assert.equal(TypeModel.openModeDefault("Elle"), "M");
		assert.equal(TypeModel.openModeDefault(""), "M");
	});

	QUnit.test("autoSub gidiş-dönüş; bozuk JSON boş", function (assert) {
		var a = [{ name: "Faturalar", types: ["ZFI_INV"] }];
		assert.deepEqual(TypeModel.parseAutoSub(TypeModel.stringifyAutoSub(a)), a);
		assert.deepEqual(TypeModel.parseAutoSub("{bozuk"), []);
		assert.deepEqual(TypeModel.parseAutoSub(""), []);
		assert.equal(TypeModel.stringifyAutoSub([]), "");
	});

	QUnit.test("splitMeta / joinMeta", function (assert) {
		assert.deepEqual(TypeModel.splitMeta(" İl ; Bölge;"), ["İl", "Bölge"]);
		assert.equal(TypeModel.joinMeta(["İl", "Bölge"]), "İl;Bölge");
	});

	QUnit.test("nextSeq: silinen düzeyin sırası yeniden kullanılmaz", function (assert) {
		assert.equal(TypeModel.nextSeq([{ Seq: 1 }, { Seq: 2 }], [{ Seq: 1 }, { Seq: 2 }, { Seq: 3 }]), 4,
			"etkin kayıtta 3 vardı (ekranda silindi): yeni düzey 4");
		assert.equal(TypeModel.nextSeq([{ Seq: 1 }, { Seq: 5 }], [{ Seq: 1 }]), 6);
		assert.equal(TypeModel.nextSeq([], []), 1);
	});

	QUnit.test("fieldOps: silinip aynı adla yeniden eklenen alan güncelleme olur (yinelenen anahtar yok)", function (assert) {
		var aOld = [{ Fieldname: "DOKNR", Ftype: "C", Flen: 25, Required: true, Searchable: true, SapSrc: "", Vlist: "", Seq: 10 },
			{ Fieldname: "DOKVR", Ftype: "C", Flen: 2, Required: true, Searchable: true, SapSrc: "", Vlist: "", Seq: 20 },
			{ Fieldname: "PSPID", Ftype: "C", Flen: 24, Required: false, Searchable: true, SapSrc: "", Vlist: "", Seq: 30 }];
		var aScreen = [
			{ Fieldname: "DOKVR", Ftype: "C", Flen: 2, Required: false, Searchable: true, SapSrc: "", Vlist: "", Seq: 20, isNew: false },
			{ Fieldname: "DOKNR", Ftype: "N", Flen: 10, Required: true, Searchable: false, SapSrc: "X-Y", Vlist: "", Seq: 40, isNew: true,
				name: "Çizim" },
			{ Fieldname: "NEW1", Ftype: "C", Flen: 5, Required: false, Searchable: false, SapSrc: "", Vlist: "", Seq: 50, isNew: true,
				name: "Yeni" }];
		var o = TypeModel.fieldOps(aOld, aScreen);
		assert.deepEqual(o.del.map(function (f) { return f.Fieldname; }), ["PSPID"]);
		assert.deepEqual(o.add.map(function (f) { return f.Fieldname; }), ["NEW1"]);
		assert.deepEqual(o.readd.map(function (f) { return f.Fieldname; }), ["DOKNR"], "yeniden eklenen: tüm alanlarla güncelleme");
		assert.deepEqual(o.upd.map(function (f) { return f.Fieldname; }), ["DOKVR"]);
	});
});
