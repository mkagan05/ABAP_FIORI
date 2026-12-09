// Yerel test: kardeş uygulamaların webapp klasörlerini /apps/<ad>/ altında sunar
// (ABAP'ta her uygulama kendi BSP yolunda; kabuk yolu Component.js'te seçer).
const path = require("path");
const fs = require("fs");
const MIME = { ".js": "application/javascript", ".json": "application/json", ".xml": "application/xml",
	".properties": "text/plain; charset=ISO-8859-1", ".css": "text/css", ".html": "text/html" };
module.exports = function () {
	const root = path.resolve(__dirname, "../../..");
	return function (req, res, next) {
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
