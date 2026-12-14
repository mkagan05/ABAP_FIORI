// Üretildi: ui/scripts/mail-mock.mjs. Yalnız yerel test.
"use strict";
// markImported / discard: ZCL_DH_MAIL_STORE gibi; yalnız yeni (N) posta işlenir, aksi 175.
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
module.exports = {
	getInitialDataSet: () => require("./MailInbox.json"),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row) { fail(this, "040", "Not authorized"); }
		if (row.Status !== "N") { fail(this, "175", "This mail has already been processed"); }
		const patch = { DoneBy: "TESTUSER", DoneAt: new Date().toISOString().replace("Z", "0000Z") };
		if (action.name === "markImported") {
			Object.assign(patch, { Status: "I", DocIds: String(data.DocIds || "") });
		} else if (action.name === "discard") {
			patch.Status = "X";
		} else {
			return undefined;
		}
		await this.base.updateEntry(keys, patch);
		return Object.assign({}, row, patch);
	}
};
