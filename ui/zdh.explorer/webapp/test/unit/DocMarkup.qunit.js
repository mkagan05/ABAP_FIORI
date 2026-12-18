/* global QUnit */
sap.ui.define([
	"zdh/explorer/ext/controller/DocMarkup",
	"zdh/explorer/ext/controller/DocOffice",
	"zdh/explorer/ext/controller/DocActions"
], function (DocMarkup, DocOffice, DocActions) {
	"use strict";
	var D1 = "00000000-0000-0000-0000-0000000000d1";

	QUnit.module("DocMarkup");

	QUnit.test("işaret → OData yükü (belge, sürüm; boş metin/damga)", function (assert) {
		assert.deepEqual(DocMarkup.payload({ PageNo: 2, Kind: "H", Geom: "{\"x\":0.1}", Color: "#FFD400" }, D1, 2), {
			DocId: D1, VerNo: 2, PageNo: 2, Kind: "H", Geom: "{\"x\":0.1}", Color: "#FFD400", Text: "", Stamp: ""
		});
		assert.deepEqual(DocMarkup.payload({ PageNo: 1, Kind: "S", Geom: "{}", Color: "#00A3A3", Stamp: "SEEN" }, D1, 1).Stamp, "SEEN");
	});

	QUnit.test("sahip olmayan işarette silme kapalı", function (assert) {
		assert.strictEqual(DocMarkup.canDelete({ IsMine: true }), true);
		assert.strictEqual(DocMarkup.canDelete({ IsMine: false, CreatedBy: "MAYDIN" }), false);
		assert.strictEqual(DocMarkup.canDelete(null), false);
	});

	QUnit.test("işaretleri göster kapalıysa katmana işaret gitmez", function (assert) {
		var a = [{ MarkId: "m1" }];
		assert.deepEqual(DocMarkup.shown(a, true), a);
		assert.deepEqual(DocMarkup.shown(a, false), []);
	});

	QUnit.test("belge çalışma durumu → düğme görünürlüğü", function (assert) {
		assert.deepEqual(DocMarkup.flags({ FileKind: "DOCX", CanEdit: true, FinalLocked: false }), { office: true, markable: false });
		assert.deepEqual(DocMarkup.flags({ FileKind: "PDF", CanEdit: true }), { office: false, markable: true });
		assert.deepEqual(DocMarkup.flags({ FileKind: "IMAGE", CanEdit: false }), { office: false, markable: true });
		assert.deepEqual(DocMarkup.flags({ FileKind: "XLSX", CanEdit: false }), { office: false, markable: false }, "CH yok");
		assert.deepEqual(DocMarkup.flags({ FileKind: "PPTX", CanEdit: true, FinalLocked: true }), { office: false, markable: false },
			"nihai sürüm kilitli");
		assert.deepEqual(DocMarkup.flags(null), { office: false, markable: false });
	});

	QUnit.test("işaretli PDF dosya adı ve türü", function (assert) {
		assert.strictEqual(DocMarkup.markedName("fatura-001-v2.pdf"), "fatura-001-v2-marked.pdf");
		assert.strictEqual(DocMarkup.markedName("scan.TIF"), "scan-marked.pdf");
		assert.strictEqual(DocMarkup.markedName(""), "document-marked.pdf");
		assert.strictEqual(DocMarkup.kindOf("image/tiff"), "tiff");
		assert.strictEqual(DocMarkup.kindOf("image/png"), "image");
		assert.strictEqual(DocMarkup.kindOf("application/pdf"), "pdf");
		assert.strictEqual(DocMarkup.kindOf("application/msword"), "");
	});

	QUnit.module("DocOffice");

	QUnit.test("editOnline yanıtı → düzenleyici ayarı", function (assert) {
		var o = DocOffice.editorSettings({ Config: "{\"documentType\":\"word\",\"token\":\"t\"}", ApiUrl: "https://oo/api.js", SessionId: "s" });
		assert.deepEqual(o, { apiUrl: "https://oo/api.js", config: { documentType: "word", token: "t" }, sessionId: "s" });
		assert.throws(function () { DocOffice.editorSettings({ Config: "{", ApiUrl: "x" }); }, "bozuk yapılandırma");
		assert.throws(function () { DocOffice.editorSettings({ Config: "{}", ApiUrl: "" }); }, "adres yok");
	});

	QUnit.module("DocActions inceleme bağlantıları");

	QUnit.test("Değişiklikleri incele ve Karşılaştır adresleri", function (assert) {
		assert.strictEqual(DocActions.reviewHash(D1), "DocHub-manage&/review?d=" + D1);
		assert.strictEqual(DocActions.reviewHash(D1, 3), "DocHub-manage&/review?d=" + D1 + "&cmp=3");
	});

	QUnit.test("effectiveHash yetki analizini belgeyle açar", function (assert) {
		assert.strictEqual(DocActions.effectiveHash(D1), "DocHub-manage&/effective?doc=" + D1);
	});
});
