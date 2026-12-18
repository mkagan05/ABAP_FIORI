// Üretildi: ui/scripts/qm-mock.mjs. Yalnız yerel test.
"use strict";
const c = require("./_common");
const rows = require("./QDist.json");
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		if ("RUK".indexOf(entry.Kind || "-") < 0) { c.fail(this, "137", "Zorunlu alan boş: KIND"); }
		if (!entry.Who) { c.fail(this, "137", "Zorunlu alan boş: WHO"); }
		let text = entry.Who;
		if (entry.Kind === "K") { text = c.USERS[entry.Who] || entry.Who; }
		else {
			const set = entry.Kind === "R" ? "RoleName" : "OrgName";
			const all = await (await this.base.getEntityInterface(set)).getAllEntries();
			const hit = all.find((x) => (x.RoleId || x.OrgId).replace(/-/g, "").toUpperCase() === entry.Who);
			text = hit ? hit.Text : entry.Who;
		}
		const n = (await this.base.getAllEntries()).length;
		return this.base.addEntry(Object.assign({ AckReq: true }, entry, {
			DistId: entry.DistId || "00000000-0000-0000-0000-" + (0x8f000 + n).toString(16).padStart(12, "0"), WhoText: text }));
	}
};
