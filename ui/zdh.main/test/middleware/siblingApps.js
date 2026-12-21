// Yerel test: kardeş uygulamaların webapp klasörlerini /apps/<ad>/ altında sunar
// (ABAP'ta her uygulama kendi BSP yolunda; kabuk yolu Component.js'te seçer).
const path = require("path");
const fs = require("fs");
const MIME = { ".js": "application/javascript", ".json": "application/json", ".xml": "application/xml",
	".properties": "text/plain; charset=ISO-8859-1", ".css": "text/css", ".html": "text/html" };
module.exports = function () {
	const root = path.resolve(__dirname, "../../..");
	return function (req, res, next) {
		// Sahte sunucunun $filter ayrıştırıcısı dize değerinde " kabul etmez; SearchResult IndexFilter JSON taşır
		// (ZCL_DH_SEARCH), WfTry Vars JSON taşır (ZCL_DH_WF_TRY_Q). " yerine ″ (U+2033) konur, sahte işleyiciler
		// geri çevirir. Yalnız doğrudan (toplu olmayan, $direct) istekler.
		const q = req.url.indexOf("?");
		if (q > 0 && /\/(SearchResult|WfTry)\?/.test(req.url)) {
			const p = new URLSearchParams(req.url.slice(q + 1));
			const f = p.get("$filter");
			if (f && f.indexOf("\"") >= 0) {
				p.set("$filter", f.replace(/"/g, "\u2033"));
				req.url = req.url.slice(0, q + 1) + p.toString().replace(/\+/g, "%20");
			}
		}
		// UI5 1.108 test başlatıcısı test modüllerini /test-resources/<ad alanı>/ altında arar.
		if (req.url.startsWith("/test-resources/zdh/main/")) {
			req.url = req.url.replace("/test-resources/zdh/main/", "/test/");
			return next();
		}
		const m = /^\/apps\/(zdh\.[a-z]+)\/(.*?)(\?.*)?$/.exec(req.url);
		if (!m) { return next(); }
		const file = path.join(root, m[1], "webapp", m[2]);
		if (!file.startsWith(path.join(root, m[1], "webapp")) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
			res.statusCode = 404; return res.end();
		}
		res.setHeader("Content-Type", MIME[path.extname(file)] || "application/octet-stream");
		fs.createReadStream(file).pipe(res);
	};
};
