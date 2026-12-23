sap.ui.define([
	"sap/ui/core/Control",
	"./i18n"
], function (Control, i18n) {
	"use strict";

	var pPdfJs = null;
	var MAX_THUMBS = 200;
	var THUMB_WIDTH = 96;

	// pdf.js 4 yalnız ESM olarak gelir; UI5 yükleyicisi yerine dinamik import kullanılır.
	function loadPdfJs() {
		if (!pPdfJs) {
			var sBase = document.baseURI;
			var sLib = new URL(sap.ui.require.toUrl("zdh/lib/thirdparty/pdfjs/pdf.min.js"), sBase).href;
			var sWorker = new URL(sap.ui.require.toUrl("zdh/lib/thirdparty/pdfjs/pdf.worker.min.js"), sBase).href;
			pPdfJs = import(sLib).then(function (pdfjs) {
				pdfjs.GlobalWorkerOptions.workerSrc = sWorker;
				return pdfjs;
			});
		}
		return pPdfJs;
	}

	function loadUtif() {
		return new Promise(function (resolve, reject) {
			sap.ui.require(["zdh/lib/thirdparty/utif/UTIF"], resolve, reject);
		});
	}

	// { buffer, type }: type = Content-Type'ın MIME kısmı
	function fetchBytes(sSrc) {
		return fetch(sSrc, { credentials: "same-origin" }).then(function (oResp) {
			if (!oResp.ok) {
				throw new Error("HTTP " + oResp.status);
			}
			var sType = (oResp.headers.get("Content-Type") || "").split(";")[0].trim();
			return oResp.arrayBuffer().then(function (oBuf) {
				return { buffer: oBuf, type: sType };
			});
		});
	}

	function el(sTag, sClass, sText) {
		var o = document.createElement(sTag);
		if (sClass) {
			o.className = sClass;
		}
		if (sText) {
			o.textContent = sText;
		}
		return o;
	}

	/**
	 * Belge önizleme: PDF (pdf.js, küçük resimler + yakınlaştırma), TIFF (UTIF.js, çok sayfa),
	 * resim (img) ve diğer türler için indirme bağlantısı. Yetkisiz/404 → "Önizleme yok".
	 * @class
	 * @extends sap.ui.core.Control
	 * @alias zdh.lib.DocPreview
	 * @public
	 */
	var DocPreview = Control.extend("zdh.lib.DocPreview", {
		metadata: {
			library: "zdh.lib",
			properties: {
				src: { type: "string" },
				mime: { type: "string" },
				height: { type: "sap.ui.core.CSSSize", defaultValue: "600px" }
			},
			aggregations: {
				/** Görüntülenen sayfanın üstüne oturan katman (ör. zdh.lib.MarkupLayer); page özelliği güncellenir */
				overlay: { type: "sap.ui.core.Control", multiple: false }
			},
			events: {
				/** Bir sayfa çizildi: page (1'den), width, height (piksel) */
				pageRendered: {
					parameters: { page: { type: "int" }, width: { type: "int" }, height: { type: "int" } }
				},
				/** Önizleme hazır veya başarısız: kind, ok, pages */
				loaded: {
					parameters: { kind: { type: "string" }, ok: { type: "boolean" }, pages: { type: "int" } }
				}
			}
		},

		renderer: {
			apiVersion: 2,
			render: function (oRm, oControl) {
				oRm.openStart("div", oControl);
				oRm.class("zdhPreview");
				oRm.style("height", oControl.getHeight());
				oRm.style("overflow", "auto");
				oRm.openEnd();
				// Katman burada çizilir; içerik yüklenince sayfa kabına taşınır.
				if (oControl.getOverlay()) {
					oRm.renderControl(oControl.getOverlay());
				}
				oRm.close("div");
			}
		}
	});

	/**
	 * MIME türünden önizleme yolu.
	 * @param {string} sMime MIME türü
	 * @returns {string} pdf | tiff | image | download
	 * @public
	 */
	DocPreview.kindOf = function (sMime) {
		var s = String(sMime || "").toLowerCase().split(";")[0].trim();
		if (s === "application/pdf") {
			return "pdf";
		}
		if (s === "image/tiff" || s === "image/tif") {
			return "tiff";
		}
		if (/^image\/(png|jpe?g|gif|webp|bmp|svg\+xml)$/.test(s)) {
			return "image";
		}
		return "download";
	};

	DocPreview.prototype.onAfterRendering = function () {
		var oOverlay = this.getOverlay();
		this._oOverlayDom = oOverlay ? oOverlay.getDomRef() : null;
		this._iToken = (this._iToken || 0) + 1;
		this._load(this._iToken);
	};

	DocPreview.prototype._isCurrent = function (iToken) {
		return !this.isDestroyed() && iToken === this._iToken && this.getDomRef();
	};

	DocPreview.prototype._load = function (iToken) {
		var sMime = this.getMime();
		var sSrc = this.getSrc();
		var that = this;
		if (!sSrc) {
			this._showNone(DocPreview.kindOf(sMime));
			return;
		}
		if (!sMime) {
			// MIME bilinmiyorsa içerik bir kez okunur, tür Content-Type başlığından seçilir.
			this._fetch(sSrc).then(function (oResp) {
				var sKind = DocPreview.kindOf(oResp.type);
				if (sKind === "image") {
					that._renderImage(URL.createObjectURL(new Blob([oResp.buffer], { type: oResp.type })), iToken);
					return null;
				}
				return that._renderBytes(sKind, sSrc, oResp.buffer, iToken);
			}).catch(this._fail.bind(this, "download", iToken));
			return;
		}
		var sKind = DocPreview.kindOf(sMime);
		if (sKind === "image") {
			this._renderImage(sSrc, iToken);
		} else if (sKind === "download") {
			this._renderDownload(sSrc);
		} else {
			this._fetch(sSrc).then(function (oResp) {
				return that._renderBytes(sKind, sSrc, oResp.buffer, iToken);
			}).catch(this._fail.bind(this, sKind, iToken));
		}
	};

	DocPreview.prototype._fetch = function (sSrc) {
		return fetchBytes(sSrc);
	};

	DocPreview.prototype._fail = function (sKind, iToken) {
		if (this._isCurrent(iToken)) {
			this._showNone(sKind);
		}
	};

	DocPreview.prototype._renderBytes = function (sKind, sSrc, oBuf, iToken) {
		var that = this;
		if (!this._isCurrent(iToken)) {
			return null;
		}
		if (sKind === "pdf") {
			return loadPdfJs().then(function (pdfjs) {
				return that._renderPdf(pdfjs, oBuf, iToken);
			});
		}
		if (sKind === "tiff") {
			return loadUtif().then(function (UTIF) {
				that._renderTiff(UTIF, oBuf, iToken);
			});
		}
		this._renderDownload(sSrc);
		return null;
	};

	DocPreview.prototype._reset = function () {
		var oDom = this.getDomRef();
		if (this._oOverlayDom && this._oOverlayDom.parentNode) {
			this._oOverlayDom.parentNode.removeChild(this._oOverlayDom);
		}
		oDom.textContent = "";
		return oDom;
	};

	/** Sayfa öğesini konumlu bir kaba sarar. */
	DocPreview.prototype._wrap = function (oPageEl) {
		var oWrap = el("div", "zdhPreviewPageWrap");
		oWrap.style.position = "relative";
		oWrap.style.display = "inline-block";
		oWrap.style.maxWidth = "100%";
		oWrap.appendChild(oPageEl);
		return oWrap;
	};

	/** Katmanı sayfa kabına taşır, sayfasını günceller ve pageRendered yayar. */
	DocPreview.prototype._pageShown = function (oWrap, iPage, iWidth, iHeight) {
		var oOverlay = this.getOverlay();
		if (oOverlay && this._oOverlayDom) {
			oWrap.appendChild(this._oOverlayDom);
			if (oOverlay.setPage) {
				oOverlay.setPage(iPage);
			}
		}
		this.firePageRendered({ page: iPage, width: Math.round(iWidth), height: Math.round(iHeight) });
	};

	DocPreview.prototype._showNone = function (sKind) {
		var oDom = this._reset();
		var oMsg = el("div", "zdhPreviewNone", i18n.getText("PREVIEW_NONE"));
		oMsg.setAttribute("role", "status");
		oDom.appendChild(oMsg);
		this.fireLoaded({ kind: sKind, ok: false, pages: 0 });
	};

	DocPreview.prototype._renderImage = function (sSrc, iToken) {
		var that = this;
		var oImg = el("img", "zdhPreviewImage");
		oImg.alt = "";
		oImg.style.maxWidth = "100%";
		var oWrap = this._wrap(oImg);
		oImg.onload = function () {
			if (that._isCurrent(iToken)) {
				that._pageShown(oWrap, 1, oImg.naturalWidth, oImg.naturalHeight);
				that.fireLoaded({ kind: "image", ok: true, pages: 1 });
			}
		};
		oImg.onerror = function () {
			if (that._isCurrent(iToken)) {
				that._showNone("image");
			}
		};
		this._reset().appendChild(oWrap);
		oImg.src = sSrc;
	};

	DocPreview.prototype._renderDownload = function (sSrc) {
		var oLink = el("a", "zdhPreviewDownload", i18n.getText("PREVIEW_DOWNLOAD"));
		oLink.setAttribute("href", sSrc);
		oLink.setAttribute("download", "");
		this._reset().appendChild(oLink);
		this.fireLoaded({ kind: "download", ok: true, pages: 0 });
	};

	DocPreview.prototype._renderPdf = function (pdfjs, oBuf, iToken) {
		var that = this;
		return pdfjs.getDocument({ data: new Uint8Array(oBuf), isEvalSupported: false }).promise.then(function (oPdf) {
			if (!that._isCurrent(iToken)) {
				return null;
			}
			var oDom = that._reset();
			var oBar = el("div", "zdhPreviewBar");
			var oThumbs = el("div", "zdhPreviewThumbs");
			var oPage = el("canvas", "zdhPreviewPage");
			var oLabel = el("span", "zdhPreviewPageLabel");
			var oWrap = that._wrap(oPage);
			var mState = { page: 1, scale: 1.25 };
			var fnShow = function () {
				return oPdf.getPage(mState.page).then(function (oP) {
					var oView = oP.getViewport({ scale: mState.scale });
					oPage.width = oView.width;
					oPage.height = oView.height;
					oLabel.textContent = i18n.getText("PREVIEW_PAGE", [mState.page, oPdf.numPages]);
					var iShown = mState.page;
					return oP.render({ canvasContext: oPage.getContext("2d"), viewport: oView }).promise.then(function () {
						if (that._isCurrent(iToken)) {
							that._pageShown(oWrap, iShown, oView.width, oView.height);
						}
					});
				});
			};
			[["PREVIEW_ZOOM_OUT", "−", 1 / 1.25], ["PREVIEW_ZOOM_IN", "+", 1.25]].forEach(function (a) {
				var oBtn = el("button", "zdhPreviewZoom", a[1]);
				oBtn.type = "button";
				oBtn.setAttribute("aria-label", i18n.getText(a[0]));
				oBtn.title = i18n.getText(a[0]);
				oBtn.onclick = function () {
					mState.scale = Math.min(5, Math.max(0.25, mState.scale * a[2]));
					fnShow();
				};
				oBar.appendChild(oBtn);
			});
			oBar.appendChild(oLabel);
			oDom.appendChild(oBar);
			var oBody = el("div", "zdhPreviewBody");
			oBody.style.display = "flex";
			oBody.appendChild(oThumbs);
			oBody.appendChild(oWrap);
			oDom.appendChild(oBody);

			var iThumbs = Math.min(oPdf.numPages, MAX_THUMBS);
			var pThumbs = Promise.resolve();
			for (var i = 1; i <= iThumbs; i++) {
				pThumbs = pThumbs.then(that._pdfThumb.bind(that, oPdf, i, oThumbs, mState, fnShow, iToken));
			}
			return fnShow().then(function () {
				that.fireLoaded({ kind: "pdf", ok: true, pages: oPdf.numPages });
				return pThumbs;
			});
		});
	};

	DocPreview.prototype._pdfThumb = function (oPdf, iPage, oThumbs, mState, fnShow, iToken) {
		if (!this._isCurrent(iToken)) {
			return null;
		}
		return oPdf.getPage(iPage).then(function (oP) {
			var oView0 = oP.getViewport({ scale: 1 });
			var oView = oP.getViewport({ scale: THUMB_WIDTH / oView0.width });
			var oCanvas = el("canvas", "zdhPreviewThumb");
			oCanvas.width = oView.width;
			oCanvas.height = oView.height;
			oCanvas.tabIndex = 0;
			oCanvas.setAttribute("role", "button");
			oCanvas.setAttribute("aria-label", i18n.getText("PREVIEW_PAGE", [iPage, oPdf.numPages]));
			oCanvas.onclick = oCanvas.onkeydown = function (oEvt) {
				if (oEvt.type === "keydown" && oEvt.key !== "Enter" && oEvt.key !== " ") {
					return;
				}
				mState.page = iPage;
				fnShow();
			};
			oThumbs.appendChild(oCanvas);
			return oP.render({ canvasContext: oCanvas.getContext("2d"), viewport: oView }).promise;
		});
	};

	DocPreview.prototype._renderTiff = function (UTIF, oBuf, iToken) {
		if (!this._isCurrent(iToken)) {
			return;
		}
		var aIfds = UTIF.decode(oBuf);
		if (!aIfds.length) {
			throw new Error("empty tiff");
		}
		var oDom = this._reset();
		var that = this;
		var oFirst = null;
		aIfds.forEach(function (oIfd, i) {
			UTIF.decodeImage(oBuf, oIfd, aIfds);
			var aRgba = UTIF.toRGBA8(oIfd);
			var oCanvas = el("canvas", "zdhPreviewPage");
			oCanvas.width = oIfd.width;
			oCanvas.height = oIfd.height;
			oCanvas.style.maxWidth = "100%";
			oCanvas.setAttribute("aria-label", i18n.getText("PREVIEW_PAGE", [i + 1, aIfds.length]));
			var oCtx = oCanvas.getContext("2d");
			var oImg = oCtx.createImageData(oIfd.width, oIfd.height);
			oImg.data.set(aRgba);
			oCtx.putImageData(oImg, 0, 0);
			// Katman yalnız ilk sayfaya oturur (M4 Ruling: TIFF işareti 1. sayfa).
			if (i === 0) {
				oFirst = that._wrap(oCanvas);
				oDom.appendChild(oFirst);
			} else {
				oDom.appendChild(oCanvas);
			}
		});
		this._pageShown(oFirst, 1, aIfds[0].width, aIfds[0].height);
		this.fireLoaded({ kind: "tiff", ok: true, pages: aIfds.length });
	};

	return DocPreview;
});
