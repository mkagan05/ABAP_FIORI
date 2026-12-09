// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const ME = "KAGAN";
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
module.exports = {
	getInitialDataSet: () => require("./Document.json"),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		let patch;
		if (action.name === "checkOut") {
			if (row.CheckedOutBy) { fail(this, "098", "Belge zaten teslim alındı"); }
			patch = { CheckedOutBy: ME, CheckedOutByName: "Kağan", CheckedOutByMe: true,
				CheckedOutAt: new Date().toISOString().replace(/\.(\d{3})Z$/, ".$10000Z") };
		} else if (action.name === "checkIn") {
			if (!row.CheckedOutBy) { fail(this, "099", "Belge teslim alınmamış"); }
			patch = { CheckedOutBy: "", CheckedOutByName: "", CheckedOutByMe: false, CheckedOutAt: null };
		} else {
			return data;
		}
		await this.base.updateEntry(keys, patch);
		return Object.assign({}, row, patch);
	}
};
