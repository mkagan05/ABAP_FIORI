/* global QUnit */
sap.ui.define(["zdh/lib/uploadRules", "zdh/lib/Uploader"], function (uploadRules, Uploader) {
	"use strict";

	var mCfg = { maxFileSizeMb: 100, allowedExtensions: "pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg" };

	QUnit.module("uploadRules");

	QUnit.test(".exe reddedilir", function (assert) {
		var oRes = uploadRules.check({ name: "virus.exe", size: 10 }, mCfg);
		assert.ok(oRes, "red");
		assert.strictEqual(oRes.code, "EXT");
	});

	QUnit.test("en büyük boyuttan büyük dosya reddedilir", function (assert) {
		var oRes = uploadRules.check({ name: "a.pdf", size: 100 * 1024 * 1024 + 1 }, mCfg);
		assert.strictEqual(oRes.code, "SIZE");
		assert.strictEqual(uploadRules.check({ name: "a.pdf", size: 100 * 1024 * 1024 }, mCfg), null, "sınırda kabul");
	});

	QUnit.test("uzantı büyük/küçük harf duyarsız; uzantısız ve çift uzantı", function (assert) {
		assert.strictEqual(uploadRules.check({ name: "SCAN.PDF", size: 1 }, mCfg), null);
		assert.strictEqual(uploadRules.check({ name: "README", size: 1 }, mCfg).code, "EXT");
		assert.strictEqual(uploadRules.check({ name: "fatura.pdf.exe", size: 1 }, mCfg).code, "EXT");
		assert.strictEqual(uploadRules.check({ name: ".pdf", size: 1 }, mCfg).code, "EXT", "yalnız nokta + uzantı");
	});

	QUnit.test("boş dosya reddedilir", function (assert) {
		assert.strictEqual(uploadRules.check({ name: "a.pdf", size: 0 }, mCfg).code, "EMPTY");
	});

	QUnit.test("uzantı listesi ayrıştırılır (boşluk, nokta, büyük harf)", function (assert) {
		assert.deepEqual(uploadRules.parseExtensions(" PDF, .tif ,,png "), ["pdf", "tif", "png"]);
		assert.deepEqual(uploadRules.parseExtensions(""), []);
	});

	QUnit.test("not metni: uzantı yoksa ayraç yok", function (assert) {
		assert.strictEqual(uploadRules.note("pdf, TIF", 20), "pdf, tif · ≤ 20 MB");
		assert.strictEqual(uploadRules.note("", 100), "≤ 100 MB");
	});

	QUnit.module("Uploader", {
		afterEach: function () {
			this.oUploader.destroy();
		}
	});

	QUnit.test("Uploader kuralları Uppy'ye uygular ve filesReady yayar", function (assert) {
		this.oUploader = new Uploader({ maxFileSizeMb: 1, allowedExtensions: "pdf" });
		var oUploader = this.oUploader;
		var aRejected = [];
		var aReady = null;
		oUploader.attachFileRejected(function (oEvent) {
			aRejected.push(oEvent.getParameter("code"));
		});
		oUploader.attachFilesReady(function (oEvent) {
			aReady = oEvent.getParameter("files");
		});
		oUploader.placeAt("qunit-fixture");
		return oUploader.ready().then(function () {
			oUploader.addFile(new File(["x"], "a.exe", { type: "application/octet-stream" }));
			oUploader.addFile(new File([new Uint8Array(2 * 1024 * 1024)], "big.pdf", { type: "application/pdf" }));
			oUploader.addFile(new File(["%PDF"], "ok.pdf", { type: "application/pdf" }));
			assert.deepEqual(aRejected, ["EXT", "SIZE"]);
			assert.strictEqual(oUploader.getFiles().length, 1, "yalnız geçerli dosya eklendi");
			oUploader.submit();
			assert.strictEqual(aReady.length, 1);
			assert.strictEqual(aReady[0].name, "ok.pdf");
			assert.strictEqual(aReady[0].size, 4);
			assert.ok(aReady[0].file instanceof Blob, "ham dosya geçer");
			oUploader.reset();
			assert.strictEqual(oUploader.getFiles().length, 0);
		});
	});

	QUnit.test("Uploader notu sonradan gelen ayarlarla güncellenir", function (assert) {
		this.oUploader = new Uploader({ maxFileSizeMb: 100, allowedExtensions: "" });
		var oUploader = this.oUploader;
		oUploader.placeAt("qunit-fixture");
		return oUploader.ready().then(function () {
			oUploader.setAllowedExtensions("pdf");
			oUploader.setMaxFileSizeMb(5);
			assert.strictEqual(oUploader._oUppy.getPlugin("Dashboard").opts.note, "pdf · ≤ 5 MB");
		});
	});

	QUnit.test("Uploader dosya sayısı değişince filesChanged yayar", function (assert) {
		this.oUploader = new Uploader({ maxFileSizeMb: 1, allowedExtensions: "pdf" });
		var oUploader = this.oUploader;
		var aCounts = [];
		oUploader.attachFilesChanged(function (oEvent) {
			aCounts.push(oEvent.getParameter("count"));
		});
		oUploader.placeAt("qunit-fixture");
		return oUploader.ready().then(function () {
			oUploader.addFile(new File(["%PDF"], "a.pdf", { type: "application/pdf" }));
			oUploader.addFile(new File(["%PDF1"], "b.pdf", { type: "application/pdf" }));
			oUploader.addFile(new File(["x"], "c.exe", { type: "application/octet-stream" }));
			oUploader.reset();
			assert.deepEqual(aCounts, [1, 2, 0], "eklenen, reddedilmeyen ve temizlenen");
		});
	});
});
