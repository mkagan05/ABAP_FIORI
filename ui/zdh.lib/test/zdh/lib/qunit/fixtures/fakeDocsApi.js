// OfficeEditor testi: OnlyOffice api.js yerine; her yüklemede sayacı artırır.
(function () {
	"use strict";
	window.__zdhDocsApiLoads = (window.__zdhDocsApiLoads || 0) + 1;
	function DocEditor(sId, oConfig) {
		this.id = sId;
		this.config = oConfig;
		this.destroyed = false;
		window.__zdhDocsApiLast = this;
		var oEvents = oConfig.events || {};
		if (typeof oEvents.onDocumentReady === "function") {
			setTimeout(oEvents.onDocumentReady, 0);
		}
	}
	DocEditor.prototype.destroyEditor = function () {
		this.destroyed = true;
	};
	window.DocsAPI = { DocEditor: DocEditor };
}());
