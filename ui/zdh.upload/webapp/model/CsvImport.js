sap.ui.define(["zdh/upload/model/ValueFormat"], function (ValueFormat) {
	"use strict";

	// Sabit sütunlar (büyük/küçük harf duyarsız); diğerleri indeks alanının teknik adı (M8 tasarım §3).
	var FIXED = { DOSYA: "file", TUR: "type", BASLIK: "title", BIRIM: "org", GIZLILIK: "conf" };

	function clean(v) {
		return v == null ? "" : String(v).trim();
	}
	var TR = { "Ç": "C", "Ğ": "G", "İ": "I", "ı": "I", "Ö": "O", "Ş": "S", "Ü": "U" };
	/** Sabit sütun adını karşılaştırma biçimine çevirir: "Tür", "BAŞLIK", "Gizlilik", "BİRİM" de tanınır. */
	function fold(s) {
		return s.toUpperCase().replace(/[ÇĞİıÖŞÜ]/g, function (c) { return TR[c]; });
	}
	function baseName(sName) {
		var i = sName.lastIndexOf(".");
		return i > 0 ? sName.slice(0, i) : sName;
	}
	function fail(sKey, aArgs) {
		return { key: sKey, args: aArgs || [] };
	}

	/** İlk satırda (tırnak dışında) hangisi çoksa: ";" ya da ","; eşitse ";". */
	function separator(sText) {
		var iSemi = 0, iComma = 0, bQuote = false;
		for (var i = 0; i < sText.length; i++) {
			var c = sText[i];
			if (c === "\"") {
				bQuote = !bQuote;
			} else if (!bQuote && (c === "\n" || c === "\r")) {
				break;
			} else if (!bQuote && c === ";") {
				iSemi++;
			} else if (!bQuote && c === ",") {
				iComma++;
			}
		}
		return iComma > iSemi ? "," : ";";
	}

	/**
	 * Belge yükle ekranında CSV ile toplu içe aktarma: CSV ayrıştırma ve satır başına denetim (plan M8 Task 5).
	 * İçe aktarma denetleyicide UploadFlow.uploadOne ile sırayla yapılır.
	 */
	var CsvImport = {
		MAX_ROWS: 500,

		/**
		 * Dosya UTF-8 değilse (ör. Excel'in yerel "CSV" kaydı, Windows-1254/1251) UTF-8 okuması U+FFFD üretir.
		 * @returns {boolean} metin bozuk kodlanmış
		 */
		badEncoding: function (sText) {
			return String(sText || "").indexOf("\uFFFD") >= 0;
		},

		/**
		 * @param {string} sText CSV metni (UTF-8; BOM olabilir)
		 * @returns {{header: string[], rows: string[][], lines: number[]}} başlık, boş olmayan satırlar ve kaynak satır numaraları
		 */
		parse: function (sText) {
			var s = String(sText || "").replace(/^﻿/, "");
			var sSep = separator(s);
			var aRecords = [], aLines = [], aRow = [], sField = "", bQuote = false, iLine = 1, iStart = 1;
			function endField() {
				aRow.push(sField);
				sField = "";
			}
			function endRow() {
				endField();
				aRecords.push(aRow);
				aLines.push(iStart);
				aRow = [];
			}
			for (var i = 0; i < s.length; i++) {
				var c = s[i];
				if (bQuote) {
					if (c === "\"" && s[i + 1] === "\"") {
						sField += "\"";
						i++;
					} else if (c === "\"") {
						bQuote = false;
					} else {
						if (c === "\n") {
							iLine++;
						}
						if (c !== "\r" || s[i + 1] !== "\n") {
							sField += c;
						}
					}
				} else if (c === "\"" && sField.trim() === "") {
					bQuote = true;
					sField = "";
				} else if (c === sSep) {
					endField();
				} else if (c === "\r" || c === "\n") {
					if (c === "\r" && s[i + 1] === "\n") {
						i++;
					}
					endRow();
					iLine++;
					iStart = iLine;
				} else {
					sField += c;
				}
			}
			if (sField !== "" || aRow.length) {
				endRow();
			}
			var aKeep = [], aKeepLines = [];
			aRecords.forEach(function (r, n) {
				if (r.some(function (v) { return clean(v); })) {
					aKeep.push(r);
					aKeepLines.push(aLines[n]);
				}
			});
			return {
				header: (aKeep[0] || []).map(clean),
				rows: aKeep.slice(1),
				lines: aKeepLines.slice(1)
			};
		},

		/**
		 * CSV'de geçen tür kodları (tekil, büyük harf, geçiş sırasıyla); tür sütunu plan() ile aynı kuralla bulunur.
		 * @param {{header: string[], rows: string[][]}} oParsed parse sonucu
		 * @returns {string[]} tür kodları; tür sütunu yoksa boş
		 */
		typeCodes: function (oParsed) {
			var iType = oParsed.header.map(function (h) { return FIXED[fold(h)]; }).indexOf("type");
			var mSeen = {}, aOut = [];
			if (iType < 0) {
				return aOut;
			}
			oParsed.rows.forEach(function (r) {
				var t = clean(r[iType]).toUpperCase();
				if (t && !mSeen[t]) {
					mSeen[t] = true;
					aOut.push(t);
				}
			});
			return aOut;
		},

		/**
		 * Satır başına denetim. Türde olmayan sütun uyarıdır (değeri yazılmaz); diğer sorunlar satırı engeller.
		 * @param {{header: string[], rows: string[][], lines: number[]}} oParsed parse sonucu
		 * @param {{name: string, type: string, file: Blob}[]} aFiles seçilen belge dosyaları (adla eşleşir)
		 * @param {{types: Object<string, {conf: number, defs: object[]}>, orgs: Object<string, string>}} mCatalog
		 *   tür kodu → varsayılan gizlilik ve IndexForm alan tanımları; birim kodu → OrgId
		 * @returns {{rows: object[], ready: number, errors: number, tooMany?: number}}
		 */
		plan: function (oParsed, aFiles, mCatalog) {
			if (oParsed.rows.length > CsvImport.MAX_ROWS) {
				return { rows: [], ready: 0, errors: 0, tooMany: oParsed.rows.length };
			}
			var aCols = oParsed.header.map(function (h) {
				var sUp = h.toUpperCase();
				return { fixed: FIXED[fold(h)], name: sUp };
			});
			// Dosya adı önce tam, sonra büyük/küçük harfe bakmadan eşleşir (harf farkıyla birden çok dosya varsa eşleşmez).
			var mFiles = {}, mLower = {};
			(aFiles || []).forEach(function (f) {
				var sLow = f.name.toLowerCase();
				mFiles[f.name] = mFiles[f.name] || f;
				mLower[sLow] = sLow in mLower && mLower[sLow] !== f ? null : f;
			});
			var fnFile = function (sName) {
				return mFiles[sName] || mLower[String(sName).toLowerCase()] || null;
			};
			var aRows = oParsed.rows.map(function (aValues, n) {
				var oRow = { line: (oParsed.lines || [])[n] || n + 2, file: null, fileName: "", docType: "", title: "", orgId: "",
					conf: 0, index: [], warnings: [], status: "ok", error: null };
				var mFixed = {}, mFields = {};
				aCols.forEach(function (c, k) {
					var v = clean(aValues[k]);
					if (c.fixed) {
						mFixed[c.fixed] = v;
					} else if (c.name) {
						mFields[c.name] = v;
					}
				});
				oRow.fileName = mFixed.file || "";
				oRow.docType = (mFixed.type || "").toUpperCase();
				oRow.error = CsvImport._check(oRow, mFixed, mFields, fnFile, mCatalog);
				oRow.status = oRow.error ? "error" : "ok";
				return oRow;
			});
			var iReady = aRows.filter(function (r) { return r.status === "ok"; }).length;
			return { rows: aRows, ready: iReady, errors: aRows.length - iReady };
		},

		/** @returns {{key: string, args: string[]}|null} ilk hata; satırın alanlarını doldurur */
		_check: function (oRow, mFixed, mFields, fnFile, mCatalog) {
			var oFile = fnFile(oRow.fileName);
			if (!oFile) {
				return fail("csvErrNoFile", [oRow.fileName]);
			}
			oRow.file = oFile;
			var oType = (mCatalog.types || {})[oRow.docType];
			if (!oType) {
				return fail("csvErrNoType", [oRow.docType]);
			}
			// Title char(120); dosya adı 255 olabilir.
			oRow.title = mFixed.title || baseName(oFile.name).slice(0, 120);
			if (mFixed.org) {
				oRow.orgId = (mCatalog.orgs || {})[mFixed.org.toUpperCase()] || "";
				if (!oRow.orgId) {
					return fail("csvErrNoOrg", [mFixed.org]);
				}
			}
			if (mFixed.conf) {
				if (!/^[1-4]$/.test(mFixed.conf)) {
					return fail("csvErrConf", [mFixed.conf]);
				}
				oRow.conf = Number(mFixed.conf);
			} else {
				oRow.conf = Number(oType.conf) || 0;
			}
			var aDefs = oType.defs || [];
			var mDefs = {};
			aDefs.forEach(function (d) {
				mDefs[d.name] = d;
			});
			Object.keys(mFields).forEach(function (sName) {
				if (!mDefs[sName] && mFields[sName]) {
					oRow.warnings.push(fail("csvWarnColumn", [sName]));
				}
			});
			for (var i = 0; i < aDefs.length; i++) {
				var d = aDefs[i], v = mFields[d.name] || "";
				if (!v) {
					if (d.required) {
						return fail("csvErrRequired", [d.name]);
					}
					continue;
				}
				if (d.type === "number") {
					v = ValueFormat.number(v);
					if (!v) {
						return fail("csvErrNumber", [d.name, mFields[d.name]]);
					}
				} else if (d.type === "date") {
					v = ValueFormat.date(v);
					if (!v) {
						return fail("csvErrDate", [d.name, mFields[d.name]]);
					}
				} else if (d.type === "list" && !(d.items || []).some(function (o) { return o.key === v; })) {
					return fail("csvErrList", [d.name, v]);
				}
				oRow.index.push({ Fieldname: d.name, ValueC: v });
			}
			return null;
		}
	};
	return CsvImport;
});
