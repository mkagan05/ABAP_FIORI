// Yalnız yerel test sunucusu: UI5 1.108 test başlatıcısı test modüllerini /test-resources/<ad alanı>/ altında arar;
// uygulama projelerinde bu yol webapp/test'tir.
"use strict";
module.exports = function () {
	return function (req, res, next) {
		if (req.url.startsWith("/test-resources/zdh/cabinet/")) {
			req.url = req.url.replace("/test-resources/zdh/cabinet/", "/test/");
		}
		next();
	};
};
