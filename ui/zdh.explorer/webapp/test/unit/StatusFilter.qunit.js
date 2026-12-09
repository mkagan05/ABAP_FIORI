/* global QUnit */
sap.ui.define(["zdh/explorer/ext/controller/StatusFilter"], function (StatusFilter) {
	"use strict";

	function fakeBar() {
		var o = {
			log: [],
			setConditions: function (oFilter) {
				o.log.push("set " + JSON.stringify(oFilter));
				return Promise.resolve();
			},
			search: function () {
				o.log.push("search");
			}
		};
		return o;
	}

	QUnit.module("StatusFilter");

	QUnit.test("çöp kutusu: varsayılan Status = A kaldırılır, Status = T uygulanır, arama tetiklenir", function (assert) {
		var oBar = fakeBar();
		return StatusFilter.apply(oBar, "T", "", "A").then(function () {
			assert.deepEqual(oBar.log, [
				"set " + JSON.stringify({ Status: [
					{ operator: "EQ", values: ["A"], filtered: false },
					{ operator: "EQ", values: ["T"] }
				] }),
				"search"
			]);
		});
	});

	QUnit.test("çöp kutusundan çıkınca varsayılan Status = A geri gelir", function (assert) {
		var oBar = fakeBar();
		return StatusFilter.apply(oBar, "", "T", "A").then(function () {
			assert.deepEqual(oBar.log, [
				"set " + JSON.stringify({ Status: [
					{ operator: "EQ", values: ["T"], filtered: false },
					{ operator: "EQ", values: ["A"] }
				] }),
				"search"
			]);
		});
	});

	QUnit.test("varsayılan yoksa yalnız istenen durum eklenir / kaldırılır", function (assert) {
		var oBar = fakeBar();
		return StatusFilter.apply(oBar, "T", "", "").then(function () {
			return StatusFilter.apply(oBar, "", "T", "");
		}).then(function () {
			assert.deepEqual(oBar.log, [
				"set " + JSON.stringify({ Status: [{ operator: "EQ", values: ["T"] }] }),
				"search",
				"set " + JSON.stringify({ Status: [{ operator: "EQ", values: ["T"], filtered: false }] }),
				"search"
			]);
		});
	});

	QUnit.test("durum değişmiyorsa kullanıcının süzgeçlerine dokunulmaz", function (assert) {
		var oBar = fakeBar();
		return StatusFilter.apply(oBar, "", "", "A").then(function () {
			return StatusFilter.apply(oBar, "T", "T", "A");
		}).then(function () {
			assert.deepEqual(oBar.log, []);
		});
	});

	QUnit.test("genel arama metni filtre çubuğunun arama alanına yazılır ve arama tetiklenir", function (assert) {
		var oBar = fakeBar();
		return StatusFilter.search(oBar, "F-26050").then(function () {
			assert.deepEqual(oBar.log, [
				"set " + JSON.stringify({ $search: [{ operator: "Contains", values: ["F-26050"] }] }),
				"search"
			]);
		});
	});

	QUnit.test("boş arama metni hiçbir şey yapmaz", function (assert) {
		var oBar = fakeBar();
		return StatusFilter.search(oBar, "").then(function () {
			assert.deepEqual(oBar.log, []);
		});
	});
});
