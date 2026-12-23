sap.ui.define([], function () {
	"use strict";

	// Code 128 desenleri: çubuk/boşluk genişlikleri (modül), değer sırasıyla; 106 bitiş (7 öğe, 13 modül).
	var PATTERNS = ("212222 222122 222221 121223 121322 131222 122213 122312 132212 221213 " +
		"221312 231212 112232 122132 122231 113222 123122 123221 223211 221132 " +
		"221231 213212 223112 312131 311222 321122 321221 312212 322112 322211 " +
		"212123 212321 232121 111323 131123 131321 112313 132113 132311 211313 " +
		"231113 231311 112133 112331 132131 113123 113321 133121 313121 211331 " +
		"231131 213113 213311 213131 311123 311321 331121 312113 312311 332111 " +
		"314111 221411 431111 111224 111422 121124 121421 141122 141221 112214 " +
		"112412 122114 122411 142112 142211 241211 221114 413111 241112 134111 " +
		"111242 121142 121241 114212 124112 124211 411212 421112 421211 212141 " +
		"214121 412121 111143 111341 131141 114113 114311 411113 411311 113141 " +
		"114131 311141 411131 211412 211214 211232 2331112").split(" ");
	var START_B = 104;
	var STOP = 106;
	var QUIET = 10;

	/**
	 * Evrak etiketi için Code 128-B (plan M5 Ruling 10). Yalnız ASCII 32–126.
	 * @namespace zdh.lib.barcode128
	 */
	return {
		/**
		 * @param {string} sText etiket metni
		 * @returns {number[]} kod değerleri: 104, veri, sağlama ((104 + Σ değer × sıra) mod 103), 106
		 */
		encode: function (sText) {
			var s = String(sText == null ? "" : sText);
			var aCodes = [START_B];
			var iSum = START_B;
			for (var i = 0; i < s.length; i++) {
				var c = s.charCodeAt(i);
				if (c < 32 || c > 126) {
					throw new Error("Code 128-B: desteklenmeyen karakter '" + s[i] + "'");
				}
				aCodes.push(c - 32);
				iSum += (c - 32) * (i + 1);
			}
			aCodes.push(iSum % 103, STOP);
			return aCodes;
		},

		/**
		 * @param {string} sText etiket metni
		 * @param {{height: number, moduleWidth: number}} [oOpt] yükseklik ve modül genişliği (px)
		 * @returns {string} SVG (iki yanda 10 modül sessiz bölge)
		 */
		svg: function (sText, oOpt) {
			var iH = (oOpt && oOpt.height) || 50;
			var iM = (oOpt && oOpt.moduleWidth) || 2;
			var aRects = [];
			var x = QUIET;
			this.encode(sText).forEach(function (iCode) {
				PATTERNS[iCode].split("").forEach(function (sW, j) {
					var w = Number(sW);
					if (j % 2 === 0) {
						aRects.push('<rect x="' + x * iM + '" y="0" width="' + w * iM + '" height="' + iH + '"/>');
					}
					x += w;
				});
			});
			var iW = (x + QUIET) * iM;
			return '<svg xmlns="http://www.w3.org/2000/svg" width="' + iW + '" height="' + iH +
				'" viewBox="0 0 ' + iW + " " + iH + '" shape-rendering="crispEdges" style="background:#fff"><g fill="#000">' + aRects.join("") + "</g></svg>";
		}
	};
});
