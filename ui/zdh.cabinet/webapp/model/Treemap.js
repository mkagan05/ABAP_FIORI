sap.ui.define(["zdh/lib/formatter"], function (formatter) {
	"use strict";

	/**
	 * FolderUsage → ECharts ağaç haritası. Her kutu bir klasörün doğrudan içeriğidir (alt klasörler toplanmaz:
	 * FolderUsage klasöre bağlı belgeleri sayar). Boyutu olmayan klasör çizilmez.
	 */
	return {
		/**
		 * @param {{FolderId: string, DocCount: number, TotalSize: (number|string)}[]} aUsage kullanıcının görebildiği doluluk
		 * @param {Object<string, string>} mText klasör adları
		 * @returns {{id: string, name: string, value: number, docCount: number}[]} büyükten küçüğe
		 */
		build: function (aUsage, mText) {
			return aUsage.map(function (o) {
				return { id: o.FolderId, name: (mText || {})[o.FolderId] || o.FolderId, value: Number(o.TotalSize) || 0, docCount: Number(o.DocCount) || 0 };
			}).filter(function (o) {
				return o.value > 0;
			}).sort(function (a, b) {
				return b.value - a.value;
			});
		},

		/**
		 * @param {object[]} aData build() sonucu
		 * @param {string} sLang dil (boyut biçimi)
		 * @returns {object} ECharts seçeneği
		 */
		option: function (aData, sLang) {
			return {
				tooltip: {
					formatter: function (oParams) {
						var o = oParams.data || {};
						return o.name + "<br/>" + formatter.fileSize(o.value, sLang) + " · " + o.docCount;
					}
				},
				series: [{
					type: "treemap",
					data: aData,
					roam: false,
					nodeClick: false,
					breadcrumb: { show: false },
					label: { show: true, formatter: "{b}" }
				}]
			};
		}
	};
});
