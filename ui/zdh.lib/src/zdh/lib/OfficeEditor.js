sap.ui.define([
	"sap/ui/core/Control"
], function (Control) {
	"use strict";

	// Betik adresi → yükleme sözü; başarısız yükleme önbellekten çıkar, yeniden denenebilir.
	var mScripts = {};

	function loadScript(sUrl) {
		if (!mScripts[sUrl]) {
			mScripts[sUrl] = new Promise(function (resolve, reject) {
				var oScript = document.createElement("script");
				oScript.src = sUrl;
				oScript.async = true;
				oScript.onload = function () {
					if (window.DocsAPI && typeof window.DocsAPI.DocEditor === "function") {
						resolve(window.DocsAPI);
					} else {
						reject(new Error("DocsAPI not found: " + sUrl));
					}
				};
				oScript.onerror = function () {
					reject(new Error("Script not loaded: " + sUrl));
				};
				document.head.appendChild(oScript);
			}).catch(function (oErr) {
				delete mScripts[sUrl];
				throw oErr;
			});
		}
		return mScripts[sUrl];
	}

	/**
	 * OnlyOffice Document Server düzenleyicisini barındırır. Yapılandırma (imzalı JWT dahil)
	 * sunucudan gelir ve değiştirilmeden DocsAPI.DocEditor'a geçirilir; yalnız olaylar eklenir.
	 * @class
	 * @extends sap.ui.core.Control
	 * @alias zdh.lib.OfficeEditor
	 * @public
	 */
	var OfficeEditor = Control.extend("zdh.lib.OfficeEditor", {
		metadata: {
			library: "zdh.lib",
			properties: {
				/** Document Server'ın web-apps/apps/api/documents/api.js adresi */
				apiUrl: { type: "string" },
				/** DocsAPI yapılandırması (document, documentType, editorConfig, token) */
				config: { type: "object" },
				height: { type: "sap.ui.core.CSSSize", defaultValue: "100%" }
			},
			events: {
				ready: {},
				error: { parameters: { message: { type: "string" } } },
				requestClose: {}
			}
		},

		renderer: {
			apiVersion: 2,
			render: function (oRm, oControl) {
				oRm.openStart("div", oControl);
				oRm.class("zdhOfficeEditor");
				oRm.style("height", oControl.getHeight());
				oRm.openEnd();
				oRm.openStart("div", oControl.getId() + "-host");
				oRm.style("height", "100%");
				oRm.openEnd();
				oRm.close("div");
				oRm.close("div");
			}
		}
	});

	// Açık düzenleyici yeniden çizimde iframe'ini yitirir: adres/yapılandırma yalnız open() ile uygulanır.
	OfficeEditor.prototype.setApiUrl = function (s) {
		return this.setProperty("apiUrl", s, true);
	};
	OfficeEditor.prototype.setConfig = function (o) {
		return this.setProperty("config", o, true);
	};

	/**
	 * Betiği (bir kez) yükler ve düzenleyiciyi açar; açık olanı önce kapatır.
	 * @returns {Promise<void>} betik yüklenemez veya DocsAPI yoksa reddedilir (error olayıyla)
	 * @public
	 */
	OfficeEditor.prototype.open = function () {
		var that = this;
		var iToken = this._iOpen = (this._iOpen || 0) + 1;
		return loadScript(this.getApiUrl()).then(function (DocsAPI) {
			if (that.isDestroyed() || iToken !== that._iOpen) {
				return;
			}
			if (!that.getDomRef()) {
				throw new Error("OfficeEditor not rendered");
			}
			that.close();
			var oHost = document.getElementById(that.getId() + "-host");
			var oInner = document.createElement("div");
			oInner.id = that.getId() + "-doc" + iToken;
			oHost.appendChild(oInner);
			that._oEditor = new DocsAPI.DocEditor(oInner.id, that._config());
		}).catch(function (oErr) {
			if (!that.isDestroyed()) {
				that.fireError({ message: oErr.message });
			}
			throw oErr;
		});
	};

	OfficeEditor.prototype._config = function () {
		var that = this;
		var oCfg = Object.assign({}, this.getConfig());
		var oOwn = oCfg.events || {};
		var call = function (sName, oArg) {
			if (typeof oOwn[sName] === "function") {
				oOwn[sName](oArg);
			}
		};
		oCfg.events = Object.assign({}, oOwn, {
			onDocumentReady: function (e) {
				call("onDocumentReady", e);
				that.fireReady();
			},
			onError: function (e) {
				call("onError", e);
				var d = (e && e.data) || {};
				that.fireError({ message: (d.errorDescription || "OnlyOffice") + (d.errorCode !== undefined ? " (" + d.errorCode + ")" : "") });
			},
			onRequestClose: function (e) {
				call("onRequestClose", e);
				that.fireRequestClose();
			}
		});
		return oCfg;
	};

	/**
	 * Düzenleyiciyi kapatır (destroyEditor); değişiklikleri OnlyOffice geri çağrıyla kaydeder.
	 * @public
	 */
	OfficeEditor.prototype.close = function () {
		if (this._oEditor) {
			try {
				this._oEditor.destroyEditor();
			} finally {
				this._oEditor = null;
				var oHost = document.getElementById(this.getId() + "-host");
				if (oHost) {
					oHost.textContent = "";
				}
			}
		}
	};

	OfficeEditor.prototype.exit = function () {
		this.close();
	};

	return OfficeEditor;
});
