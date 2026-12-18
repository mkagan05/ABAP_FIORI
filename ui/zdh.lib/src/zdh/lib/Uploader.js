sap.ui.define([
	"sap/ui/core/Control",
	"sap/ui/dom/includeStylesheet",
	"./uploadRules",
	"./i18n"
], function (Control, includeStylesheet, uploadRules, i18n) {
	"use strict";

	var mUppyLocale = { tr: "tr_TR", ru: "ru_RU", uz: "uz_UZ" };
	var bCssLoaded = false;

	/**
	 * Uppy Dashboard sarmalayıcısı. Dosyaları kendisi göndermez: uygulama submit() ile filesReady alır
	 * ve içeriği OData V4 bağlamında (LOB PUT) gönderir.
	 * @class
	 * @extends sap.ui.core.Control
	 * @alias zdh.lib.Uploader
	 * @public
	 */
	var Uploader = Control.extend("zdh.lib.Uploader", {
		metadata: {
			library: "zdh.lib",
			properties: {
				/** Sunucudaki Config'ten gelir */
				maxFileSizeMb: { type: "int", defaultValue: 100 },
				/** Virgüllü uzantı listesi; sunucudaki Config'ten gelir */
				allowedExtensions: { type: "string", defaultValue: "pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg" },
				height: { type: "sap.ui.core.CSSSize", defaultValue: "360px" }
			},
			events: {
				/** files: [{ file: Blob, name, size, type }] */
				filesReady: { parameters: { files: { type: "object[]" } } },
				/** Seçili dosya sayısı değişti (eklendi, silindi, temizlendi) */
				filesChanged: { parameters: { count: { type: "int" } } },
				fileRejected: {
					parameters: { name: { type: "string" }, code: { type: "string" }, message: { type: "string" } }
				}
			}
		},

		renderer: {
			apiVersion: 2,
			render: function (oRm, oControl) {
				oRm.openStart("div", oControl);
				oRm.class("zdhUploader");
				oRm.openEnd();
				oRm.close("div");
			}
		}
	});

	Uploader.prototype.init = function () {
		var that = this;
		this._pReady = new Promise(function (resolve, reject) {
			that._fnReady = resolve;
			that._fnFail = reject;
		});
		// Uppy'nin DOM'u yeniden çizimde kaybolmasın diye kalıcı bir taşıyıcıda tutulur.
		this._oHost = document.createElement("div");
	};

	/**
	 * @returns {Promise} Uppy hazır olduğunda çözülür
	 * @public
	 */
	Uploader.prototype.ready = function () {
		return this._pReady;
	};

	Uploader.prototype.onAfterRendering = function () {
		this.getDomRef().appendChild(this._oHost);
		if (this._bStarted) {
			return;
		}
		this._bStarted = true;
		if (!bCssLoaded) {
			includeStylesheet(sap.ui.require.toUrl("zdh/lib/thirdparty/uppy/uppy.min.css"));
			bCssLoaded = true;
		}
		var sLang = (i18n.language() || "en").toLowerCase().slice(0, 2);
		var sLocale = mUppyLocale[sLang] || "en_US";
		var that = this;
		sap.ui.require([
			"zdh/lib/thirdparty/uppy/uppy.min",
			"zdh/lib/thirdparty/uppy/locales/" + sLocale + ".min"
		], function (Uppy) {
			if (that.isDestroyed()) {
				return;
			}
			that._createUppy(Uppy, Uppy.locales && Uppy.locales[sLocale]);
			that._fnReady();
		}, this._fnFail);
	};

	Uploader.prototype._createUppy = function (Uppy, oLocale) {
		var that = this;
		this._oUppy = new Uppy.Uppy({
			id: this.getId(),
			autoProceed: false,
			locale: oLocale,
			onBeforeFileAdded: function (oFile) {
				return that._accept(oFile);
			}
		});
		var fnChanged = function () {
			that._changed();
		};
		this._oUppy.on("file-added", fnChanged);
		this._oUppy.on("file-removed", fnChanged);
		this._oUppy.use(Uppy.Dashboard, {
			inline: true,
			target: this._oHost,
			height: this.getHeight(),
			width: "100%",
			hideUploadButton: true,
			proudlyDisplayPoweredByUppy: false,
			note: uploadRules.note(this.getAllowedExtensions(), this.getMaxFileSizeMb())
		});
	};

	Uploader.prototype._accept = function (oFile) {
		var oRes = uploadRules.check({ name: oFile.name, size: oFile.size || (oFile.data && oFile.data.size) || 0 }, {
			maxFileSizeMb: this.getMaxFileSizeMb(),
			allowedExtensions: this.getAllowedExtensions()
		});
		if (!oRes) {
			return true;
		}
		var sMsg = uploadRules.message(oRes, this.getAllowedExtensions());
		this._oUppy.info(sMsg, "error", 5000);
		this.fireFileRejected({ name: oFile.name, code: oRes.code, message: sMsg });
		return false;
	};

	/**
	 * Programla dosya ekler (sürükle-bırak dışındaki kaynaklar ve testler için).
	 * @param {File} oFile dosya
	 * @returns {boolean} eklendi mi
	 * @public
	 */
	Uploader.prototype.addFile = function (oFile) {
		var iBefore = this._oUppy.getFiles().length;
		try {
			this._oUppy.addFile({ name: oFile.name, type: oFile.type, data: oFile, source: "Local" });
		} catch (e) {
			return false;
		}
		return this._oUppy.getFiles().length > iBefore;
	};

	/**
	 * @returns {{file: Blob, name: string, size: number, type: string}[]} seçili dosyalar
	 * @public
	 */
	Uploader.prototype.getFiles = function () {
		return this._oUppy ? this._oUppy.getFiles().map(function (oF) {
			return { file: oF.data, name: oF.name, size: oF.size, type: oF.type };
		}) : [];
	};

	/**
	 * Seçili dosyaları filesReady olayıyla uygulamaya verir.
	 * @public
	 */
	Uploader.prototype.submit = function () {
		this.fireFilesReady({ files: this.getFiles() });
	};

	/**
	 * Seçimi temizler.
	 * @public
	 */
	Uploader.prototype.reset = function () {
		if (this._oUppy) {
			this._bResetting = true;
			try {
				this._oUppy.cancelAll();
			} finally {
				this._bResetting = false;
			}
			this._changed();
		}
	};

	/** filesChanged yalnız sayı değişince; temizlerken bir kez. */
	Uploader.prototype._changed = function () {
		var iCount = this.getFiles().length;
		if (this._bResetting || iCount === this._iLastCount) {
			return;
		}
		this._iLastCount = iCount;
		this.fireFilesChanged({ count: iCount });
	};

	/** Ayarlar sunucudan sonradan gelebilir: Uppy notu güncellenir (kurallar her eklemede canlı okunur). */
	Uploader.prototype.setMaxFileSizeMb = function (iMb) {
		this.setProperty("maxFileSizeMb", iMb, true);
		this._refreshNote();
		return this;
	};

	Uploader.prototype.setAllowedExtensions = function (sExt) {
		this.setProperty("allowedExtensions", sExt, true);
		this._refreshNote();
		return this;
	};

	Uploader.prototype._refreshNote = function () {
		var oDashboard = this._oUppy && this._oUppy.getPlugin("Dashboard");
		if (oDashboard) {
			oDashboard.setOptions({ note: uploadRules.note(this.getAllowedExtensions(), this.getMaxFileSizeMb()) });
		}
	};

	Uploader.prototype.exit = function () {
		if (this._oUppy) {
			this._oUppy.destroy();
			this._oUppy = null;
		}
		this._oHost = null;
	};

	return Uploader;
});
