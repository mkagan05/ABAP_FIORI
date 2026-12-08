/* global QUnit */
sap.ui.define(["zdh/lib/formatter"], function (formatter) {
	"use strict";

	QUnit.module("formatter.fileSize");

	QUnit.test("1288490 bayt → 1,2 MB (tr), 1.2 MB (en)", function (assert) {
		assert.strictEqual(formatter.fileSize(1288490, "tr"), "1,2 MB");
		assert.strictEqual(formatter.fileSize(1288490, "en"), "1.2 MB");
	});

	QUnit.test("uz → EN biçimi", function (assert) {
		assert.strictEqual(formatter.fileSize(1288490, "uz"), "1.2 MB");
	});

	QUnit.test("küçük, KB ve GB değerleri", function (assert) {
		assert.strictEqual(formatter.fileSize(512, "en"), "512 B");
		assert.strictEqual(formatter.fileSize(2048, "en"), "2 KB");
		assert.strictEqual(formatter.fileSize(3 * 1024 * 1024 * 1024, "en"), "3 GB");
		assert.strictEqual(formatter.fileSize(0, "en"), "0 B");
	});

	QUnit.test("boş/geçersiz değer → boş metin", function (assert) {
		assert.strictEqual(formatter.fileSize(null, "en"), "");
		assert.strictEqual(formatter.fileSize(undefined, "en"), "");
		assert.strictEqual(formatter.fileSize("abc", "en"), "");
	});

	QUnit.module("formatter.status / mimeIcon");

	QUnit.test("durum kodu i18n metnine çevrilir", function (assert) {
		assert.strictEqual(formatter.status("A"), "Active");
		assert.strictEqual(formatter.status("T"), "In trash");
		assert.strictEqual(formatter.status("X"), "X", "bilinmeyen kod olduğu gibi döner");
	});

	QUnit.test("MIME türüne göre simge", function (assert) {
		assert.strictEqual(formatter.mimeIcon("application/pdf"), "sap-icon://pdf-attachment");
		assert.strictEqual(formatter.mimeIcon("image/tiff"), "sap-icon://attachment-photo");
		assert.strictEqual(formatter.mimeIcon("image/png"), "sap-icon://attachment-photo");
		assert.strictEqual(formatter.mimeIcon(
			"application/vnd.openxmlformats-officedocument.wordprocessingml.document"), "sap-icon://doc-attachment");
		assert.strictEqual(formatter.mimeIcon(
			"application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"), "sap-icon://excel-attachment");
		assert.strictEqual(formatter.mimeIcon("application/octet-stream"), "sap-icon://document");
		assert.strictEqual(formatter.mimeIcon(""), "sap-icon://document");
	});
});
