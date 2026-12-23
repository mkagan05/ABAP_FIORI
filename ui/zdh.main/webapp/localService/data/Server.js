// Üretildi: ui/scripts/sys-mock.mjs. Yalnız yerel test.
"use strict";
// test / testAll: ZCL_DH_SERVER gibi; yerelde sunucu yanıtı yok, satırdaki son durum korunur.
module.exports = {
	getInitialDataSet: () => require("./Server.json"),
	async executeAction(action, data, keys) {
		const now = new Date().toISOString().replace("Z", "0000Z");
		if (action.name === "testAll") {
			const all = await this.base.getAllEntries();
			const sum = { Ok: 0, Warn: 0, Fail: 0 };
			for (const s of all) {
				sum[s.Status === "O" ? "Ok" : s.Status === "W" ? "Warn" : "Fail"]++;
				await this.base.updateEntry({ ServerId: s.ServerId }, { LastTestAt: now });
			}
			return sum;
		}
		if (action.name !== "test") { return undefined; }
		await this.base.updateEntry(keys, { LastTestAt: now });
		const [row] = await this.base.fetchEntries(keys);
		return row;
	}
};
