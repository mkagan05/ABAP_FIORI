/* global QUnit */
sap.ui.define(["zdh/explorer/ext/controller/DocCollab"], function (DocCollab) {
	"use strict";

	var FOLDERS = [
		{ FolderId: "F4", ParentId: "F3" }, { FolderId: "F1", ParentId: "" },
		{ FolderId: "F3", ParentId: "F2" }, { FolderId: "F2", ParentId: "F1" }
	];
	var NAMES = { F1: "Sözleşmeler", F2: "Namuna Enerji (2000)", F3: "SZL-2026-0141", F4: "Faturalar" };
	var USERS = [{ Uname: "SIVANOV", Name: "Sergey Ivanov" }, { Uname: "MAYDIN", Name: "Murat Aydın" },
		{ Uname: "ARAKHIMOVA", Name: "Aziza Rakhimova" }];
	var FMT = {
		text: function (sKey, aArgs) { return sKey + (aArgs ? "(" + aArgs.join(",") + ")" : ""); },
		dateTime: function (o) { return o.toISOString().slice(0, 16); }
	};

	QUnit.module("DocCollab");

	QUnit.test("textFrom: anahtar ilk bulunduğu metin kaynağından gelir, hiçbirinde yoksa anahtarın kendisi", function (assert) {
		function bundle(m) {
			return { getText: function (k, a, bIgnore) { return m[k] !== undefined ? m[k] + (a ? a.join("") : "") : (bIgnore ? undefined : k); } };
		}
		var fn = DocCollab.textFrom([bundle({ secFlow: "Akış geçmişi" }), bundle({}), { getText: function (k) {
			return { tkDecA: "onayladı", tkEnded_C: "Tamamlandı" }[k] || k;
		} }]);
		assert.equal(fn("secFlow"), "Akış geçmişi", "uygulama metni");
		assert.equal(fn("tkDecA"), "onayladı", "kütüphane iletisi (zdh.lib messagebundle)");
		assert.equal(fn("tkEnded_C"), "Tamamlandı");
		assert.equal(fn("yok"), "yok", "hiçbir kaynakta yoksa anahtar");
	});

	QUnit.test("DocChips cabinet path", function (assert) {
		assert.equal(DocCollab.cabinetPath(FOLDERS, NAMES, "F4"), "Sözleşmeler / Namuna Enerji (2000) / SZL-2026-0141 / Faturalar");
		// Üst klasörleri okuma yetkisi yoksa yalnız klasörün adı.
		assert.equal(DocCollab.cabinetPath([], NAMES, "F4"), "Faturalar");
		assert.equal(DocCollab.cabinetPath([{ FolderId: "A", ParentId: "B" }, { FolderId: "B", ParentId: "A" }], { A: "a", B: "b" }, "A"),
			"b / a", "döngü sonsuz değil");
	});

	QUnit.test("comment mentions parse", function (assert) {
		assert.equal(DocCollab.mentions("@Sergey Ivanov tutar limitin üstünde", USERS), "SIVANOV");
		assert.equal(DocCollab.mentions("@maydin ve @Aziza Rakhimova bakar mısınız", USERS), "MAYDIN,ARAKHIMOVA");
		assert.equal(DocCollab.mentions("e-posta: a@b.uz, @Bilinmeyen Kişi", USERS), "");
		assert.equal(DocCollab.mentions("@Sergey Ivanov @SIVANOV", USERS), "SIVANOV", "tekrarsız");
	});

	QUnit.test("track rows (grouped opens)", function (assert) {
		var a = DocCollab.trackRows([
			{ EventNo: 2, EventAt: "2026-12-02T07:11:00Z", Kind: "OPEN", Uname: "", UserName: "", Detail: "legal@navoimetall.uz", OpenCount: 2 },
			{ EventNo: 1, EventAt: "2026-11-28T04:14:00Z", Kind: "UPLOAD", Uname: "ARAKHIMOVA", UserName: "Aziza Rakhimova", Detail: "v1 · Fiori", OpenCount: 0 },
			{ EventNo: 3, EventAt: "2026-12-02T09:00:00Z", Kind: "OPEN", Uname: "MAYDIN", UserName: "Murat Aydın", Detail: "", OpenCount: 1 },
			{ EventNo: 4, EventAt: "2026-12-02T10:00:00Z", Kind: "DECIDE", Uname: "MAYDIN", UserName: "Murat Aydın", Detail: "R · Birim müdürü onayı", OpenCount: 0 }
		], FMT);
		assert.deepEqual(a.map(function (r) { return r.title; }), ["trUPLOAD", "trOPENEXT", "trOPEN", "trDECIDE_R"]);
		assert.equal(a[1].text, "legal@navoimetall.uz · trTimes(2)");
		assert.equal(a[0].text, "Aziza Rakhimova · v1 · Fiori");
		assert.equal(a[2].text, "Murat Aydın");
		assert.equal(a[0].time, "2026-11-28T04:14");
		assert.equal(a[3].state, "bad");
		assert.equal(a[3].text, "Murat Aydın · Birim müdürü onayı", "karar kodu başlıkta, metinde değil");
		assert.equal(a[1].icon, "sap-icon://show");
	});
});
