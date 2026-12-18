/* global QUnit */
sap.ui.define(["zdh/lib/MarkupLayer", "sap/ui/core/Core"], function (MarkupLayer, Core) {
	"use strict";

	function host() {
		var oDiv = document.createElement("div");
		oDiv.style.cssText = "position:relative;width:400px;height:200px";
		document.getElementById("qunit-fixture").appendChild(oDiv);
		return oDiv;
	}
	function place(oLayer) {
		var oHost = host();
		oLayer.placeAt(oHost);
		// ui5lint-disable-next-line no-deprecated-api -- UI5 1.108'de nextUIUpdate yok
		Core.applyChanges();
		return oLayer.getDomRef().querySelector(".zdhMarkupSurface");
	}
	function pointer(oEl, sType, x, y) {
		var r = oEl.getBoundingClientRect();
		oEl.dispatchEvent(new PointerEvent(sType, { bubbles: true, clientX: r.left + x, clientY: r.top + y, pointerId: 1, button: 0 }));
	}
	function created(oLayer) {
		return new Promise(function (resolve) {
			oLayer.attachEventOnce("create", function (oEvt) { resolve(oEvt.getParameter("mark")); });
		});
	}

	QUnit.module("MarkupLayer", {
		afterEach: function () { this.oLayer.destroy(); }
	});

	QUnit.test("vurgu: sürükleme H ve oranlı dikdörtgen", function (assert) {
		this.oLayer = new MarkupLayer({ tool: "highlight", color: "#FFD400", page: 2 });
		var oSurf = place(this.oLayer), p = created(this.oLayer);
		pointer(oSurf, "pointerdown", 200, 100);
		pointer(oSurf, "pointermove", 120, 60);
		pointer(oSurf, "pointerup", 40, 20);
		return p.then(function (m) {
			assert.strictEqual(m.Kind, "H");
			assert.strictEqual(m.PageNo, 2);
			assert.strictEqual(m.Color, "#FFD400");
			var g = JSON.parse(m.Geom);
			assert.deepEqual([g.x, g.y, g.w, g.h].map(function (n) { return Math.round(n * 100) / 100; }), [0.1, 0.1, 0.4, 0.4]);
		});
	});

	QUnit.test("not: tıklama + metin girişi N", function (assert) {
		this.oLayer = new MarkupLayer({ tool: "note", color: "#E9730C" });
		var oSurf = place(this.oLayer), p = created(this.oLayer);
		pointer(oSurf, "pointerdown", 100, 50);
		pointer(oSurf, "pointerup", 100, 50);
		var oInput = this.oLayer.getDomRef().querySelector("textarea");
		assert.ok(oInput, "metin kutusu açıldı");
		oInput.value = "KDV tutarı kontrol edilsin";
		oInput.dispatchEvent(new KeyboardEvent("keydown", { key: "Enter", bubbles: true }));
		return p.then(function (m) {
			assert.strictEqual(m.Kind, "N");
			assert.strictEqual(m.Text, "KDV tutarı kontrol edilsin");
			assert.deepEqual(JSON.parse(m.Geom), { x: 0.25, y: 0.25 });
		});
	});

	QUnit.test("çizim: noktalar D", function (assert) {
		this.oLayer = new MarkupLayer({ tool: "draw", color: "#5D36FF" });
		var oSurf = place(this.oLayer), p = created(this.oLayer);
		pointer(oSurf, "pointerdown", 40, 40);
		pointer(oSurf, "pointermove", 120, 100);
		pointer(oSurf, "pointermove", 200, 40);
		pointer(oSurf, "pointerup", 280, 100);
		return p.then(function (m) {
			assert.strictEqual(m.Kind, "D");
			var g = JSON.parse(m.Geom);
			assert.ok(g.pts.length >= 2 && g.pts.length <= 500);
			assert.deepEqual(g.pts[0], [0.1, 0.2]);
		});
	});

	QUnit.test("damga: tıklama S ve damga kodu", function (assert) {
		this.oLayer = new MarkupLayer({ tool: "stamp", stamp: "SEEN", color: "#00A3A3" });
		var oSurf = place(this.oLayer), p = created(this.oLayer);
		pointer(oSurf, "pointerdown", 300, 20);
		pointer(oSurf, "pointerup", 300, 20);
		return p.then(function (m) {
			assert.strictEqual(m.Kind, "S");
			assert.strictEqual(m.Stamp, "SEEN");
			assert.deepEqual(JSON.parse(m.Geom), { x: 0.75, y: 0.1 });
		});
	});

	QUnit.test("işaretler çizilir; seçim ve silme olayları; editable=false iken araç çubuğu yok", function (assert) {
		var aMarks = [
			{ MarkId: "m1", PageNo: 1, Kind: "H", Geom: "{\"x\":0.1,\"y\":0.1,\"w\":0.2,\"h\":0.1}", Color: "#FFD400" },
			{ MarkId: "m2", PageNo: 1, Kind: "N", Geom: "{\"x\":0.5,\"y\":0.5}", Color: "#E9730C", Text: "not" },
			{ MarkId: "m3", PageNo: 2, Kind: "S", Geom: "{\"x\":0.5,\"y\":0.5}", Stamp: "SEEN", Color: "#00A3A3" }
		];
		this.oLayer = new MarkupLayer({ marks: aMarks, page: 1, editable: true, tool: "select" });
		place(this.oLayer);
		var oDom = this.oLayer.getDomRef();
		assert.ok(oDom.querySelector(".zdhMarkupBar"), "araç çubuğu var");
		assert.equal(oDom.querySelectorAll("[data-mark]").length, 2, "yalnız 1. sayfanın işaretleri");
		var sSelected, sRemoved;
		this.oLayer.attachSelect(function (e) { sSelected = e.getParameter("markId"); });
		this.oLayer.attachRemove(function (e) { sRemoved = e.getParameter("markId"); });
		oDom.querySelector("[data-mark='m2']").dispatchEvent(new MouseEvent("click", { bubbles: true }));
		assert.strictEqual(sSelected, "m2");
		oDom.querySelector("[data-mark='m2']").dispatchEvent(new KeyboardEvent("keydown", { key: "Delete", bubbles: true }));
		assert.strictEqual(sRemoved, "m2");
		this.oLayer.setEditable(false);
		// ui5lint-disable-next-line no-deprecated-api -- UI5 1.108'de nextUIUpdate yok
		Core.applyChanges();
		assert.notOk(this.oLayer.getDomRef().querySelector(".zdhMarkupBar"), "salt okunur: araç çubuğu yok");
	});
});
