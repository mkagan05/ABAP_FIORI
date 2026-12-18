sap.ui.define([], function () {
	"use strict";

	// LCS tablosu bu boyutu aşarsa (ör. 2000×2000 sözcük) metin bütünüyle değişmiş sayılır.
	var MAX_CELLS = 4000000;

	function tokens(s) {
		return String(s || "").split(/\s+/).filter(Boolean);
	}

	/**
	 * İki dizinin LCS'ye dayalı işlem listesi: [{t, v}], silmeler eklemelerden önce gelir.
	 * @param {any[]} aA eski
	 * @param {any[]} aB yeni
	 * @returns {{t:string, v:any}[]|null} işlemler; tablo çok büyükse null
	 */
	function ops(aA, aB) {
		var iPre = 0, iSuf = 0;
		while (iPre < aA.length && iPre < aB.length && aA[iPre] === aB[iPre]) {
			iPre++;
		}
		while (iSuf < aA.length - iPre && iSuf < aB.length - iPre &&
			aA[aA.length - 1 - iSuf] === aB[aB.length - 1 - iSuf]) {
			iSuf++;
		}
		var a = aA.slice(iPre, aA.length - iSuf), b = aB.slice(iPre, aB.length - iSuf);
		var n = a.length, m = b.length;
		if (n * m > MAX_CELLS) {
			return null;
		}
		// L[i][j] = a[i..], b[j..] için LCS uzunluğu
		var L = [];
		for (var i = n; i >= 0; i--) {
			L[i] = new Uint32Array(m + 1);
			for (var j = m - 1; i < n && j >= 0; j--) {
				L[i][j] = a[i] === b[j] ? L[i + 1][j + 1] + 1 : Math.max(L[i + 1][j], L[i][j + 1]);
			}
		}
		var aOut = aA.slice(0, iPre).map(function (v) { return { t: "=", v: v }; });
		var aDel = [], aIns = [];
		var flush = function () {
			aOut.push.apply(aOut, aDel.concat(aIns));
			aDel = [];
			aIns = [];
		};
		i = 0;
		j = 0;
		while (i < n || j < m) {
			if (i < n && j < m && a[i] === b[j]) {
				flush();
				aOut.push({ t: "=", v: a[i] });
				i++;
				j++;
			} else if (j >= m || (i < n && L[i + 1][j] >= L[i][j + 1])) {
				aDel.push({ t: "-", v: a[i++] });
			} else {
				aIns.push({ t: "+", v: b[j++] });
			}
		}
		flush();
		return aOut.concat(aA.slice(aA.length - iSuf).map(function (v) { return { t: "=", v: v }; }));
	}

	function words(sA, sB) {
		var aA = tokens(sA), aB = tokens(sB);
		var aOps = ops(aA, aB) || aA.map(function (v) { return { t: "-", v: v }; })
			.concat(aB.map(function (v) { return { t: "+", v: v }; }));
		var aParts = [];
		aOps.forEach(function (o) {
			var oLast = aParts[aParts.length - 1];
			if (oLast && oLast.t === o.t) {
				oLast.s += " " + o.v;
			} else {
				aParts.push({ t: o.t, s: o.v });
			}
		});
		return aParts;
	}

	/**
	 * Sözcük düzeyinde metin karşılaştırma (M4 Ruling 9: sürüm karşılaştırma istemcide).
	 * @namespace zdh.lib.textDiff
	 * @public
	 */
	return {
		/**
		 * @param {string} sA eski metin
		 * @param {string} sB yeni metin
		 * @returns {{t:string, s:string}[]} parçalar: "=" ortak, "-" silinen, "+" eklenen
		 */
		words: words,

		/**
		 * Paragraf dizilerini hizalar; karşılıksız silinen/eklenen paragraf çiftleri sözcük düzeyinde karşılaştırılır.
		 * @param {string[]} aA eski paragraflar
		 * @param {string[]} aB yeni paragraflar
		 * @returns {{para:number, parts:object[]}[]} çıktı paragrafları (para 1'den)
		 */
		paragraphs: function (aA, aB) {
			var aParas = (aA || []).map(String), aNew = (aB || []).map(String);
			var aOps = ops(aParas, aNew) || aParas.map(function (v) { return { t: "-", v: v }; })
				.concat(aNew.map(function (v) { return { t: "+", v: v }; }));
			var aOut = [], aDel = [], aIns = [];
			var flush = function () {
				for (var k = 0; k < Math.max(aDel.length, aIns.length); k++) {
					aOut.push(words(k < aDel.length ? aDel[k] : "", k < aIns.length ? aIns[k] : ""));
				}
				aDel = [];
				aIns = [];
			};
			aOps.forEach(function (o) {
				if (o.t === "-") {
					aDel.push(o.v);
				} else if (o.t === "+") {
					aIns.push(o.v);
				} else {
					flush();
					aOut.push(words(o.v, o.v));
				}
			});
			flush();
			return aOut.map(function (aParts, i) {
				return { para: i + 1, parts: aParts };
			});
		}
	};
});
