/* global QUnit */
sap.ui.define(["zdh/lib/DocPreview", "zdh/lib/MarkupLayer"], function (DocPreview, MarkupLayer) {
	"use strict";

	var sFixtures = sap.ui.require.toUrl("zdh/lib/test/fixtures/");

	QUnit.module("DocPreview gerçek dosyalar", {
		afterEach: function () {
			this.oPreview.destroy();
		}
	});

	function rendered(oControl) {
		return new Promise(function (resolve) {
			oControl.attachEventOnce("loaded", function (oEvent) {
				resolve(oEvent.getParameters());
			});
			oControl.placeAt("qunit-fixture");
		});
	}

	QUnit.test("PDF pdf.js ile çizilir (sayfa + küçük resimler)", function (assert) {
		this.oPreview = new DocPreview({ src: sFixtures + "two-pages.pdf", mime: "application/pdf" });
		var that = this;
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.ok, true, "pdf.js yüklendi");
			assert.strictEqual(mParams.pages, 2);
			var oDom = that.oPreview.getDomRef();
			assert.ok(oDom.querySelector("canvas.zdhPreviewPage"), "ana sayfa tuvali");
			assert.strictEqual(oDom.querySelectorAll(".zdhPreviewZoom").length, 2, "yakınlaştırma düğmeleri");
			assert.strictEqual(oDom.querySelector(".zdhPreviewPageLabel").textContent, "Page 1 of 2");
		});
	});

	QUnit.test("PDF: pageRendered sayfa ve boyutu bildirir; işaret katmanı sayfanın üstüne oturur", function (assert) {
		var oLayer = new MarkupLayer({ editable: false });
		this.oPreview = new DocPreview({ src: sFixtures + "two-pages.pdf", mime: "application/pdf", overlay: oLayer });
		var that = this;
		var pPage = new Promise(function (resolve) {
			that.oPreview.attachEventOnce("pageRendered", function (oEvt) { resolve(oEvt.getParameters()); });
		});
		this.oPreview.placeAt("qunit-fixture");
		return pPage.then(function (m) {
			assert.strictEqual(m.page, 1);
			assert.ok(m.width > 0 && m.height > 0, m.width + "x" + m.height);
			var oWrap = that.oPreview.getDomRef().querySelector(".zdhPreviewPageWrap");
			assert.ok(oWrap.querySelector("canvas.zdhPreviewPage"), "sayfa tuvali kapta");
			assert.ok(oWrap.contains(oLayer.getDomRef()), "katman sayfa kabında");
			assert.strictEqual(oLayer.getPage(), 1, "katman sayfası güncellendi");
		});
	});

	QUnit.test("TIFF UTIF.js ile çok sayfa çizilir", function (assert) {
		this.oPreview = new DocPreview({ src: sFixtures + "two-pages.tif", mime: "image/tiff" });
		var that = this;
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.ok, true, "UTIF yüklendi");
			assert.strictEqual(mParams.pages, 2);
			var aCanvas = that.oPreview.getDomRef().querySelectorAll("canvas.zdhPreviewPage");
			assert.strictEqual(aCanvas.length, 2);
			assert.strictEqual(aCanvas[0].width, 4);
		});
	});
	QUnit.test("mime boşsa tür yanıtın Content-Type başlığından seçilir", function (assert) {
		this.oPreview = new DocPreview({ src: sFixtures + "two-pages.pdf" });
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.kind, "pdf", "Content-Type: application/pdf");
			assert.strictEqual(mParams.ok, true);
			assert.strictEqual(mParams.pages, 2);
		});
	});
});
