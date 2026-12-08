sap.ui.define([], function () {
	"use strict";

	// FLP sandbox başlatma (yalnız yerel test). sandbox.js, 1.108'de kabı yalnız genel ad alanına koyar.
	// ui5lint-disable-next-line no-globals
	var oContainer = sap.ushell.Container;
	Promise.resolve(oContainer.createRenderer("fiori2", true)).then(function (oRenderer) {
		oRenderer.placeAt("content");
	});
});
