/* global QUnit */
sap.ui.define(["zdh/lib/DocPreview"], function (DocPreview) {
	"use strict";

	QUnit.module("DocPreview.kindOf");

	QUnit.test("MIME türüne göre pdf/tiff/img/indirme seçilir", function (assert) {
		assert.strictEqual(DocPreview.kindOf("application/pdf"), "pdf");
		assert.strictEqual(DocPreview.kindOf("image/tiff"), "tiff");
		assert.strictEqual(DocPreview.kindOf("image/tif"), "tiff");
		assert.strictEqual(DocPreview.kindOf("image/png"), "image");
		assert.strictEqual(DocPreview.kindOf("image/jpeg"), "image");
		assert.strictEqual(DocPreview.kindOf("IMAGE/PNG; charset=binary"), "image", "büyük harf ve parametre");
		assert.strictEqual(DocPreview.kindOf("application/acad"), "download");
		assert.strictEqual(DocPreview.kindOf(""), "download");
		assert.strictEqual(DocPreview.kindOf(undefined), "download");
	});

	QUnit.module("DocPreview çizim", {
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

	QUnit.test("resim <img> ile gösterilir", function (assert) {
		var sPng = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==";
		this.oPreview = new DocPreview({ src: sPng, mime: "image/png" });
		var that = this;
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.kind, "image");
			assert.strictEqual(mParams.ok, true);
			assert.ok(that.oPreview.getDomRef().querySelector("img"), "img öğesi var");
		});
	});

	QUnit.test("bilinmeyen tür indirme bağlantısı olur", function (assert) {
		this.oPreview = new DocPreview({ src: "/x/y.dwg", mime: "application/acad" });
		var that = this;
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.kind, "download");
			var oLink = that.oPreview.getDomRef().querySelector("a");
			assert.ok(oLink, "bağlantı var");
			assert.ok(oLink.hasAttribute("download"));
			assert.strictEqual(oLink.getAttribute("href"), "/x/y.dwg");
		});
	});

	QUnit.test("404 / yetkisiz PDF → 'Önizleme yok'", function (assert) {
		this.oPreview = new DocPreview({ src: "/yok/olmayan.pdf", mime: "application/pdf" });
		var that = this;
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.ok, false);
			assert.strictEqual(that.oPreview.getDomRef().querySelector(".zdhPreviewNone").textContent,
				"No preview available");
		});
	});

	QUnit.test("bozuk resim → 'Önizleme yok'", function (assert) {
		this.oPreview = new DocPreview({ src: "/yok/olmayan.png", mime: "image/png" });
		var that = this;
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.ok, false);
			assert.ok(that.oPreview.getDomRef().querySelector(".zdhPreviewNone"));
		});
	});

	QUnit.test("src boş → 'Önizleme yok'", function (assert) {
		this.oPreview = new DocPreview({ mime: "application/pdf" });
		return rendered(this.oPreview).then(function (mParams) {
			assert.strictEqual(mParams.ok, false);
		});
	});
});
