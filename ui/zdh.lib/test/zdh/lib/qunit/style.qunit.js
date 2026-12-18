/* global QUnit */
sap.ui.define(["sap/ui/core/Core"], function (Core) {
	"use strict";

	function probe(sClass) {
		var oDiv = document.createElement("div");
		oDiv.className = sClass;
		oDiv.textContent = "x";
		document.getElementById("qunit-fixture").appendChild(oDiv);
		return getComputedStyle(oDiv);
	}

	QUnit.module("MAKİ stili (sap_horizon)", {
		before: function () {
			// ui5lint-disable-next-line no-deprecated-api -- hedef sürüm 1.108
			return Core.loadLibrary("zdh.lib", { async: true });
		}
	});

	QUnit.test("zdhPill renk varyantları prototip paletinden", function (assert) {
		assert.strictEqual(probe("zdhPill zdhPill--good").backgroundColor, "rgb(245, 250, 229)");
		assert.strictEqual(probe("zdhPill zdhPill--good").color, "rgb(37, 111, 58)");
		assert.strictEqual(probe("zdhPill zdhPill--bad").color, "rgb(170, 8, 8)");
		assert.strictEqual(probe("zdhPill zdhPill--warn").color, "rgb(169, 62, 0)");
		assert.strictEqual(probe("zdhPill zdhPill--info").color, "rgb(0, 64, 176)");
		assert.strictEqual(probe("zdhPill zdhPill--neutral").backgroundColor, "rgb(239, 241, 242)");
		assert.strictEqual(probe("zdhPill zdhPill--violet").color, "rgb(93, 54, 255)");
	});

	QUnit.test("zdhCard, zdhChip, zdhKpi tanımlı", function (assert) {
		assert.strictEqual(probe("zdhCard").borderTopLeftRadius, "14px");
		assert.strictEqual(probe("zdhChip").borderTopLeftRadius, "12px");
		assert.strictEqual(probe("zdhKpi").display, "flex");
	});
});
