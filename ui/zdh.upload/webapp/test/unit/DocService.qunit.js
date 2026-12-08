sap.ui.define(["zdh/upload/model/DocService"], function (DocService) {
	"use strict";

	var URL = "/sap/opu/odata4/x/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001";

	function fakeFetch(aResponses) {
		var aCalls = [];
		var fn = function (sUrl, oInit) {
			aCalls.push({ url: sUrl, init: oInit || {} });
			var o = aResponses.shift();
			return Promise.resolve({
				ok: o.status < 400,
				status: o.status,
				headers: { get: function (s) { return (o.headers || {})[s.toLowerCase()] || null; } },
				json: function () { return Promise.resolve(o.body); }
			});
		};
		fn.calls = aCalls;
		return fn;
	}

	QUnit.module("DocService");

	QUnit.test("sha256 and base64 of file bytes", function (assert) {
		var oBlob = new Blob(["abc"]);
		return Promise.all([DocService.sha256(oBlob), DocService.base64(oBlob)]).then(function (a) {
			assert.strictEqual(a[0], "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "SHA-256 hex");
			assert.strictEqual(a[1], "YWJj", "base64");
		});
	});

	QUnit.test("checkDuplicate calls the static function with aliases", function (assert) {
		var fnFetch = fakeFetch([{ status: 200, body: { value: [{ Kind: "H", Visible: false, DocId: "", Title: "" }] } }]);
		var oService = new DocService(URL, fnFetch);
		return oService.checkDuplicate("INVOICE", "ab12", '[{"field":"V","value":"it\'s"}]').then(function (aHits) {
			assert.deepEqual(aHits, [{ Kind: "H", Visible: false, DocId: "", Title: "" }]);
			var sUrl = fnFetch.calls[0].url;
			assert.ok(sUrl.indexOf(URL + "Document/" + NS + ".checkDuplicate(DocType=@d,Sha256=@s,IndexJson=@i)?") === 0, sUrl);
			assert.ok(sUrl.indexOf("@d=" + encodeURIComponent("'INVOICE'")) > 0, "tür");
			assert.ok(sUrl.indexOf("@i=" + encodeURIComponent("'[{\"field\":\"V\",\"value\":\"it''s\"}]'")) > 0, "tek tırnak ikilenir");
		});
	});

	QUnit.test("createDocument fetches a CSRF token once and posts the deep payload", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 201, body: { DocId: "D1" } },
			{ status: 201, body: { DocId: "D2" } }
		]);
		var oService = new DocService(URL, fnFetch);
		var oPayload = { Doctype: "INVOICE", Title: "t", _Versions: [], _Index: [], _Folders: [] };
		return oService.createDocument(oPayload).then(function (oDoc) {
			assert.strictEqual(oDoc.DocId, "D1");
			return oService.createDocument(oPayload);
		}).then(function () {
			assert.strictEqual(fnFetch.calls.length, 3, "belirteç bir kez");
			assert.strictEqual(fnFetch.calls[0].init.headers["X-CSRF-Token"], "Fetch");
			assert.strictEqual(fnFetch.calls[1].url, URL + "Document");
			assert.strictEqual(fnFetch.calls[1].init.method, "POST");
			assert.strictEqual(fnFetch.calls[1].init.headers["X-CSRF-Token"], "T1");
			assert.deepEqual(JSON.parse(fnFetch.calls[1].init.body), oPayload);
		});
	});

	QUnit.test("server error message is passed on", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 400, body: { error: { code: "ZDH/010", message: "Index VENDOR is mandatory" } } }
		]);
		return new DocService(URL, fnFetch).createDocument({}).then(function () {
			assert.ok(false, "reddedilmeliydi");
		}, function (oError) {
			assert.strictEqual(oError.message, "Index VENDOR is mandatory");
		});
	});

	QUnit.test("expired CSRF token is refetched once", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 403, headers: { "x-csrf-token": "Required" }, body: {} },
			{ status: 200, headers: { "x-csrf-token": "T2" }, body: {} },
			{ status: 201, body: { DocId: "D1" } }
		]);
		return new DocService(URL, fnFetch).createDocument({}).then(function (oDoc) {
			assert.strictEqual(oDoc.DocId, "D1");
			assert.strictEqual(fnFetch.calls[3].init.headers["X-CSRF-Token"], "T2");
		});
	});
});
