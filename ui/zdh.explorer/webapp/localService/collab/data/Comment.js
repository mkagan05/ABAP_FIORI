// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, newId, USERS, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Comment.json"), ["CreatedAt"]),
	async addEntry(entry) {
		const text = (entry.Text || "").trim();
		if (!text) { fail(this, "109", "Yorum boş olamaz"); }
		if (text.length > 1000) { fail(this, "113", "Yorum en çok 1000 karakter olabilir"); }
		Object.assign(entry, { CommentId: entry.CommentId || newId(), Uname: ME, UserName: USERS[ME], CreatedAt: iso(Date.now()) });
		return this.base.addEntry(entry);
	}
};
