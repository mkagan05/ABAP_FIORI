/* global QUnit */
// Belge sayfasından tek kayıt ekleme: sunucu hatası reddedilir, favoride oturum kullanıcısı anahtara yazılır.
sap.ui.define(["zdh/explorer/ext/controller/CollabPost"], function (CollabPost) {
	"use strict";
	var COLLAB = "/sap/opu/odata4/sap/zui_dh_collab_o4/srvd/sap/zui_dh_collab/0001/";
	var D2 = "00000000-0000-0000-0000-0000000000d2";

	function http(mGet, fnPost) {
		var a = [];
		return {
			calls: a,
			get: function (sPath) {
				a.push(["GET", sPath]);
				return mGet instanceof Error ? Promise.reject(mGet) : Promise.resolve(mGet);
			},
			post: function (sPath, oBody) {
				a.push(["POST", sPath, oBody]);
				return fnPost ? fnPost(sPath, oBody) : Promise.resolve({});
			}
		};
	}

	QUnit.module("Belge sayfası kayıt ekleme");

	QUnit.test("favori: oturum kullanıcısı okunur, anahtarla birlikte gönderilir", function (assert) {
		var oMain = http({ value: [{ Uname: "TESTUSER", Lang: "tr" }] }), oCollab = http();
		return CollabPost.favorite(oMain, oCollab, D2).then(function () {
			assert.deepEqual(oMain.calls, [["GET", "UserLang?$top=1"]]);
			assert.deepEqual(oCollab.calls, [["POST", "Favorite", { Uname: "TESTUSER", DocId: D2 }]]);
		});
	});

	QUnit.test("favori: kullanıcı okunamazsa kayıt gönderilmez, reddedilir", function (assert) {
		var oMain = http({ value: [] }), oCollab = http();
		return CollabPost.favorite(oMain, oCollab, D2).then(function () {
			assert.ok(false, "ret bekleniyordu");
		}, function (oError) {
			assert.ok(oError instanceof Error);
			assert.deepEqual(oCollab.calls, []);
		});
	});

	QUnit.test("kayıt: sunucu iletisi çağırana ulaşır", function (assert) {
		var oCollab = http(null, function () { return Promise.reject(new Error("Etiket en çok 20 karakter")); });
		return CollabPost.create(oCollab, "Tag", { DocId: D2, Tag: "x" }).then(function () {
			assert.ok(false, "ret bekleniyordu");
		}, function (oError) {
			assert.equal(oError.message, "Etiket en çok 20 karakter");
			assert.deepEqual(oCollab.calls, [["POST", "Tag", { DocId: D2, Tag: "x" }]]);
		});
	});

	QUnit.test("sahte servis: kullanıcısız favori 040 ile reddedilir, kullanıcıyla eklenir", function (assert) {
		var oHttp = CollabPost.http(COLLAB);
		return oHttp.post("Favorite", { DocId: D2 }).then(function () {
			assert.ok(false, "040 bekleniyordu");
		}, function (oError) {
			assert.ok(oError.message, "ileti var");
			return oHttp.post("Favorite", { Uname: "TESTUSER", DocId: D2 });
		}).then(function (o) {
			assert.equal(o.Uname, "TESTUSER");
			return oHttp.del("Favorite(Uname='TESTUSER',DocId=" + D2 + ")");
		});
	});
});
