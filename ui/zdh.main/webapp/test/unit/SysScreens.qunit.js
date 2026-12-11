/* global QUnit */
sap.ui.define(["zdh/main/screens/system/Trash.controller"], function (Trash) {
	"use strict";

	QUnit.module("Sistem ekranları istekleri");

	QUnit.test("çöp kutusu eylemleri If-Match * gönderir (ZR_DH_Document etag master)", function (assert) {
		var aCalls = [];
		var oFake = {
			NS: "com.sap.gateway.srvd.zui_dh_main.v0001.",
			_entity: function (s, m) { return s + "(" + m.DocId + ")"; },
			_http: function () {
				return { post: function (sPath, oBody, sETag) { aCalls.push([sPath, sETag]); return Promise.resolve({}); } };
			}
		};
		["restore", "purge", "requestPurge"].forEach(function (s) {
			Trash.prototype._docAction.call(oFake, "D1", s);
		});
		assert.deepEqual(aCalls.map(function (c) { return c[1]; }), ["*", "*", "*"], JSON.stringify(aCalls));
	});
});
