sap.ui.define(["sap/ui/model/Filter"], function (Filter) {
	"use strict";

	// ZC_DH_FacetCount'un süzülebilir alanları; arama listesinin diğer süzgeçleri bu kümede yoktur.
	var KNOWN = { DocType: true, FolderId: true, Status: true, IndexFilter: true };

	function keep(aFilters) {
		var aOut = [];
		(aFilters || []).forEach(function (f) {
			var aSub = f.getFilters && f.getFilters();
			if (aSub && aSub.length) {
				var aKept = keep(aSub);
				if (aKept.length) {
					aOut.push(new Filter({ filters: aKept, and: f.isAnd() }));
				}
			} else if (KNOWN[f.getPath()]) {
				aOut.push(f);
			}
		});
		return aOut;
	}

	return {
		/**
		 * Arama listesinin süzgeçlerinden sayaç kümesinin tanıdıklarını bırakır; tanınmayan alan isteği düşürürdü.
		 * @param {sap.ui.model.Filter[]} [aFilters] liste süzgeçleri
		 * @returns {sap.ui.model.Filter[]} sayaç isteğine gidecek süzgeçler
		 */
		keep: keep
	};
});
