// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { fail } = require("./_common");
module.exports = {
	getInitialDataSet: () => [],
	async addEntry(entry) {
		if (!entry.Subst || entry.Subst === entry.Uname) { fail(this, "090", "Vekil kendisi olamaz"); }
		if (entry.DateTo && entry.DateTo < entry.DateFrom) { fail(this, "011", "Bitiş tarihi başlangıçtan önce olamaz"); }
		return this.base.addEntry(entry);
	}
};
