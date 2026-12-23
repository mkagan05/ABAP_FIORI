sap.ui.define(["sap/ui/core/format/DateFormat"], function (DateFormat) {
	"use strict";

	var MAX_POINTS = 500;

	function round(f) {
		return Math.round(f * 1e6) / 1e6;
	}
	function clamp(f) {
		return Math.min(1, Math.max(0, f));
	}
	// Noktanın [a, b] doğru parçasına uzaklığı
	function dist(p, a, b) {
		var dx = b[0] - a[0], dy = b[1] - a[1];
		var l2 = dx * dx + dy * dy;
		if (!l2) {
			return Math.hypot(p[0] - a[0], p[1] - a[1]);
		}
		var t = Math.max(0, Math.min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / l2));
		return Math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy);
	}
	// Ramer–Douglas–Peucker (yinelemeli, yığın taşmasız)
	function rdp(aPts, fTol) {
		var aKeep = new Array(aPts.length).fill(false);
		aKeep[0] = aKeep[aPts.length - 1] = true;
		var aStack = [[0, aPts.length - 1]];
		while (aStack.length) {
			var r = aStack.pop(), fMax = 0, iMax = -1;
			for (var i = r[0] + 1; i < r[1]; i++) {
				var f = dist(aPts[i], aPts[r[0]], aPts[r[1]]);
				if (f > fMax) {
					fMax = f;
					iMax = i;
				}
			}
			if (iMax > 0 && fMax > fTol) {
				aKeep[iMax] = true;
				aStack.push([r[0], iMax], [iMax, r[1]]);
			}
		}
		return aPts.filter(function (p, i) { return aKeep[i]; });
	}

	/**
	 * İşaret geometrisi: tüm konumlar sayfa boyutuna oranla (0–1) tutulur, böylece
	 * yakınlaştırmadan ve çıktının sayfa biriminden bağımsızdır.
	 * @namespace zdh.lib.markupGeom
	 * @public
	 */
	return {
		MAX_POINTS: MAX_POINTS,

		/**
		 * @param {{x:number,y:number}} oPt piksel konumu
		 * @param {{width:number,height:number}} oBox sayfa kutusu
		 * @returns {{x:number,y:number}} oran
		 */
		toRatio: function (oPt, oBox) {
			return { x: round(oPt.x / oBox.width), y: round(oPt.y / oBox.height) };
		},

		/**
		 * @param {{x:number,y:number}} oPt oran
		 * @param {{width:number,height:number}} oBox sayfa kutusu
		 * @returns {{x:number,y:number}} piksel/birim konumu
		 */
		fromRatio: function (oPt, oBox) {
			return { x: round(oPt.x * oBox.width), y: round(oPt.y * oBox.height) };
		},

		/**
		 * İki köşeden dikdörtgen; ters sürükleme düzeltilir, 0–1'e kırpılır.
		 * @param {{x:number,y:number}} oA köşe
		 * @param {{x:number,y:number}} oB karşı köşe
		 * @returns {{x:number,y:number,w:number,h:number}} dikdörtgen
		 */
		rect: function (oA, oB) {
			var x1 = clamp(Math.min(oA.x, oB.x)), x2 = clamp(Math.max(oA.x, oB.x));
			var y1 = clamp(Math.min(oA.y, oB.y)), y2 = clamp(Math.max(oA.y, oB.y));
			return { x: round(x1), y: round(y1), w: round(x2 - x1), h: round(y2 - y1) };
		},

		/**
		 * Serbest çizimi sadeleştirir; en çok 500 nokta, uçlar korunur.
		 * @param {number[][]} aPts [x, y] noktaları
		 * @param {number} fTol tolerans (oran)
		 * @returns {number[][]} sadeleşmiş noktalar
		 */
		simplify: function (aPts, fTol) {
			if (aPts.length <= 2) {
				return aPts.slice();
			}
			var fT = fTol > 0 ? fTol : 0.0005;
			var aOut = rdp(aPts, fT);
			while (aOut.length > MAX_POINTS) {
				fT *= 2;
				aOut = rdp(aPts, fT);
			}
			return aOut;
		},

		/**
		 * Damga metni: "<metin> · <tarih> · <ad>"; boş parçalar atlanır.
		 * @param {string} sCode APPROVED | REJECTED | SEEN | DRAFT
		 * @param {string} [sDate] biçimli tarih
		 * @param {string} [sName] kullanıcı adı
		 * @param {function(string):string} fnText metin anahtarı çözücü
		 * @returns {string} damga metni
		 */
		stampText: function (sCode, sDate, sName, fnText) {
			return [fnText("mkStamp_" + sCode), sDate, sName].filter(Boolean).join(" · ");
		},

		/**
		 * Bir damga işaretinin metni (CreatedAt → gg.aa.yyyy, CreatedByName).
		 * @param {object} oMark işaret
		 * @param {function(string):string} fnText metin anahtarı çözücü
		 * @returns {string} damga metni
		 */
		stampLabel: function (oMark, fnText) {
			var oAt = oMark.CreatedAt ? new Date(oMark.CreatedAt) : null;
			var sDate = oAt && !isNaN(oAt) ? DateFormat.getDateInstance({ pattern: "dd.MM.yyyy" }).format(oAt) : "";
			return this.stampText(oMark.Stamp || "SEEN", sDate, oMark.CreatedByName || "", fnText);
		},

		/**
		 * İşaretin geometrisi (JSON metni veya nesne).
		 * @param {object} oMark işaret
		 * @returns {object|null} geometri; bozuksa null
		 */
		geom: function (oMark) {
			try {
				return typeof oMark.Geom === "string" ? JSON.parse(oMark.Geom) : oMark.Geom || null;
			} catch (e) {
				return null;
			}
		}
	};
});
