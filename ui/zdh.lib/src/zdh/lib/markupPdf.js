sap.ui.define(["./markupGeom"], function (markupGeom) {
	"use strict";

	var RASTER = 3;
	var FONT_PT = 10;

	function loadPdfLib() {
		return new Promise(function (resolve, reject) {
			sap.ui.require(["zdh/lib/thirdparty/pdflib/pdf-lib.min"], resolve, reject);
		});
	}
	function loadUtif() {
		return new Promise(function (resolve, reject) {
			sap.ui.require(["zdh/lib/thirdparty/utif/UTIF"], resolve, reject);
		});
	}
	function hexRgb(PDFLib, sHex) {
		var m = /^#?([0-9a-f]{2})([0-9a-f]{2})([0-9a-f]{2})$/i.exec(sHex || "");
		var a = m ? [m[1], m[2], m[3]].map(function (s) { return parseInt(s, 16) / 255; }) : [1, 0.83, 0];
		return PDFLib.rgb(a[0], a[1], a[2]);
	}
	function isPng(a) {
		return a[0] === 0x89 && a[1] === 0x50 && a[2] === 0x4E && a[3] === 0x47;
	}
	function isJpg(a) {
		return a[0] === 0xFF && a[1] === 0xD8;
	}
	function canvasPng(oCanvas) {
		return new Promise(function (resolve, reject) {
			oCanvas.toBlob(function (oBlob) {
				if (!oBlob) {
					reject(new Error("canvas"));
					return;
				}
				oBlob.arrayBuffer().then(function (oBuf) { resolve(new Uint8Array(oBuf)); }, reject);
			}, "image/png");
		});
	}
	// PNG/JPEG dışı görseller (gif, webp, bmp, svg) tarayıcıda çözülüp PNG'ye çevrilir.
	function toPng(aBytes) {
		var sUrl = URL.createObjectURL(new Blob([aBytes]));
		return new Promise(function (resolve, reject) {
			var oImg = new Image();
			oImg.onload = function () {
				var oCanvas = document.createElement("canvas");
				oCanvas.width = oImg.naturalWidth;
				oCanvas.height = oImg.naturalHeight;
				oCanvas.getContext("2d").drawImage(oImg, 0, 0);
				URL.revokeObjectURL(sUrl);
				canvasPng(oCanvas).then(resolve, reject);
			};
			oImg.onerror = function () {
				URL.revokeObjectURL(sUrl);
				reject(new Error("image"));
			};
			oImg.src = sUrl;
		});
	}
	function tiffPages(aBytes) {
		return loadUtif().then(function (UTIF) {
			var oBuf = aBytes.buffer.slice(aBytes.byteOffset, aBytes.byteOffset + aBytes.byteLength);
			var aIfds = UTIF.decode(oBuf);
			return Promise.all(aIfds.map(function (oIfd) {
				UTIF.decodeImage(oBuf, oIfd, aIfds);
				var oCanvas = document.createElement("canvas");
				oCanvas.width = oIfd.width;
				oCanvas.height = oIfd.height;
				var oCtx = oCanvas.getContext("2d");
				var oImg = oCtx.createImageData(oIfd.width, oIfd.height);
				oImg.data.set(UTIF.toRGBA8(oIfd));
				oCtx.putImageData(oImg, 0, 0);
				return canvasPng(oCanvas);
			}));
		});
	}

	/**
	 * Not/damga etiketini tuvalde çizer (yazı tipi gömmeden Kiril/Türkçe metin için).
	 * @returns {Promise<{png:Uint8Array,w:number,h:number,dx:number,dy:number}>} pt cinsinden boyut
	 */
	function label(oMark, fnText) {
		var bStamp = oMark.Kind === "S";
		var sText = bStamp ? markupGeom.stampLabel(oMark, fnText) : String(oMark.Text || "");
		var sColor = oMark.Color || (bStamp ? "#00A3A3" : "#E9730C");
		var iFont = FONT_PT * RASTER, iPad = 4 * RASTER, iPin = bStamp ? 0 : 12 * RASTER;
		var oCanvas = document.createElement("canvas");
		var oCtx = oCanvas.getContext("2d");
		var sFont = (bStamp ? "bold " : "") + iFont + "px Arial, Helvetica, sans-serif";
		oCtx.font = sFont;
		var aLines = bStamp ? [sText] : sText.split(/\r?\n/).slice(0, 12);
		var iTextW = Math.min(240 * RASTER, Math.max.apply(null, aLines.map(function (s) { return oCtx.measureText(s).width; })));
		var iW = Math.ceil(iPin + iTextW + 2 * iPad + (bStamp ? 0 : 4 * RASTER));
		var iH = Math.ceil(aLines.length * iFont * 1.25 + 2 * iPad);
		oCanvas.width = iW;
		oCanvas.height = iH;
		oCtx.font = sFont;
		oCtx.textBaseline = "top";
		var x0 = 0;
		if (bStamp) {
			oCtx.fillStyle = "rgba(255,255,255,0.75)";
			oCtx.fillRect(0, 0, iW, iH);
			oCtx.strokeStyle = sColor;
			oCtx.lineWidth = 2 * RASTER;
			oCtx.strokeRect(RASTER, RASTER, iW - 2 * RASTER, iH - 2 * RASTER);
			oCtx.fillStyle = sColor;
		} else {
			oCtx.fillStyle = sColor;
			oCtx.beginPath();
			oCtx.arc(iPin / 2, iPin / 2, iPin / 2, 0, 2 * Math.PI);
			oCtx.fill();
			x0 = iPin + 4 * RASTER;
			oCtx.fillStyle = "#FFF8D6";
			oCtx.fillRect(x0, 0, iW - x0, iH);
			oCtx.strokeStyle = "#B0B8C1";
			oCtx.lineWidth = RASTER;
			oCtx.strokeRect(x0, 0, iW - x0, iH);
			oCtx.fillStyle = "#1D2D3E";
		}
		aLines.forEach(function (s, i) {
			oCtx.fillText(s, x0 + iPad, iPad + i * iFont * 1.25, iTextW);
		});
		return canvasPng(oCanvas).then(function (aPng) {
			var w = iW / RASTER, h = iH / RASTER;
			// Damga merkezlenir, not iğnesi tıklanan noktaya oturur (ekrandaki katmanla aynı).
			return { png: aPng, w: w, h: h, dx: bStamp ? -w / 2 : -6, dy: bStamp ? -h / 2 : -6 };
		});
	}

	/**
	 * Ekrandaki (döndürülmüş, sol üst kökenli) oranları PDF kullanıcı uzayına çevirir.
	 * pdf.js görünümü /Rotate'i uygular ve kutunun kökenini (MediaBox/CropBox) yok sayar; burada ikisi de hesaba katılır.
	 * @param {{x:number,y:number,width:number,height:number}} oBox görünen kutu (CropBox)
	 * @param {number} iRot sayfanın /Rotate değeri (0, 90, 180, 270)
	 * @returns {{w:number,h:number,rot:number,pt:function(number,number):number[]}} ekran boyutu (pt) ve dönüşüm
	 */
	function pageMap(oBox, iRot) {
		var r = ((Math.round((iRot || 0) / 90) * 90) % 360 + 360) % 360;
		var x0 = oBox.x, y0 = oBox.y, W = oBox.width, H = oBox.height;
		var pt = function (u, v) {
			switch (r) {
				case 90: return [x0 + v * W, y0 + u * H];
				case 180: return [x0 + (1 - u) * W, y0 + v * H];
				case 270: return [x0 + (1 - v) * W, y0 + (1 - u) * H];
				default: return [x0 + u * W, y0 + (1 - v) * H];
			}
		};
		return { w: r % 180 ? H : W, h: r % 180 ? W : H, rot: r, pt: pt };
	}

	function drawMarks(PDFLib, oDoc, oPage, aMarks, fnText) {
		var oMap = pageMap(oPage.getCropBox(), oPage.getRotation().angle);
		return aMarks.reduce(function (p, oMark) {
			return p.then(function () {
				var g = markupGeom.geom(oMark);
				if (!g) {
					return null;
				}
				var oColor = hexRgb(PDFLib, oMark.Color);
				if (oMark.Kind === "H") {
					var a = oMap.pt(g.x, g.y), b = oMap.pt(g.x + g.w, g.y + g.h);
					oPage.drawRectangle({ x: Math.min(a[0], b[0]), y: Math.min(a[1], b[1]), width: Math.abs(b[0] - a[0]),
						height: Math.abs(b[1] - a[1]), color: oColor, opacity: 0.35 });
				} else if (oMark.Kind === "D" && g.pts && g.pts.length > 1) {
					// drawSvgPath y'yi ters çevirir: (0,0) kökenli SVG'de y = -Y.
					var sPath = g.pts.map(function (q, i) {
						var c = oMap.pt(q[0], q[1]);
						return (i ? "L" : "M") + c[0].toFixed(2) + " " + (-c[1]).toFixed(2);
					}).join(" ");
					oPage.drawSvgPath(sPath, { x: 0, y: 0, borderColor: oColor, borderWidth: 2 });
				} else if (oMark.Kind === "N" || oMark.Kind === "S") {
					return label(oMark, fnText).then(function (o) {
						return oDoc.embedPng(o.png).then(function (oImg) {
							// Etiketin ekrandaki sol alt köşesi; görsel sayfanın dönüşü kadar döndürülür ki ekranda dik dursun.
							var c = oMap.pt((g.x * oMap.w + o.dx) / oMap.w, (g.y * oMap.h + o.dy + o.h) / oMap.h);
							oPage.drawImage(oImg, { x: c[0], y: c[1], width: o.w, height: o.h, rotate: PDFLib.degrees(oMap.rot) });
						});
					});
				}
				return null;
			});
		}, Promise.resolve());
	}

	function marksOf(aMarks, iPage) {
		return (aMarks || []).filter(function (m) { return Number(m.PageNo || 1) === iPage; });
	}

	function imageDoc(PDFLib, aPngs, aFirst) {
		return PDFLib.PDFDocument.create().then(function (oDoc) {
			return aPngs.reduce(function (p, aImg, i) {
				return p.then(function () {
					var pImg = i === 0 && aFirst && isJpg(aFirst) ? oDoc.embedJpg(aImg) : oDoc.embedPng(aImg);
					return pImg.then(function (oImg) {
						var oPage = oDoc.addPage([oImg.width, oImg.height]);
						oPage.drawImage(oImg, { x: 0, y: 0, width: oImg.width, height: oImg.height });
					});
				});
			}, Promise.resolve()).then(function () {
				return oDoc;
			});
		});
	}

	/**
	 * İşaretleri belgeye yakar ve yeni bir PDF üretir (özgün içerik değişmez).
	 * PDF: işaretler sayfalara çizilir. Görsel: görsel boyutunda tek sayfa. TIFF: her IFD bir sayfa.
	 * @namespace zdh.lib.markupPdf
	 * @public
	 */
	return {
		pageMap: pageMap,

		/**
		 * @param {{bytes:Uint8Array, kind:string, marks:object[], fnText:function(string):string}} mArgs
		 *   kind: pdf | image | tiff
		 * @returns {Promise<Uint8Array>} işaretli PDF
		 */
		build: function (mArgs) {
			var aBytes = mArgs.bytes instanceof Uint8Array ? mArgs.bytes : new Uint8Array(mArgs.bytes);
			return loadPdfLib().then(function (PDFLib) {
				var pDoc;
				if (mArgs.kind === "pdf") {
					pDoc = PDFLib.PDFDocument.load(aBytes, { ignoreEncryption: false });
				} else if (mArgs.kind === "tiff") {
					pDoc = tiffPages(aBytes).then(function (aPngs) { return imageDoc(PDFLib, aPngs); });
				} else if (isPng(aBytes) || isJpg(aBytes)) {
					pDoc = imageDoc(PDFLib, [aBytes], aBytes);
				} else {
					pDoc = toPng(aBytes).then(function (aPng) { return imageDoc(PDFLib, [aPng]); });
				}
				return pDoc.then(function (oDoc) {
					return oDoc.getPages().reduce(function (p, oPage, i) {
						return p.then(function () {
							return drawMarks(PDFLib, oDoc, oPage, marksOf(mArgs.marks, i + 1), mArgs.fnText);
						});
					}, Promise.resolve()).then(function () {
						return oDoc.save();
					});
				});
			});
		}
	};
});
