/* global QUnit */
sap.ui.define(["zdh/lib/pill"], function (pill) {
	"use strict";

	QUnit.module("pill.state");

	QUnit.test("prototip renk eşlemesi kodlara göre", function (assert) {
		assert.strictEqual(pill.state("signed"), "Success");
		assert.strictEqual(pill.state("inflow"), "Warning");
		assert.strictEqual(pill.state("late"), "Error");
		assert.strictEqual(pill.state("archived"), "Information");
		assert.strictEqual(pill.state("planned"), "Indication06");
		assert.strictEqual(pill.state("draft"), "None");
	});

	QUnit.test("bilinmeyen ya da boş kod nötr", function (assert) {
		assert.strictEqual(pill.state(undefined), "None");
		assert.strictEqual(pill.state(""), "None");
		assert.strictEqual(pill.state("xyz"), "None");
	});
});
