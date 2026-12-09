// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Notification.json"), ["CreatedAt"]),
	async executeAction(action, data, keys) {
		if (action.name === "markAllRead") {
			const all = await this.base.getAllEntries();
			for (const n of all.filter((r) => r.Uname === ME && !r.IsRead)) {
				await this.base.updateEntry({ NotifId: n.NotifId }, { IsRead: true });
			}
			return undefined;
		}
		const [row] = await this.base.fetchEntries(keys);
		if (row.Uname !== ME) { fail(this, "040", "Yetkiniz yok"); }
		await this.base.updateEntry(keys, { IsRead: true });
		return Object.assign({}, row, { IsRead: true });
	}
};
