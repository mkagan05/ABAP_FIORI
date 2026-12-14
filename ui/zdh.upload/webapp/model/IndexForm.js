sap.ui.define([], function () {
	"use strict";

	var mTypes = { N: "number", D: "date" };

	function clean(v) {
		return v === undefined || v === null ? "" : String(v).trim();
	}

	/**
	 * Belge türü indeks alanları (DocTypeField) → yükleme formu alan tanımları.
	 * Biçim kuralları sunucudaki ZCL_DH_INDEX_VALIDATOR ile aynıdır: sayı ^-?[0-9]+([.,][0-9]+)?$, tarih yyyy-MM-dd.
	 */
	return {
		/**
		 * @param {object[]} aFields DocTypeField satırları (+ isteğe bağlı Text: FieldName metni)
		 * @param {Object<string, {key: string, text: string}[]>} mLists değer listesi → değerler
		 * @returns {{name: string, label: string, type: string, required: boolean, maxLength: number, items: object[]}[]}
		 */
		build: function (aFields, mLists) {
			return aFields.slice().sort(function (a, b) {
				return (a.Seq || 0) - (b.Seq || 0);
			}).map(function (oField) {
				return {
					name: oField.Fieldname,
					label: oField.Text || oField.Fieldname,
					type: oField.Vlist ? "list" : (mTypes[oField.Ftype] || "text"),
					required: !!oField.Required,
					maxLength: oField.Flen || 0,
					vlist: oField.Vlist || "",
					items: oField.Vlist ? ((mLists || {})[oField.Vlist] || []) : []
				};
			});
		},

		/** @returns {string[]} boş bırakılmış zorunlu alanlar */
		missing: function (aDefs, mValues) {
			return aDefs.filter(function (d) {
				return d.required && !clean(mValues[d.name]);
			}).map(function (d) {
				return d.name;
			});
		},

		/** @returns {{Fieldname: string, ValueC: string}[]} derin oluşturmadaki _Index satırları (boşlar hariç) */
		toIndex: function (aDefs, mValues) {
			return aDefs.filter(function (d) {
				return clean(mValues[d.name]);
			}).map(function (d) {
				return { Fieldname: d.name, ValueC: clean(mValues[d.name]) };
			});
		},

		/**
		 * "SAP'den doldur" sonucunu formun değerlerine yazar: yalnız formda olan alanlar; liste alanında listede olmayan
		 * değer atlanır. Diğer değerler korunur.
		 * @returns {Object<string, string>} yeni değerler
		 */
		fill: function (aDefs, mValues, aRows) {
			var mOut = Object.assign({}, mValues);
			(aRows || []).forEach(function (r) {
				var oDef = aDefs.filter(function (d) { return d.name === r.Fieldname; })[0];
				var sValue = clean(r.ValueC);
				if (!oDef || !sValue) {
					return;
				}
				if (oDef.type === "list" && !(oDef.items || []).some(function (o) { return o.key === sValue; })) {
					return;
				}
				mOut[oDef.name] = sValue;
			});
			return mOut;
		},

		/** @returns {string} checkDuplicate IndexJson parametresi: [{"field":..,"value":..}] */
		toDupJson: function (aDefs, mValues) {
			return JSON.stringify(this.toIndex(aDefs, mValues).map(function (o) {
				return { field: o.Fieldname, value: o.ValueC };
			}));
		}
	};
});
