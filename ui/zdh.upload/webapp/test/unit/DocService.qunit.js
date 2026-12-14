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

	QUnit.test("createDocument: belirteç bir kez alınır, createWithFile eylemi çağrılır", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 201, body: { DocId: "D1" } },
			{ status: 201, body: { DocId: "D2" } }
		]);
		var oService = new DocService(URL, fnFetch);
		var oPayload = { Doctype: "INVOICE", Title: "t", FileName: "a.pdf", Content: "YWJj", IndexJson: "[]" };
		return oService.createDocument(oPayload).then(function (oDoc) {
			assert.strictEqual(oDoc.DocId, "D1");
			return oService.createDocument(oPayload);
		}).then(function () {
			assert.strictEqual(fnFetch.calls.length, 3, "belirteç bir kez");
			assert.strictEqual(fnFetch.calls[0].init.headers["X-CSRF-Token"], "Fetch");
			assert.strictEqual(fnFetch.calls[1].url, URL + "Document/" + NS + ".createWithFile");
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

	QUnit.test("fillFromSap DocType statik fonksiyonunu takma adlarla çağırır", function (assert) {
		var fnFetch = fakeFetch([{ status: 200, body: { value: [{ Fieldname: "BUKRS", ValueC: "2000" }] } }]);
		var oService = new DocService(URL, fnFetch);
		return oService.fillFromSap("ZFI_INV", "2000 5100014756 2026").then(function (a) {
			assert.deepEqual(a, [{ Fieldname: "BUKRS", ValueC: "2000" }]);
			var sUrl = fnFetch.calls[0].url;
			assert.ok(sUrl.indexOf(URL + "DocType/" + NS + ".fillFromSap(Doctype=@d,ObjKey=@k)?") === 0, sUrl);
			assert.ok(sUrl.indexOf("@k=" + encodeURIComponent("'2000 5100014756 2026'")) > 0, "anahtar");
		});
	});

	QUnit.test("startFlow akış servisine gönderir", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 204, body: {} }
		]);
		var oService = new DocService(URL, fnFetch, "/wf/0001/");
		return oService.startFlow("D1", "WF01").then(function () {
			var oPost = fnFetch.calls[fnFetch.calls.length - 1];
			assert.strictEqual(oPost.url, "/wf/0001/FlowInstance/com.sap.gateway.srvd.zui_dh_wf.v0001.startFlow");
			assert.deepEqual(JSON.parse(oPost.init.body), { DocId: "D1", FlowId: "WF01" });
		});
	});

	QUnit.test("flowNames etkin sürümün adını, yoksa ilk sürümünkini verir", function (assert) {
		var fnFetch = fakeFetch([{ status: 200, body: { value: [
			{ FlowId: "WF01", Ver: 1, Name: "Eski", Status: "R" },
			{ FlowId: "WF01", Ver: 2, Name: "Fatura onayı", Status: "A" },
			{ FlowId: "WF02", Ver: 1, Name: "Taslak akış", Status: "D" }] } }]);
		var oService = new DocService(URL, fnFetch, "/wf/0001/");
		return oService.flowNames().then(function (m) {
			assert.deepEqual(m, { WF01: "Fatura onayı", WF02: "Taslak akış" });
			assert.ok(fnFetch.calls[0].url.indexOf("/wf/0001/Flow?") === 0, fnFetch.calls[0].url);
		});
	});

	QUnit.test("mailInbox yeni postaları yeniden eskiye okur", function (assert) {
		var fnFetch = fakeFetch([{ status: 200, body: { value: [{ MailId: "M1", Subject: "Fatura" }] } }]);
		return new DocService(URL, fnFetch).mailInbox().then(function (a) {
			assert.deepEqual(a, [{ MailId: "M1", Subject: "Fatura" }]);
			var sUrl = decodeURIComponent(fnFetch.calls[0].url);
			assert.ok(sUrl.indexOf(URL + "MailInbox?") === 0, sUrl);
			assert.ok(sUrl.indexOf("$filter=Status eq 'N'") > 0, "yalnız yeni");
			assert.ok(sUrl.indexOf("$orderby=ReceivedAt desc") > 0, "sıra");
			assert.ok(sUrl.indexOf("$select=") > 0 && sUrl.indexOf("Content") < 0, "içerik okunmaz");
		});
	});

	QUnit.test("mailAttachments postanın eklerini dosyaya çevirir", function (assert) {
		var fnFetch = fakeFetch([{ status: 200, body: { value: [
			{ AttNo: 1, FileName: "f.pdf", Mime: "application/pdf", Content: "YWJj" }] } }]);
		return new DocService(URL, fnFetch).mailAttachments("11111111-2222-3333-4444-555555555555").then(function (a) {
			assert.strictEqual(a.length, 1);
			assert.strictEqual(a[0].name, "f.pdf");
			assert.strictEqual(a[0].type, "application/pdf");
			assert.strictEqual(a[0].size, 3, "abc");
			assert.ok(fnFetch.calls[0].url.indexOf(URL + "MailInbox(11111111-2222-3333-4444-555555555555)/_Attachments?") === 0,
				fnFetch.calls[0].url);
		});
	});

	QUnit.test("markImported belge kimliklerini virgülle gönderir", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 200, body: { MailId: "M1", Status: "I" } }
		]);
		return new DocService(URL, fnFetch).markImported("M1", ["D1", "D2"]).then(function () {
			var oPost = fnFetch.calls[1];
			assert.strictEqual(oPost.url, URL + "MailInbox(M1)/" + NS + ".markImported");
			assert.strictEqual(oPost.init.method, "POST");
			assert.deepEqual(JSON.parse(oPost.init.body), { DocIds: "D1,D2" });
		});
	});

	QUnit.test("discardMail discard eylemini çağırır", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 200, body: { MailId: "M1", Status: "X" } }
		]);
		return new DocService(URL, fnFetch).discardMail("M1").then(function () {
			assert.strictEqual(fnFetch.calls[1].url, URL + "MailInbox(M1)/" + NS + ".discard");
			assert.deepEqual(JSON.parse(fnFetch.calls[1].init.body), {});
		});
	});

	QUnit.test("mailStatus postanın güncel durumunu okur", function (assert) {
		var fnFetch = fakeFetch([{ status: 200, body: { MailId: "M1", Status: "X" } }]);
		return new DocService(URL, fnFetch).mailStatus("M1").then(function (s) {
			assert.strictEqual(s, "X");
			assert.strictEqual(fnFetch.calls[0].url, URL + "MailInbox(M1)?$select=Status");
		});
	});

	QUnit.test("mailStatus okunamayan postada boş döner", function (assert) {
		var fnFetch = fakeFetch([{ status: 404, body: { error: { code: "x", message: "not found" } } }]);
		return new DocService(URL, fnFetch).mailStatus("M1").then(function (s) {
			assert.strictEqual(s, "");
		});
	});
});
