/* global QUnit */
sap.ui.define([
	"zdh/lib/Timeline",
	"zdh/lib/TimelineItem",
	"sap/ui/core/Core"
], function (Timeline, TimelineItem, Core) {
	"use strict";

	function place(oCtl) {
		oCtl.placeAt("qunit-fixture");
		// UI5 1.108'de nextUIUpdate yok; eşzamanlı çizim için tek yol.
		// ui5lint-disable-next-line no-deprecated-api
		Core.applyChanges();
		return oCtl.getDomRef();
	}

	QUnit.module("Timeline", {
		afterEach: function () { if (this.oTl) { this.oTl.destroy(); } }
	});

	QUnit.test("Timeline renders states", function (assert) {
		this.oTl = new Timeline({ items: [
			new TimelineItem({ title: "Belge yüklendi", text: "Aziza Rakhimova · 09:14", state: "done" }),
			new TimelineItem({ title: "Müdür + finans direktörü", text: "Sergey Ivanov bekleniyor", state: "current" }),
			new TimelineItem({ title: "Reddedildi", state: "bad" }),
			new TimelineItem({ title: "Arşivlendi", state: "todo" })
		] });
		var oDom = place(this.oTl);
		var aSteps = oDom.querySelectorAll(".zdhTlStep");
		assert.equal(aSteps.length, 4);
		assert.ok(aSteps[0].classList.contains("zdhTlDone"));
		assert.ok(aSteps[1].classList.contains("zdhTlCurrent"));
		assert.ok(aSteps[2].classList.contains("zdhTlBad"));
		assert.ok(aSteps[3].classList.contains("zdhTlTodo"));
		assert.equal(aSteps[1].querySelector(".zdhTlTitle").textContent, "Müdür + finans direktörü");
		assert.equal(aSteps[1].querySelector(".zdhTlText").textContent, "Sergey Ivanov bekleniyor");
		assert.notOk(aSteps[2].querySelector(".zdhTlText"), "boş metin çizilmez");
		assert.equal(oDom.querySelectorAll(".zdhTlLine").length, 3, "son adımda çizgi yok");
		assert.equal(oDom.getAttribute("role"), "list");
		assert.equal(aSteps[1].getAttribute("aria-current"), "step");
	});

	QUnit.test("bilinmeyen durum done sayılır, boş liste çizilir", function (assert) {
		this.oTl = new Timeline({ items: [new TimelineItem({ title: "x", state: "??" })] });
		assert.ok(place(this.oTl).querySelector(".zdhTlStep").classList.contains("zdhTlDone"));
		this.oTl.destroy();
		this.oTl = new Timeline();
		assert.equal(place(this.oTl).querySelectorAll(".zdhTlStep").length, 0);
	});
});
