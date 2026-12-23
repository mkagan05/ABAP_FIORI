/*!
 * DocHub ortak UI5 kütüphanesi
 */
sap.ui.define([
	"sap/ui/core/Core",
	"sap/ui/core/library",
	"sap/m/library"
], function (Core) {
	"use strict";

	// Üçüncü taraf betikler UI5 modülü değildir: yükleyici onları global değişkenleriyle sarar.
	// pdf.js ESM olduğundan shim gerekmez; DocPreview dinamik import ile yükler.
	sap.ui.loader.config({
		shim: {
			"zdh/lib/thirdparty/echarts/echarts.min": { amd: false, exports: "echarts" },
			"zdh/lib/thirdparty/pako/pako_inflate.min": { amd: false, exports: "pako" },
			"zdh/lib/thirdparty/utif/UTIF": {
				amd: false, exports: "UTIF", deps: ["zdh/lib/thirdparty/pako/pako_inflate.min"]
			},
			"zdh/lib/thirdparty/uppy/uppy.min": { amd: false, exports: "Uppy" },
			"zdh/lib/thirdparty/pdflib/pdf-lib.min": { amd: false, exports: "PDFLib" },
			"zdh/lib/thirdparty/uppy/locales/en_US.min": { amd: false, deps: ["zdh/lib/thirdparty/uppy/uppy.min"] },
			"zdh/lib/thirdparty/uppy/locales/tr_TR.min": { amd: false, deps: ["zdh/lib/thirdparty/uppy/uppy.min"] },
			"zdh/lib/thirdparty/uppy/locales/ru_RU.min": { amd: false, deps: ["zdh/lib/thirdparty/uppy/uppy.min"] },
			"zdh/lib/thirdparty/uppy/locales/uz_UZ.min": { amd: false, deps: ["zdh/lib/thirdparty/uppy/uppy.min"] }
		}
	});

	/**
	 * DocHub ortak kütüphanesi.
	 * @namespace
	 * @alias zdh.lib
	 * @public
	 */
	// ui5lint-disable-next-line no-deprecated-api -- hedef sürüm 1.108: Lib.init 1.118'de geldi
	var thisLib = Core.initLibrary({
		name: "zdh.lib",
		version: "${version}",
		dependencies: ["sap.ui.core", "sap.m"],
		types: [],
		interfaces: [],
		controls: ["zdh.lib.EChart", "zdh.lib.DocPreview", "zdh.lib.Uploader", "zdh.lib.KpiTile", "zdh.lib.Timeline",
			"zdh.lib.MarkupLayer", "zdh.lib.OfficeEditor"],
		elements: ["zdh.lib.TimelineItem"],
		noLibraryCSS: false
	});

	return thisLib;
});
