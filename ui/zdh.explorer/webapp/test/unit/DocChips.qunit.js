/* global QUnit */
sap.ui.define(["zdh/explorer/ext/fragment/DocChips", "sap/ui/core/format/DateFormat"], function (DocChips, DateFormat) {
	"use strict";

	QUnit.module("Belge çipleri biçimlendiricileri");

	QUnit.test("dateOnly: yyyy-MM-dd yerel gün olarak, saat olmadan yazılır", function (assert) {
		var sExpected = DateFormat.getDateInstance({ style: "medium" }).format(new Date(2026, 11, 31));
		assert.strictEqual(DocChips.dateOnly("2026-12-31"), sExpected);
		assert.strictEqual(DocChips.dateOnly("2026-01-01"), DateFormat.getDateInstance({ style: "medium" }).format(new Date(2026, 0, 1)));
		assert.strictEqual(DocChips.dateOnly(""), "");
		assert.strictEqual(DocChips.dateOnly(null), "");
		assert.strictEqual(DocChips.dateOnly("abc"), "");
	});
});
