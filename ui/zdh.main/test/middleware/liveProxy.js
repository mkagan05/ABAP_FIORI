// Canlı önizleme: /sap/* isteklerini Fiori ön uç sunucusuna (hub) iletir. Ek paket gerektirmez.
// Adres ve istemci ortam değişkeninden gelir; kullanıcı adı/parola hiçbir yere yazılmaz:
// tarayıcı SAP'nin giriş penceresini gösterir, bilgi yalnız istek başlığında SAP'ye gider.
//   DOCHUB_ABAP_URL    ör. https://fiori.sirket.local:44300
//   DOCHUB_ABAP_CLIENT ör. 100
// Kurum içi sertifika için: NODE_EXTRA_CA_CERTS=<kök sertifika .pem/.crt> (TLS doğrulaması kapatılmaz).
const http = require("http");
const https = require("https");

module.exports = function () {
	const base = process.env.DOCHUB_ABAP_URL;
	if (!base) {
		throw new Error("DOCHUB_ABAP_URL tanımlı değil (ör. https://fiori.sirket.local:44300)");
	}
	const target = new URL(base);
	const client = process.env.DOCHUB_ABAP_CLIENT || "";
	const lib = target.protocol === "https:" ? https : http;
	return function (req, res, next) {
		if (!req.url.startsWith("/sap/")) { return next(); }
		let path = req.url;
		if (client && !/[?&]sap-client=/.test(path)) {
			path += (path.indexOf("?") >= 0 ? "&" : "?") + "sap-client=" + encodeURIComponent(client);
		}
		const headers = Object.assign({}, req.headers, { host: target.host });
		if (headers.origin) { headers.origin = target.origin; }
		if (headers.referer) { headers.referer = target.origin + "/"; }
		const pReq = lib.request({
			protocol: target.protocol, hostname: target.hostname, port: target.port || undefined,
			method: req.method, path: path, headers: headers
		}, function (pRes) {
			const h = Object.assign({}, pRes.headers);
			// Çerezler localhost'ta (http) geçerli olsun: Domain/Secure/SameSite=None atılır.
			if (h["set-cookie"]) {
				h["set-cookie"] = h["set-cookie"].map(function (c) {
					return c.replace(/;\s*Domain=[^;]*/ig, "").replace(/;\s*Secure/ig, "").replace(/;\s*SameSite=None/ig, "");
				});
			}
			if (h.location && h.location.indexOf(target.origin) === 0) {
				h.location = h.location.slice(target.origin.length) || "/";
			}
			res.writeHead(pRes.statusCode, h);
			pRes.pipe(res);
		});
		pReq.on("error", function (e) {
			res.statusCode = 502;
			res.setHeader("Content-Type", "text/plain; charset=utf-8");
			res.end("DocHub canli vekil hatasi: " + e.message);
		});
		req.pipe(pReq);
	};
};
