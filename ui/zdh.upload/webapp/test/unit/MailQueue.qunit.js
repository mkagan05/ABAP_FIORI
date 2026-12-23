sap.ui.define(["zdh/upload/model/MailQueue"], function (MailQueue) {
	"use strict";

	QUnit.module("MailQueue");

	QUnit.test("toFiles base64 içerikten adlı dosya üretir", function (assert) {
		var aFiles = MailQueue.toFiles([
			{ AttNo: 2, FileName: "b.txt", Mime: "text/plain", Content: "YWJj" },
			{ AttNo: 1, FileName: "a.pdf", Mime: "", Content: "" }
		]);
		assert.strictEqual(aFiles.length, 2);
		assert.strictEqual(aFiles[0].name, "a.pdf", "ek sırasına göre");
		assert.strictEqual(aFiles[0].type, "application/octet-stream", "boş MIME");
		assert.strictEqual(aFiles[0].size, 0);
		assert.strictEqual(aFiles[1].name, "b.txt");
		assert.strictEqual(aFiles[1].size, 3);
		var done = assert.async();
		new Response(aFiles[1]).text().then(function (s) {
			assert.strictEqual(s, "abc", "içerik");
			done();
		});
	});

	QUnit.test("toFiles base64url ve boşluklu içeriği çözer", function (assert) {
		// 0xfb 0xff → "+/8=" (base64) ve "-_8" (base64url)
		var aFiles = MailQueue.toFiles([{ AttNo: 1, FileName: "x.bin", Mime: "application/x", Content: "-_8" },
			{ AttNo: 2, FileName: "y.bin", Mime: "application/x", Content: "+/8=\n" }]);
		var done = assert.async();
		Promise.all(aFiles.map(function (f) {
			return new Response(f).arrayBuffer();
		})).then(function (a) {
			assert.deepEqual(Array.from(new Uint8Array(a[0])), [0xfb, 0xff]);
			assert.deepEqual(Array.from(new Uint8Array(a[1])), [0xfb, 0xff]);
			done();
		});
	});

	QUnit.test("docIds yalnız başarılı sonuçların kimliklerini verir", function (assert) {
		assert.deepEqual(MailQueue.docIds([{ status: "ok", docId: "D1" }, { status: "error" }, { status: "skipped" },
			{ status: "ok", docId: "D2" }]), ["D1", "D2"]);
		assert.deepEqual(MailQueue.docIds([]), []);
	});
});
