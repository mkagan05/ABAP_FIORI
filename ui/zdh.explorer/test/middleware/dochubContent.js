// Yalnız yerel test/geliştirme sunucusu için. Gerçek sistemde bu istekleri ZCL_DH_Q_CONTENT karşılar.
// - GET .../VersionContent(...)/Content → örnek PDF (application/pdf)
// - GET .../DocView(DocId=...)          → { DocId, Logged: true }, istek sayılır
// - /test-resources/zdh/explorer/* → /test/* (UI5 1.108 test başlatıcısı)
// - POST .../Document(DocId=...)/...uploadNewVersion → son gövde kaydedilir; FileName "dup" içerir ve
//   gerekçe boşsa ZDH/033 döner (sunucunun mükerrer kuralı)
// - GET .../zui_dh_wf/0001/ (CSRF belirteci) ve POST .../FlowInstance/...startFlow → gövde kaydedilir; aynı belge
//   ikinci kez başlatılırsa ZDH_MSG/089 döner (sunucunun "açık akış var" kuralı)
// - GET /__dochub_test/counts           → { docView: { <DocId>: n }, newVersion: [gövdeler], startFlow: [gövdeler] };
//   POST /__dochub_test/reset sayaçları sıfırlar
// - GET .../test/fakeOnlyOffice/api.js → zdh.main'in sahte OnlyOffice'i (editOnline'ın ApiUrl'i; M4)
"use strict";
const fs = require("fs");
const path = require("path");

module.exports = function () {
	const fakeOO = path.join(__dirname, "../../../zdh.main/webapp/test/fakeOnlyOffice/api.js");
	const pdf = fs.readFileSync(path.join(__dirname, "../../../zdh.lib/test/zdh/lib/qunit/fixtures/two-pages.pdf"));
	const WF = "/sap/opu/odata4/sap/zui_dh_wf_o4/srvd/sap/zui_dh_wf/0001/";
	let counts = { docView: {}, newVersion: [], startFlow: [] };
	return function (req, res, next) {
		// UI5 1.108 test başlatıcısı test modüllerini /test-resources/<ad alanı>/ altında arar;
		// uygulama projelerinde bu yol webapp/test'tir.
		if (req.url.startsWith("/test-resources/zdh/explorer/")) {
			req.url = req.url.replace("/test-resources/zdh/explorer/", "/test/");
		}
		const url = decodeURIComponent(req.url);
		if (url.startsWith("/__dochub_test/reset")) {
			counts = { docView: {}, newVersion: [], startFlow: [] };
			res.end("{}");
			return;
		}
		if (url.startsWith("/__dochub_test/counts")) {
			res.setHeader("Content-Type", "application/json");
			res.end(JSON.stringify(counts));
			return;
		}
		if (req.method === "GET" && url.split("?")[0].endsWith("/test/fakeOnlyOffice/api.js")) {
			res.setHeader("Content-Type", "application/javascript");
			res.end(fs.readFileSync(fakeOO));
			return;
		}
		if (req.method === "GET" && /\/VersionContent\([^)]*\)\/Content/.test(url)) {
			res.setHeader("Content-Type", "application/pdf");
			res.end(pdf);
			return;
		}
		if (url.startsWith(WF)) {
			res.setHeader("Content-Type", "application/json;odata.metadata=minimal");
			res.setHeader("OData-Version", "4.0");
			if (req.method === "GET") {
				res.setHeader("x-csrf-token", "test-token");
				res.end("{}");
				return;
			}
			const chunks = [];
			req.on("data", (c) => chunks.push(c));
			req.on("end", () => {
				const body = JSON.parse(Buffer.concat(chunks).toString("utf8") || "{}");
				if (!/\/FlowInstance\/[\w.]*startFlow$/.test(url)) {
					res.statusCode = 404;
					res.end("{}");
					return;
				}
				if (counts.startFlow.some((o) => o.DocId === body.DocId)) {
					res.statusCode = 400;
					res.end(JSON.stringify({ error: { code: "ZDH_MSG/089", message: "The document already has an open flow" } }));
					return;
				}
				counts.startFlow.push(body);
				res.statusCode = 204;
				res.end();
			});
			return;
		}
		const nv = req.method === "POST" && /\/Document\(DocId=([0-9a-fA-F-]{36})\)\/[\w.]*uploadNewVersion$/.exec(url);
		if (nv) {
			const chunks = [];
			req.on("data", (c) => chunks.push(c));
			req.on("end", () => {
				const body = JSON.parse(Buffer.concat(chunks).toString("utf8") || "{}");
				counts.newVersion.push(Object.assign({ DocId: nv[1] }, body));
				res.setHeader("Content-Type", "application/json;odata.metadata=minimal");
				res.setHeader("OData-Version", "4.0");
				if (/dup/i.test(body.FileName || "") && !body.DupReason) {
					res.statusCode = 400;
					res.end(JSON.stringify({ error: { code: "ZDH/033", message: "Duplicate reason is required" } }));
					return;
				}
				res.end(JSON.stringify({ "@odata.context": "$metadata#Document/$entity", DocId: nv[1] }));
			});
			return;
		}
		if (req.method === "POST" && url.endsWith("/$batch")) {
			// fe-mockserver'ın $filter ayrıştırıcısı dize içindeki ':' karakterini kaldıramıyor (SAP Gateway kaldırır).
			// Yalnız testte: IndexFilter koşulu, tüm sahte satırların sağladığı eşdeğer bir koşulla değiştirilir.
			const chunks = [];
			req.on("data", (c) => chunks.push(c));
			req.on("end", () => {
				const body = Buffer.concat(chunks).toString("utf8")
					.replace(/IndexFilter(%20| )eq(%20| )(%27|')(?:(?!%27|').)*(%27|')/g, "IndexFilter$1ne$2$3~$4");
				counts.indexFilterRewrites = (counts.indexFilterRewrites || 0) + (body.includes("IndexFilter") ? 1 : 0);
				req.body = Buffer.from(body, "utf8");
				req._body = true;
				next();
			});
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
