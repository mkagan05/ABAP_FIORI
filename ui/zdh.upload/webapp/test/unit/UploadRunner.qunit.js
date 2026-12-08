sap.ui.define(["zdh/upload/model/UploadRunner"], function (UploadRunner) {
	"use strict";

	QUnit.module("UploadRunner");

	QUnit.test("one failing file does not stop others", function (assert) {
		var aSeen = [];
		var aFiles = [{ name: "a.pdf" }, { name: "b.pdf" }, { name: "c.pdf" }];
		return UploadRunner.run(aFiles, function (oFile) {
			aSeen.push(oFile.name);
			if (oFile.name === "b.pdf") {
				return Promise.reject(new Error("Index VENDOR is mandatory"));
			}
			if (oFile.name === "c.pdf") {
				return Promise.resolve({ skipped: true });
			}
			return Promise.resolve({ docId: "D-" + oFile.name });
		}).then(function (aResults) {
			assert.deepEqual(aSeen, ["a.pdf", "b.pdf", "c.pdf"], "sırayla, hepsi denendi");
			assert.deepEqual(aResults, [
				{ name: "a.pdf", status: "ok", docId: "D-a.pdf", message: "" },
				{ name: "b.pdf", status: "error", docId: "", message: "Index VENDOR is mandatory" },
				{ name: "c.pdf", status: "skipped", docId: "", message: "" }
			]);
		});
	});

	QUnit.test("synchronous throw is captured per file", function (assert) {
		return UploadRunner.run([{ name: "x" }], function () {
			throw new Error("boom");
		}).then(function (aResults) {
			assert.deepEqual(aResults, [{ name: "x", status: "error", docId: "", message: "boom" }]);
		});
	});
});
