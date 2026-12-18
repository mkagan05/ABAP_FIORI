/* global QUnit */
sap.ui.define(["zdh/main/screens/system/Trash.controller", "zdh/main/screens/quality/Qdocs.controller"], function (Trash, Qdocs) {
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
	QUnit.test("dağıtım ekle/sil kontrollü dokümanı yeniden okur (ebeveyn ETag'i değişir)", function (assert) {
		var aRefresh = [], aSelect = [];
		var mState = { "/distForm": { Kind: "K", Who: "22155", AckReq: true } };
		var oFake = {
			_oState: { getProperty: function (k) { return mState[k]; }, setProperty: function () {} },
			_sel: function () { return { QdocId: "Q1" }; },
			_text: function (k) { return k; },
			_fail: function (e) { throw e; },
			_refresh: function (s) { aRefresh.push(s); return Promise.resolve(); },
			_select: function (s) { aSelect.push(s); return Promise.resolve(); },
			_http: function () {
				return { post: function () { return Promise.resolve({}); }, del: function () { return Promise.resolve(); } };
			}
		};
		var oDialog = { close: function () {} };
		var oEvt = { getSource: function () { return { getParent: function () { return oDialog; } }; } };
		var oDelEvt = { getSource: function () {
			return { getBindingContext: function () { return { getObject: function () { return { QdocId: "Q1", DistId: "D1" }; } }; } };
		} };
		var done = assert.async();
		Promise.all([Qdocs.prototype.onDistOk.call(oFake, oEvt), Qdocs.prototype.onDistDel.call(oFake, oDelEvt)]).then(function () {
			assert.deepEqual(aRefresh, ["Q1", "Q1"], "_refresh: " + JSON.stringify(aRefresh) + " _select: " + JSON.stringify(aSelect));
			done();
		});
	});
});
