/* global QUnit */
sap.ui.define(["zdh/lib/ZipDownload", "sap/ui/thirdparty/jszip"], function (ZipDownload, JSZip) {
	"use strict";

	function fakeFetch(mStatus) {
		var aCalls = [];
		var fn = function (sUrl) {
			aCalls.push(sUrl);
			var n = mStatus[sUrl] || 200;
			return Promise.resolve({
				ok: n < 400,
				status: n,
				arrayBuffer: function () { return Promise.resolve(new TextEncoder().encode("içerik " + sUrl).buffer); }
			});
		};
		fn.calls = aCalls;
		return fn;
	}

	function items(n, nSize) {
		var a = [];
		for (var i = 0; i < n; i++) { a.push({ name: "belge-" + i + ".pdf", url: "/c/" + i, size: nSize || 1000 }); }
		return a;
	}

	QUnit.module("ZipDownload");

	QUnit.test("sınır aşımı: 51 öğe ya da 200 MB üstü reddedilir, fetch çağrılmaz", function (assert) {
		var fnFetch = fakeFetch({});
		var bSaved = false;
		var fnSave = function () { bSaved = true; };
		return ZipDownload.run({ items: items(51), maxCount: 50, maxBytes: 209715200, fileName: "x.zip", fetch: fnFetch,
			save: fnSave }).then(function () {
			assert.ok(false, "reddedilmeliydi");
		}, function (oError) {
			assert.equal(oError.reason, "count", "sayı sınırı");
			assert.equal(fnFetch.calls.length, 0);
			return ZipDownload.run({ items: items(2, 120000000), maxCount: 50, maxBytes: 209715200, fileName: "x.zip",
				fetch: fnFetch, save: fnSave });
		}).then(function () {
			assert.ok(false, "reddedilmeliydi");
		}, function (oError) {
			assert.equal(oError.reason, "size", "boyut sınırı");
			assert.equal(fnFetch.calls.length, 0);
			assert.notOk(bSaved, "dosya kaydedilmez");
		});
	});

	QUnit.test("okunamayan belge atlanır, ZIP'e HATALAR.txt eklenir", function (assert) {
		var fnFetch = fakeFetch({ "/c/1": 404 });
		var oSaved = null;
		return ZipDownload.run({ items: items(2), maxCount: 50, maxBytes: 209715200, fileName: "DocHub-2026-12-14.zip",
			fetch: fnFetch, save: function (oBlob, sName) { oSaved = { blob: oBlob, name: sName }; } }).then(function (oResult) {
			assert.deepEqual(oResult, { added: 1, failed: 1 });
			assert.equal(fnFetch.calls.length, 2);
			assert.equal(oSaved.name, "DocHub-2026-12-14.zip");
			return oSaved.blob.arrayBuffer();
		}).then(function (oBuf) {
			var oZip = new JSZip(oBuf);
			assert.ok(oZip.file("belge-0.pdf"), "okunan belge pakette");
			assert.notOk(oZip.file("belge-1.pdf"), "okunamayan belge yok");
			assert.ok(oZip.file("HATALAR.txt").asText().indexOf("belge-1.pdf") >= 0, "hata listesi");
		});
	});

	QUnit.test("aynı adlı belgeler ayrı dosya olur", function (assert) {
		var fnFetch = fakeFetch({});
		var oSaved = null;
		var a = [{ name: "a.pdf", url: "/c/a", size: 1 }, { name: "a.pdf", url: "/c/b", size: 1 }];
		return ZipDownload.run({ items: a, maxCount: 50, maxBytes: 1000, fileName: "z.zip", fetch: fnFetch,
			save: function (oBlob) { oSaved = oBlob; } }).then(function (oResult) {
			assert.deepEqual(oResult, { added: 2, failed: 0 });
			return oSaved.arrayBuffer();
		}).then(function (oBuf) {
			var oZip = new JSZip(oBuf);
			assert.ok(oZip.file("a.pdf") && oZip.file("a (2).pdf"));
			assert.notOk(oZip.file("HATALAR.txt"), "hata yoksa liste yok");
		});
	});
});
