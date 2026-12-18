sap.ui.define(function () {
	"use strict";
	return {
		name: "zdh.lib QUnit",
		defaults: {
			qunit: { version: 2 },
			sinon: false,
			ui5: { libs: "sap.m,zdh.lib", theme: "sap_horizon", language: "en" },
			loader: { paths: { "zdh/lib/test": "test-resources/zdh/lib/qunit" } },
			coverage: { only: "zdh/lib/", never: "zdh/lib/thirdparty/" }
		},
		tests: {
			formatter: { title: "formatter" },
			EChart: { title: "EChart" },
			DocPreview: { title: "DocPreview" },
			DocPreviewFiles: { title: "DocPreview gerçek dosyalar" },
			Uploader: { title: "Uploader" },
			ODataHttp: { title: "ODataHttp" },
			AppNav: { title: "AppNav" },
			i18n: { title: "i18n" },
			style: { title: "MAKİ stili" },
			pill: { title: "pill" },
			chartOptions: { title: "chartOptions" },
			KpiTile: { title: "KpiTile" },
			Timeline: { title: "Timeline" },
			ShareDialog: { title: "ShareDialog" },
			flowTimeline: { title: "flowTimeline" },
			markupGeom: { title: "markupGeom" },
			MarkupLayer: { title: "MarkupLayer" },
			markupPdf: { title: "markupPdf (pdf-lib)" },
			barcode128: { title: "barcode128" },
			OfficeEditor: { title: "OfficeEditor" },
			textDiff: { title: "textDiff" },
			ZipDownload: { title: "ZipDownload" },
			LetterFill: { title: "LetterFill" }
		}
	};
});
