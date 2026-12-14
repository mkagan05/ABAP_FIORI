sap.ui.define(["zdh/upload/model/UploadSteps"], function (UploadSteps) {
	"use strict";

	function brief(a) {
		return a.map(function (s) { return s.key + (s.done ? "✓" : "") + (s.current ? "*" : ""); }).join(" ");
	}

	QUnit.module("UploadSteps");

	QUnit.test("dosya yok → 1 current", function (assert) {
		assert.strictEqual(brief(UploadSteps.state({ files: 0, requiredOk: false, needsSap: true, objKey: "" })),
			"file* index sap flow");
	});

	QUnit.test("zorunlular dolu → 2 done, 3 current", function (assert) {
		assert.strictEqual(brief(UploadSteps.state({ files: 2, requiredOk: true, needsSap: true, objKey: "  " })),
			"file✓ index✓ sap* flow");
	});

	QUnit.test("SAP nesnesiz tür → 3 done", function (assert) {
		assert.strictEqual(brief(UploadSteps.state({ files: 1, requiredOk: true, needsSap: false, objKey: "" })),
			"file✓ index✓ sap✓ flow*");
		assert.strictEqual(brief(UploadSteps.state({ files: 1, requiredOk: true, needsSap: true, objKey: "2000 1 2026" })),
			"file✓ index✓ sap✓ flow*", "anahtar girildi");
	});

	QUnit.test("ilerleme sırasız: dosya yok ama indeks dolu → dosya current, indeks done", function (assert) {
		assert.strictEqual(brief(UploadSteps.state({ files: 0, requiredOk: true, needsSap: false, objKey: "" })),
			"file* index✓ sap✓ flow");
	});
});
