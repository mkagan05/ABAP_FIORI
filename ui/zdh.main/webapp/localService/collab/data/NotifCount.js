// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { ME } = require("./_common");
module.exports = {
	getInitialDataSet: () => require("./NotifCount.json"),
	async onAfterRead(data) {
		const oNotif = await this.base.getEntityInterface("Notification");
		const unread = (await oNotif.getAllEntries()).filter((n) => n.Uname === ME && !n.IsRead).length;
		return Array.isArray(data) ? data.map((r) => Object.assign({}, r, { Unread: unread }))
			: Object.assign({}, data, { Unread: unread });
	}
};
