// Yalnız yerel test/geliştirme: OnlyOffice Document Server'ın api.js'inin yerine geçer (M4 Task 7).
// window.DocsAPI.DocEditor(id, config) kaba "OnlyOffice · <başlık> · <kip>" yazar; destroyEditor kabı boşaltır.
// Testler son düzenleyiciyi window.__fakeOnlyOffice ile görür; events.onDocumentReady hemen çağrılır.
(function () {
	"use strict";
	function DocEditor(sId, oConfig) {
		var oHost = document.getElementById(sId);
		var oCfg = oConfig || {};
		var sTitle = (oCfg.document && oCfg.document.title) || "";
		var sMode = (oCfg.editorConfig && oCfg.editorConfig.mode) || "view";
		this.id = sId;
		this.config = oCfg;
		this.destroyed = false;
		if (oHost) {
			var oBox = document.createElement("div");
			oBox.className = "zdhFakeOnlyOffice";
			oBox.setAttribute("data-mode", sMode);
			oBox.textContent = "OnlyOffice · " + sTitle + " · " + sMode;
			oHost.appendChild(oBox);
		}
		window.__fakeOnlyOffice = this;
		var oEvents = oCfg.events || {};
		if (typeof oEvents.onAppReady === "function") {
			oEvents.onAppReady();
		}
		if (typeof oEvents.onDocumentReady === "function") {
			oEvents.onDocumentReady();
		}
	}
	DocEditor.prototype.destroyEditor = function () {
		var oHost = document.getElementById(this.id);
		if (oHost) {
			oHost.innerHTML = "";
		}
		this.destroyed = true;
	};
	window.DocsAPI = { DocEditor: DocEditor };
}());
