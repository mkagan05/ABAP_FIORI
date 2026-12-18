/* global QUnit */
sap.ui.define(["zdh/lib/ODataHttp"], function (ODataHttp) {
	"use strict";

	var URL = "/sap/opu/odata4/x/0001/";

	function fakeFetch(aResponses) {
		var aCalls = [];
		var fn = function (sUrl, oInit) {
			aCalls.push({ url: sUrl, init: oInit || {} });
			var o = aResponses.shift();
			return Promise.resolve({
				ok: o.status < 400,
				status: o.status,
				headers: { get: function (s) { return (o.headers || {})[s.toLowerCase()] || null; } },
				json: function () { return o.body === undefined ? Promise.reject(new Error("no body")) : Promise.resolve(o.body); }
			});
		};
		fn.calls = aCalls;
		return fn;
	}

	QUnit.module("ODataHttp");

	QUnit.test("token fetched once for writes, not for reads", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, body: { value: [1] } },
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 201, body: { id: 1 } },
			{ status: 204 },
			{ status: 200, body: { id: 2 } }
		]);
		var oHttp = new ODataHttp(URL, fnFetch);
		return oHttp.get("Folder?$top=1").then(function (o) {
			assert.deepEqual(o, { value: [1] });
			return oHttp.post("Folder", { a: 1 });
		}).then(function (o) {
			assert.deepEqual(o, { id: 1 });
			return oHttp.del("Folder(X)");
		}).then(function (o) {
			assert.deepEqual(o, {}, "204 boş gövde");
			return oHttp.patch("Folder(X)", { b: 2 });
		}).then(function () {
			var c = fnFetch.calls;
			assert.strictEqual(c.length, 5);
			assert.strictEqual(c[0].init.method, "GET");
			assert.notOk(c[0].init.headers["X-CSRF-Token"], "okumada belirteç yok");
			assert.strictEqual(c[1].init.headers["X-CSRF-Token"], "Fetch");
			assert.strictEqual(c[2].url, URL + "Folder");
			assert.strictEqual(c[2].init.headers["X-CSRF-Token"], "T1");
			assert.strictEqual(c[2].init.body, '{"a":1}');
			assert.strictEqual(c[3].init.method, "DELETE");
			assert.strictEqual(c[3].init.headers["If-Match"], "*");
			assert.strictEqual(c[4].init.method, "PATCH");
			assert.strictEqual(c[4].init.headers["X-CSRF-Token"], "T1", "belirteç yeniden kullanılır");
		});
	});

	QUnit.test("ETag goes to If-Match; POST only when given (C10)", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 200, body: {} },
			{ status: 204 },
			{ status: 200, body: {} },
			{ status: 201, body: {} }
		]);
		var oHttp = new ODataHttp(URL, fnFetch);
		return oHttp.patch("Registry(X)", { a: 1 }, "W/\"1\"").then(function () {
			return oHttp.del("Registry(X)", "W/\"2\"");
		}).then(function () {
			return oHttp.post("Registry(X)/ns.register", {}, "W/\"3\"");
		}).then(function () {
			return oHttp.post("Registry", {});
		}).then(function () {
			var c = fnFetch.calls;
			assert.strictEqual(c[1].init.headers["If-Match"], "W/\"1\"");
			assert.strictEqual(c[2].init.headers["If-Match"], "W/\"2\"");
			assert.strictEqual(c[3].init.headers["If-Match"], "W/\"3\"");
			assert.notOk("If-Match" in c[4].init.headers, "oluşturmada If-Match yok");
			assert.strictEqual(ODataHttp.etag({ "@odata.etag": "W/\"4\"" }), "W/\"4\"");
			assert.strictEqual(ODataHttp.etag({}), "*", "ETag'siz satır");
		});
	});

	QUnit.test("error carries server message, code and status", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 400, body: { error: { code: "ZDH/041", message: "Folder is not empty" } } }
		]);
		return new ODataHttp(URL, fnFetch).del("Folder(X)").then(function () {
			assert.ok(false);
		}, function (oError) {
			assert.strictEqual(oError.message, "Folder is not empty");
			assert.strictEqual(oError.code, "ZDH/041");
			assert.strictEqual(oError.status, 400);
		});
	});

	QUnit.test("expired token is refetched once", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 403, headers: { "x-csrf-token": "Required" }, body: {} },
			{ status: 200, headers: { "x-csrf-token": "T2" }, body: {} },
			{ status: 201, body: { ok: true } }
		]);
		return new ODataHttp(URL, fnFetch).post("Folder", {}).then(function (o) {
			assert.deepEqual(o, { ok: true });
			assert.strictEqual(fnFetch.calls[3].init.headers["X-CSRF-Token"], "T2");
		});
	});

	QUnit.test("başarısız token isteği saklanmaz: sonraki yazma yeniden dener", function (assert) {
		var iCall = 0, aUrls = [];
		var fnFetch = function (sUrl, oInit) {
			iCall++;
			aUrls.push((oInit && oInit.method) + " " + sUrl);
			if (iCall === 1) {
				return Promise.reject(new Error("ağ koptu"));
			}
			var o = iCall === 2 ? { status: 200, headers: { "x-csrf-token": "T2" }, body: {} } : { status: 201, body: { id: 7 } };
			return Promise.resolve({
				ok: true, status: o.status,
				headers: { get: function (s) { return (o.headers || {})[s.toLowerCase()] || null; } },
				json: function () { return Promise.resolve(o.body); }
			});
		};
		var oHttp = new ODataHttp(URL, fnFetch);
		return oHttp.post("Doc", { a: 1 }).then(function () {
			assert.ok(false, "ilk yazma reddedilmeliydi");
		}, function (oError) {
			assert.equal(oError.message, "ağ koptu");
			return oHttp.post("Doc", { a: 1 });
		}).then(function (o) {
			assert.deepEqual(o, { id: 7 });
			assert.deepEqual(aUrls, ["GET " + URL, "GET " + URL, "POST " + URL + "Doc"]);
		});
	});

	QUnit.test("base64 encodes file bytes", function (assert) {
		var oBlob = new Blob([new Uint8Array([0x25, 0x50, 0x44, 0x46, 0x00, 0xff])]);
		return ODataHttp.base64(oBlob).then(function (s) {
			assert.strictEqual(s, "JVBERgD/");
		});
	});

	QUnit.test("string literal escapes quotes", function (assert) {
		assert.strictEqual(ODataHttp.literal("it's"), encodeURIComponent("'it''s'"));
	});

	var MAIN = "/sap/opu/odata4/sap/zui_dh_main_o4/srvd/sap/zui_dh_main/0001/";
	var NS = "com.sap.gateway.srvd.zui_dh_main.v0001.";
	var ROLE = "Role(RoleId=1,IsActiveEntity=true)";
	var DRAFT = "Role(RoleId=1,IsActiveEntity=false)";

	QUnit.test("draftSave Edit → değişiklik → Activate sırasıyla çağırır", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 200, body: { RoleId: 1, IsActiveEntity: false } },
			{ status: 201, body: {} },
			{ status: 200, body: { RoleId: 1, IsActiveEntity: true, Code: "R01" } }
		]);
		var oHttp = new ODataHttp(MAIN, fnFetch);
		return oHttp.draftSave(ROLE, function (sDraft) {
			assert.strictEqual(sDraft, DRAFT, "taslak yolu");
			return oHttp.post(sDraft + "/_RolePerm", { Doctype: "ZFI_INV", Action: "RD" });
		}).then(function (oActive) {
			var c = fnFetch.calls;
			assert.strictEqual(oActive.Code, "R01");
			assert.strictEqual(c[1].url, MAIN + ROLE + "/" + NS + "Edit");
			assert.strictEqual(c[1].init.body, '{"PreserveChanges":true}');
			assert.strictEqual(c[2].url, MAIN + DRAFT + "/_RolePerm");
			assert.strictEqual(c[3].url, MAIN + DRAFT + "/" + NS + "Activate");
			assert.strictEqual(c.length, 4);
		});
	});

	QUnit.test("draftSave hata verince Discard çağırır", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 200, body: { RoleId: 1, IsActiveEntity: false } },
			{ status: 400, body: { error: { code: "ZDH/154", message: "Birim zorunlu" } } },
			{ status: 204 }
		]);
		var oHttp = new ODataHttp(MAIN, fnFetch);
		return oHttp.draftSave(ROLE, function (sDraft) {
			return oHttp.post(sDraft + "/" + NS + "Activate", {});
		}).then(function () {
			assert.ok(false, "reddedilmeli");
		}, function (oError) {
			var c = fnFetch.calls;
			assert.strictEqual(oError.code, "ZDH/154", "asıl hata korunur");
			assert.strictEqual(c[3].init.method, "POST", "taslak kökü silinmez, Discard eylemiyle atılır");
			assert.strictEqual(c[3].url, MAIN + DRAFT + "/" + NS + "Discard");
		});
	});
	QUnit.test("kalmış taslak: Edit reddedilirse eski taslak atılır ve Edit bir kez daha denenir", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 409, body: { error: { code: "SAP/DRAFT", message: "Taslak zaten mevcut" } } },
			{ status: 200, body: { RoleId: 1, IsActiveEntity: false } },
			{ status: 204 },
			{ status: 200, body: { RoleId: 1, IsActiveEntity: false } },
			{ status: 200, body: { RoleId: 1, IsActiveEntity: true } }
		]);
		var oHttp = new ODataHttp(MAIN, fnFetch);
		return oHttp.draftSave(ROLE, function () { return null; }).then(function () {
			var c = fnFetch.calls;
			assert.strictEqual(c[2].url, MAIN + DRAFT, "taslak var mı okunur");
			assert.strictEqual(c[2].init.method, "GET", "okuma");
			assert.strictEqual(c[3].init.method, "POST", "taslak kökü silinmez, Discard eylemiyle atılır");
			assert.strictEqual(c[3].url, MAIN + DRAFT + "/" + NS + "Discard");
			assert.strictEqual(c[4].url, MAIN + ROLE + "/" + NS + "Edit", "Edit yeniden");
			assert.strictEqual(c[5].url, MAIN + DRAFT + "/" + NS + "Activate");
		});
	});

	QUnit.test("Edit reddedilir ve taslak yoksa asıl hata kalır", function (assert) {
		var fnFetch = fakeFetch([
			{ status: 200, headers: { "x-csrf-token": "T1" }, body: {} },
			{ status: 403, body: { error: { code: "ZDH/040", message: "Yetkiniz yok" } } },
			{ status: 404, body: { error: { code: "NF", message: "yok" } } }
		]);
		var oHttp = new ODataHttp(MAIN, fnFetch);
		return oHttp.draftSave(ROLE, function () { return null; }).then(function () {
			assert.ok(false, "reddedilmeli");
		}, function (oError) {
			assert.strictEqual(oError.code, "ZDH/040");
			assert.strictEqual(fnFetch.calls.length, 3, "silme ya da yeniden deneme yok");
		});
	});
});
