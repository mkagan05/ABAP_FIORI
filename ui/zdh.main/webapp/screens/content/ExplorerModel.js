sap.ui.define([], function () {
	"use strict";

	// Prototip işleçleri → ZCL_DH_SEARCH işleçleri (plan M7d Ruling 3).
	var OPS = { "=": "EQ", "≠": "NE", ">": "GT", "<": "LT", "içerir": "CP", "arasında": "BT" };
	var EMPTY = { q: "", repo: "", type: "", sector: "", status: "" };

	/** Kullanıcı sayısı (. binlik, , ondalık) → noktalı ondalık; geçersizse "". */
	function number(s) {
		var t = String(s || "").trim().replace(/\s/g, "");
		if (!/^-?[\d.]*(,\d+)?$/.test(t) || !/\d/.test(t)) { return ""; }
		if (/\.\d{1,2}$/.test(t) && t.indexOf(",") < 0 && !/\.\d{3}/.test(t)) {
			return ""; // "1.5" belirsiz: nokta binlik ayırıcıdır
		}
		return t.replace(/\./g, "").replace(",", ".");
	}

	/** GG.AA.YYYY → YYYYMMDD; takvimde olmayan tarih "". */
	function date(s) {
		var m = /^(\d{1,2})\.(\d{1,2})\.(\d{4})$/.exec(String(s || "").trim());
		if (!m) { return ""; }
		var d = Number(m[1]), mo = Number(m[2]), y = Number(m[3]);
		var o = new Date(Date.UTC(y, mo - 1, d));
		if (o.getUTCFullYear() !== y || o.getUTCMonth() !== mo - 1 || o.getUTCDate() !== d) { return ""; }
		return m[3] + String(mo).padStart(2, "0") + String(d).padStart(2, "0");
	}

	function convert(sValue, sType) {
		if (sType === "N") { return number(sValue); }
		if (sType === "D") { return date(sValue); }
		return String(sValue || "").trim();
	}

	return {
		/**
		 * Koşul satırları → IndexFilter JSON. Boş değerli ya da alansız satır yok sayılır; geçersiz sayı/tarih
		 * satırı errors'a girer ve gönderilmez.
		 * @param {object[]} aConds [{field, op: "=|≠|>|<|içerir|arasında", low, high}]
		 * @param {object} mFieldTypes alan → "C" | "N" | "D"
		 * @returns {{json: string, errors: number[]}}
		 */
		conditionFilter: function (aConds, mFieldTypes) {
			var aOut = [], aErrors = [];
			(aConds || []).forEach(function (c, i) {
				var sLow = String(c.low || "").trim();
				if (!c.field || !sLow) { return; }
				var sOp = OPS[c.op] || "EQ";
				var sType = (mFieldTypes || {})[c.field] || "C";
				var o = { field: c.field, op: sOp, low: convert(sLow, sType) };
				if (sOp === "CP") {
					o.low = "*" + sLow + "*";
				} else if (sOp === "BT") {
					o.high = convert(c.high, sType);
					if (!o.high) { aErrors.push(i); return; }
				}
				if (!o.low) { aErrors.push(i); return; }
				aOut.push(o);
			});
			return { json: aOut.length ? JSON.stringify(aOut) : "", errors: aErrors };
		},

		/** @returns {object} kayıtlı arama ölçütü {q, repo, type, sector, status, conds} (Ruling 4) */
		criteria: function (oState) {
			var o = {};
			Object.keys(EMPTY).forEach(function (k) { o[k] = String(oState[k] || ""); });
			o.conds = (oState.conds || []).map(function (c) {
				return { field: c.field || "", op: c.op || "=", low: String(c.low || ""), high: String(c.high || "") };
			});
			return o;
		},

		/** @returns {object} ölçütten ekran durumu (eksik alanlar boş) */
		applyCriteria: function (oCrit) {
			var c = oCrit || {};
			var o = {};
			Object.keys(EMPTY).forEach(function (k) { o[k] = String(c[k] || ""); });
			o.conds = (Array.isArray(c.conds) ? c.conds : []).map(function (x) {
				return { field: x.field || "", op: x.op || "=", low: String(x.low || ""), high: String(x.high || "") };
			});
			return o;
		},

		/** @returns {string} SearchResult $filter ifadesi (boşsa "") */
		queryString: function (oState, sIndexJson) {
			var q = function (s) { return "'" + String(s).replace(/'/g, "''") + "'"; };
			var a = [];
			if (oState.repo) { a.push("RepoId eq " + q(oState.repo)); }
			if (oState.type) { a.push("DocType eq " + q(oState.type)); }
			if (oState.sector) { a.push("SectorId eq " + oState.sector); }
			if (oState.status) { a.push("DispStatus eq " + q(oState.status)); }
			if (oState.folder) { a.push("FolderId eq " + oState.folder); }
			if (sIndexJson) { a.push("IndexFilter eq " + q(sIndexJson)); }
			return a.join(" and ");
		},

		/**
		 * Koşul alanı seçenekleri: aranabilir alanlar, tür sırası ve alan sırasıyla, teknik ada göre tekrarsız. Aynı
		 * metni taşıyan ikinci teknik alan "<metin> · <teknik ad>" olur.
		 * @returns {object[]} [{key, text, ftype}]
		 */
		fieldOptions: function (aFields) {
			var aTypes = [], mSeen = {}, mText = {}, aOut = [];
			(aFields || []).forEach(function (f) { if (aTypes.indexOf(f.Doctype) < 0) { aTypes.push(f.Doctype); } });
			(aFields || []).filter(function (f) { return f.Searchable; }).slice().sort(function (x, y) {
				return aTypes.indexOf(x.Doctype) - aTypes.indexOf(y.Doctype) || (x.Seq || 0) - (y.Seq || 0);
			}).forEach(function (f) {
				if (mSeen[f.Fieldname]) { return; }
				mSeen[f.Fieldname] = true;
				var sText = f.Text || f.Fieldname;
				var sShown = mText[sText] ? sText + " · " + f.Fieldname : sText;
				mText[sText] = true;
				aOut.push({ key: f.Fieldname, text: sShown, ftype: f.Ftype || "C" });
			});
			return aOut;
		}
	};
});
