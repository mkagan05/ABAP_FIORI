/* global QUnit */
sap.ui.define(["zdh/lib/markupPdf"], function (markupPdf) {
	"use strict";
	var PDFLib;
	function lib() {
		return new Promise(function (resolve, reject) {
			sap.ui.require(["zdh/lib/thirdparty/pdflib/pdf-lib.min"], function (o) { PDFLib = o; resolve(o); }, reject);
		});
	}
	function onePagePdf() {
		return lib().then(function () {
			return PDFLib.PDFDocument.create();
		}).then(function (oDoc) {
			oDoc.addPage([200, 100]);
			return oDoc.save();
		});
	}
	function pdfjs() {
		var sLib = new URL(sap.ui.require.toUrl("zdh/lib/thirdparty/pdfjs/pdf.min.js"), document.baseURI).href;
		var sWorker = new URL(sap.ui.require.toUrl("zdh/lib/thirdparty/pdfjs/pdf.worker.min.js"), document.baseURI).href;
		return import(sLib).then(function (o) { o.GlobalWorkerOptions.workerSrc = sWorker; return o; });
	}
	/** Çıktıyı pdf.js ile çizer, (fx, fy) oranındaki pikselin rengini döner. */
	function pixel(aBytes, fx, fy) {
		return pdfjs().then(function (o) {
			return o.getDocument({ data: aBytes.slice(), isEvalSupported: false }).promise;
		}).then(function (oPdf) {
			return oPdf.getPage(1).then(function (oPage) {
				var oView = oPage.getViewport({ scale: 1 });
				var oCanvas = document.createElement("canvas");
				oCanvas.width = oView.width;
				oCanvas.height = oView.height;
				var oCtx = oCanvas.getContext("2d");
				return oPage.render({ canvasContext: oCtx, viewport: oView }).promise.then(function () {
					return oCtx.getImageData(Math.round(fx * oView.width), Math.round(fy * oView.height), 1, 1).data;
				});
			});
		});
	}
	var HL = { MarkId: "m1", PageNo: 1, Kind: "H", Geom: "{\"x\":0.1,\"y\":0.1,\"w\":0.5,\"h\":0.4}", Color: "#FFD400" };

	QUnit.module("markupPdf");

	QUnit.test("PDF'e vurgu çizer: tek sayfa, vurgu alanı sarı, dışı beyaz", function (assert) {
		return onePagePdf().then(function (aBytes) {
			return markupPdf.build({ bytes: aBytes, kind: "pdf", marks: [HL], fnText: function (s) { return s; } });
		}).then(function (aOut) {
			return PDFLib.PDFDocument.load(aOut).then(function (oDoc) {
				assert.strictEqual(oDoc.getPageCount(), 1);
				return Promise.all([pixel(aOut, 0.3, 0.3), pixel(aOut, 0.9, 0.9)]);
			});
		}).then(function (a) {
			var aIn = a[0], aOut = a[1];
			assert.ok(aIn[0] > 240 && aIn[1] > 200 && aIn[2] < 200, "vurgu sarımsı: " + Array.from(aIn));
			assert.ok(aOut[0] > 250 && aOut[1] > 250 && aOut[2] > 250, "dışı beyaz: " + Array.from(aOut));
		});
	});

	[90, 180, 270].forEach(function (iRot) {
		QUnit.test("döndürülmüş (" + iRot + "°) ve kaydırılmış sayfa kutusunda vurgu ekrandaki yerine çizilir", function (assert) {
			return lib().then(function () {
				return PDFLib.PDFDocument.create();
			}).then(function (oDoc) {
				var oPage = oDoc.addPage([200, 100]);
				oPage.setMediaBox(50, 20, 200, 100);
				oPage.setRotation(PDFLib.degrees(iRot));
				return oDoc.save();
			}).then(function (aBytes) {
				return markupPdf.build({ bytes: aBytes, kind: "pdf", marks: [HL], fnText: function (s) { return s; } });
			}).then(function (aOut) {
				return Promise.all([pixel(aOut, 0.3, 0.3), pixel(aOut, 0.9, 0.9), pixel(aOut, 0.55, 0.45)]);
			}).then(function (a) {
				assert.ok(a[0][0] > 240 && a[0][1] > 200 && a[0][2] < 200, "vurgu sarımsı: " + Array.from(a[0]));
				assert.ok(a[1][0] > 250 && a[1][1] > 250 && a[1][2] > 250, "dışı beyaz: " + Array.from(a[1]));
				assert.ok(a[2][2] < 200, "vurgunun alt-sağ köşesi de sarı: " + Array.from(a[2]));
			});
		});
	});

	QUnit.test("PNG kaynaktan tek sayfalık PDF; not ve damga görsel olarak gömülür", function (assert) {
		var oCanvas = document.createElement("canvas");
		oCanvas.width = 300;
		oCanvas.height = 150;
		var oCtx = oCanvas.getContext("2d");
		oCtx.fillStyle = "#ffffff";
		oCtx.fillRect(0, 0, 300, 150);
		return new Promise(function (resolve) { oCanvas.toBlob(resolve, "image/png"); }).then(function (oBlob) {
			return oBlob.arrayBuffer();
		}).then(function (oBuf) {
			return markupPdf.build({ bytes: new Uint8Array(oBuf), kind: "image", fnText: function (s) { return s; }, marks: [HL,
				{ MarkId: "m2", PageNo: 1, Kind: "N", Geom: "{\"x\":0.7,\"y\":0.1}", Color: "#E9730C", Text: "KDV kontrol" },
				{ MarkId: "m3", PageNo: 1, Kind: "S", Geom: "{\"x\":0.6,\"y\":0.7}", Stamp: "SEEN", Color: "#00A3A3",
					CreatedAt: "2026-12-09T08:00:00Z", CreatedByName: "Murat Aydın" }] });
		}).then(function (aOut) {
			return lib().then(function () { return PDFLib.PDFDocument.load(aOut); }).then(function (oDoc) {
				assert.strictEqual(oDoc.getPageCount(), 1);
				var oSize = oDoc.getPage(0).getSize();
				assert.deepEqual([Math.round(oSize.width), Math.round(oSize.height)], [300, 150]);
				return pixel(aOut, 0.3, 0.3);
			});
		}).then(function (aPx) {
			assert.ok(aPx[0] > 240 && aPx[2] < 200, "vurgu görsel üstünde");
		});
	});
});
