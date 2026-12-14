sap.ui.define(["sap/ui/thirdparty/jszip"], function (JSZip) {
	"use strict";

	var DOCX = "application/vnd.openxmlformats-officedocument.wordprocessingml.document";
	// Gövde, başlıklar ve altbilgiler (word/header1.xml, word/footer2.xml ...).
	var PARTS = /^word\/(document|header\d*|footer\d*)\.xml$/;
	var PARA = /<w:p(?: [^>]*)?>[\s\S]*?<\/w:p>/g;
	var TEXT = /(<w:t)((?: [^>]*)?)>([\s\S]*?)<\/w:t>/g;
	var HOLE = /\{\{(\w+)\}\}/g;

	function escape(s) {
		return String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
	}

	/**
	 * Giden yazı şablonu doldurma (plan M8 Task 3): Word belgesindeki {{Ad}} yer tutucuları.
	 * Word bir yer tutucuyu birden çok w:t parçasına bölebilir: yer tutucu içeren paragrafta metin birleştirilir,
	 * sonuç ilk parçaya yazılır, öbür parçalar boşalır (paragrafın yalnız ilk parçasının biçimi kalır).
	 * @namespace zdh.lib.LetterFill
	 */
	var LetterFill = {
		/**
		 * @param {string} sXml WordprocessingML parçası
		 * @param {Object<string,string>} mValues yer tutucu → değer (kaçışlanmamış metin)
		 * @returns {string} doldurulmuş XML; bilinmeyen yer tutucu olduğu gibi kalır
		 */
		fillXml: function (sXml, mValues) {
			return sXml.replace(PARA, function (sPara) {
				var aParts = [];
				sPara.replace(TEXT, function (m, sOpen, sAttrs, sText) { aParts.push(sText); return m; });
				var sAll = aParts.join("");
				if (sAll.indexOf("{{") < 0) {
					return sPara;
				}
				var sNew = sAll.replace(HOLE, function (m, sKey) {
					return Object.prototype.hasOwnProperty.call(mValues, sKey) ? escape(mValues[sKey] == null ? "" : mValues[sKey]) : m;
				});
				if (sNew === sAll) {
					return sPara;
				}
				var i = 0;
				return sPara.replace(TEXT, function (m, sOpen, sAttrs) {
					var sText = i++ === 0 ? sNew : "";
					// Baştaki/sondaki boşluk Word'de korunsun.
					var sA = /xml:space=/.test(sAttrs) ? sAttrs : sAttrs + " xml:space=\"preserve\"";
					return sOpen + sA + ">" + sText + "</w:t>";
				});
			});
		},

		/**
		 * @param {ArrayBuffer|Uint8Array} vDocx şablon dosyası
		 * @param {Object<string,string>} mValues yer tutucu değerleri
		 * @returns {Promise<Blob>} doldurulmuş DOCX; içerik DOCX değilse Error ile reddedilir
		 */
		fill: function (vDocx, mValues) {
			return new Promise(function (resolve) {
				var oZip = new JSZip(vDocx);
				if (!oZip.file("word/document.xml")) {
					throw new Error("word/document.xml yok: DOCX değil");
				}
				oZip.file(PARTS).forEach(function (oFile) {
					oZip.file(oFile.name, LetterFill.fillXml(oFile.asText(), mValues));
				});
				// JSZip 2.x mimeType'ı yok sayar: Blob türü burada verilir.
				resolve(new Blob([oZip.generate({ type: "arraybuffer", compression: "DEFLATE" })], { type: DOCX }));
			});
		},

		/**
		 * Evrak kaydından yer tutucu değerleri.
		 * @param {object} oReg Registry satırı (RegNo, RegDate YYYY-MM-DD, Party, Subject, RefNo, OrgPath, CreatedByName)
		 * @param {string} [sUserName] hazırlayanın adı (boşsa CreatedByName)
		 * @param {string} [sOrgName] birim adı (boşsa OrgPath)
		 * @returns {{EvrakNo: string, Tarih: string, Alici: string, Konu: string, Ilgi: string, Birim: string, Hazirlayan: string}}
		 */
		values: function (oReg, sUserName, sOrgName) {
			var m = /^(\d{4})-(\d{2})-(\d{2})/.exec(oReg.RegDate || "");
			return {
				EvrakNo: oReg.RegNo || "",
				Tarih: m ? m[3] + "." + m[2] + "." + m[1] : "",
				Alici: oReg.Party || "",
				Konu: oReg.Subject || "",
				Ilgi: oReg.RefNo || "",
				Birim: sOrgName || oReg.OrgPath || "",
				Hazirlayan: sUserName || oReg.CreatedByName || ""
			};
		},

		MIME: DOCX
	};
	return LetterFill;
});
