sap.ui.define([], function () {
	"use strict";

	var FTYPE = { C: "CHAR", N: "NUMC", D: "DATS" };

	/**
	 * Belge türleri ve Kabinet şablonları ekranlarının saf hesapları (plan M7c Task 4).
	 * Örnek değerler prototipin önizleme kartından (docs/prototip-envanteri.md cabtpl).
	 */
	var TypeModel = {
		SAMPLES: {
			"Şirket": "Namuna Enerji (2000)", "İl": "Toshkent", "Sözleşme": "SZL-2026-0141 · Toshkent Energo Servis",
			"Sektör": "İnşaat", "Birim": "İnsan kaynakları", "Personel": "00003156 · Akmal Qodirov",
			"Proje": "IN-2026-TSH-07 · Yunusobod Residence", "Faz": "Faz 2 · Kaba inşaat", "Müşteri": "200245 · Buxoro Invest",
			"Yıl": "2026"
		},

		/**
		 * Dört KPI kutusunun değerleri.
		 * @param {object} oType DocType satırı (RepoId, RetentionMonths)
		 * @param {object[]} aFields indeks alanları (Required)
		 * @param {object|null} oQuality RptQuality satırı (DocCount, Missing)
		 * @returns {{docs: number, repo: string, fields: number, required: number, missing: number, ratio: string,
		 *   state: string, years: number}} oran iki ondalık, nokta ayraçlı metin
		 */
		kpis: function (oType, aFields, oQuality) {
			var nDocs = (oQuality && oQuality.DocCount) || 0, nMissing = (oQuality && oQuality.Missing) || 0;
			return {
				docs: nDocs,
				repo: oType.RepoId || "",
				fields: aFields.length,
				required: aFields.filter(function (f) { return f.Required; }).length,
				missing: nMissing,
				ratio: (nDocs ? nMissing / nDocs * 100 : 0).toFixed(2),
				state: nMissing > 0 ? "Warning" : "Good",
				years: TypeModel.retYears(oType.RetentionMonths)
			};
		},

		/** @returns {string} ekranda alan türü (C CHAR, N NUMC, D DATS) */
		ftypeText: function (s) {
			return FTYPE[s] || s || "";
		},

		/** @returns {number} ay → yıl (tam) */
		retYears: function (nMonths) {
			return Math.round((nMonths || 0) / 12);
		},

		/** @returns {string[]} kalıptaki {alan} adları, sırasıyla */
		placeholders: function (sPattern) {
			var a = [], re = /\{([^{}]+)\}/g, m;
			while ((m = re.exec(sPattern || "")) !== null) {
				a.push(m[1].trim());
			}
			return a;
		},

		/**
		 * Önizleme ağacı: şablon adı, her düzey için örnek klasör adı (düzey adına örnek varsa o; yoksa kalıptaki
		 * {alan} alanın örneğiyle, örneği yoksa alan adıyla), sonra son düzeyin otomatik alt klasörleri.
		 * @param {{name: string, levels: object[]}} oTpl düzeyler sırasıyla (LvlName, NamePattern, AutoSub)
		 * @param {object} mSamples düzey/alan adı → örnek değer
		 * @returns {{depth: number, text: string, sub: boolean}[]}
		 */
		previewRows: function (oTpl, mSamples) {
			var a = [{ depth: 0, text: oTpl.name, sub: false }];
			var aLevels = oTpl.levels || [];
			aLevels.forEach(function (l, i) {
				var sText = mSamples[l.LvlName] || String(l.NamePattern || "").replace(/\{([^{}]+)\}/g, function (s, sName) {
					var sKey = sName.trim();
					return mSamples[sKey] || sKey;
				});
				a.push({ depth: i + 1, text: sText || l.LvlName || "", sub: false });
			});
			var oLast = aLevels[aLevels.length - 1];
			if (oLast) {
				TypeModel.parseAutoSub(oLast.AutoSub).forEach(function (s) {
					a.push({ depth: aLevels.length + 1, text: s.name, sub: true });
				});
			}
			return a;
		},

		/** @returns {string} "Klasör nasıl açılır" varsayılanı: kaynakta SAP geçiyorsa S, değilse M */
		openModeDefault: function (sSrc) {
			return /SAP/.test(sSrc || "") ? "S" : "M";
		},

		/** @returns {{name: string, types: string[]}[]} otomatik alt klasörler; boş ya da bozuk JSON boş liste */
		parseAutoSub: function (s) {
			if (!s) {
				return [];
			}
			try {
				var a = JSON.parse(s);
				return Array.isArray(a) ? a.map(function (o) {
					return { name: String(o.name || ""), types: Array.isArray(o.types) ? o.types : [] };
				}) : [];
			} catch (e) {
				return [];
			}
		},

		/** @returns {string} boş listede boş metin (tabloda boş STRING) */
		stringifyAutoSub: function (a) {
			return a && a.length ? JSON.stringify(a.map(function (o) { return { name: o.name, types: o.types || [] }; })) : "";
		},

		/** @returns {string[]} ";" ile ayrılmış üst veri alanları, kırpılmış, boşlar atılmış */
		splitMeta: function (s) {
			return String(s || "").split(";").map(function (x) { return x.trim(); }).filter(Boolean);
		},

		/** @returns {string} */
		joinMeta: function (a) {
			return (a || []).join(";");
		},

		/**
		 * Yeni düzeyin sırası: ekrandaki ve etkin kayıttaki düzeylerin en büyüğü + 1. Ekranda silinen düzeyin anahtarı aynı
		 * taslakta yeniden kullanılmaz (silme + aynı anahtarla oluşturma).
		 * @returns {number}
		 */
		/**
		 * Alan farkları: del (etkin kayıtta var, ekranda yok), add (yeni anahtar), readd (ekranda silinip aynı teknik adla
		 * yeniden eklenmiş: etkin satır tüm alanlarıyla güncellenir; silme + aynı anahtarla oluşturma yapılmaz), upd (yalnız
		 * Zorunlu / Aranabilir değişmiş).
		 * @returns {{del: object[], add: object[], readd: object[], upd: object[]}}
		 */
		fieldOps: function (aOld, aScreen) {
			function old(sName) {
				return (aOld || []).filter(function (x) { return x.Fieldname === sName; })[0];
			}
			var o = { del: [], add: [], readd: [], upd: [] };
			o.del = (aOld || []).filter(function (f) {
				return !aScreen.some(function (x) { return x.Fieldname === f.Fieldname; });
			});
			aScreen.forEach(function (f) {
				var oOld = old(f.Fieldname);
				if (!oOld) {
					o.add.push(f);
				} else if (f.isNew) {
					o.readd.push(f);
				} else if (!!oOld.Required !== !!f.Required || !!oOld.Searchable !== !!f.Searchable) {
					o.upd.push(f);
				}
			});
			return o;
		},

		nextSeq: function (aLevels, aActive) {
			return (aLevels || []).concat(aActive || []).reduce(function (n, l) { return Math.max(n, Number(l.Seq) || 0); }, 0) + 1;
		}
	};
	return TypeModel;
});
