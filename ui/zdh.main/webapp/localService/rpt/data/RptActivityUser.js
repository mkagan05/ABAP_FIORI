// Üretildi: ui/scripts/rpt-mock.mjs. Yalnız yerel test.
const rows = require("./RptActivityUser.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	checkFilterValue(type, value, literal, operator, request) {
		return value === null || value === undefined ? true : this.base.checkFilterValue(type, value, literal, operator, request);
	}
};
