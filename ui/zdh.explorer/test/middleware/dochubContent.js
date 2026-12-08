// Yalnız yerel test/geliştirme sunucusu için. Gerçek sistemde bu istekleri ZCL_DH_Q_CONTENT karşılar.
// - GET .../VersionContent(...)/Content → örnek PDF (application/pdf)
// - GET .../DocView(DocId=...)          → { DocId, Logged: true }, istek sayılır
// - /test-resources/zdh/explorer/* → /test/* (UI5 1.108 test başlatıcısı)
// - GET /__dochub_test/counts           → { docView: { <DocId>: n } }; POST /__dochub_test/reset sayaçları sıfırlar
"use strict";
const fs = require("fs");
const path = require("path");

module.exports = function () {
	const pdf = fs.readFileSync(path.join(__dirname, "../../../zdh.lib/test/zdh/lib/qunit/fixtures/two-pages.pdf"));
	let counts = { docView: {} };
	return function (req, res, next) {
		// UI5 1.108 test başlatıcısı test modüllerini /test-resources/<ad alanı>/ altında arar;
		// uygulama projelerinde bu yol webapp/test'tir.
		if (req.url.startsWith("/test-resources/zdh/explorer/")) {
			req.url = req.url.replace("/test-resources/zdh/explorer/", "/test/");
		}
		const url = decodeURIComponent(req.url);
		if (url.startsWith("/__dochub_test/reset")) {
			counts = { docView: {} };
			res.end("{}");
			return;
		}
		if (url.startsWith("/__dochub_test/counts")) {
			res.setHeader("Content-Type", "application/json");
			res.end(JSON.stringify(counts));
			return;
		}
		if (req.method === "GET" && /\/VersionContent\([^)]*\)\/Content/.test(url)) {
			res.setHeader("Content-Type", "application/pdf");
			res.end(pdf);
			return;
		}
		const m = req.method === "GET" && /\/DocView\((?:DocId=)?([0-9a-fA-F-]{36})\)/.exec(url);
		if (m) {
			counts.docView[m[1]] = (counts.docView[m[1]] || 0) + 1;
			res.setHeader("Content-Type", "application/json;odata.metadata=minimal");
			res.setHeader("OData-Version", "4.0");
			res.end(JSON.stringify({ "@odata.context": "$metadata#DocView/$entity", DocId: m[1], Logged: true }));
			return;
		}
		next();
	};
};
