// Üretildi: ui/scripts/rpt-mock.mjs. Yalnız yerel test.
module.exports = {
	getInitialDataSet: () => [],
	addEntry(entry, request) {
		return this.base.addEntry(entry, request);
	}
};
