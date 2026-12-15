// Üretildi: ui/scripts/sys-mock.mjs. Yalnız yerel test.
"use strict";
// test: ZCL_DH_INT_TEST gibi; planlı (P) sağlayıcı bekler, diğerleri başarılı. Çağrı günlüğüne satır eklenir.
const MS = { ALINK: 112, CS: 42, HR: 860, SSO: 18, MAIL: 210, API: 640, SCAN: 95 };
let seq = 0;
module.exports = {
	getInitialDataSet: () => require("./IntCfg.json"),
	async executeAction(action, data, keys) {
		if (action.name !== "test") { return undefined; }
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status === "P") { return { Outcome: "P", Ms: 0, Message: "PROVIDER" }; }
		const res = { Outcome: "S", Ms: MS[row.Code] || 50, Message: row.Code === "CS" ? "CS:2/1/0" : "CONFIG" };
		const oLog = await this.base.getEntityInterface("IntLog");
		await oLog.addEntry({ LogId: "00000000-0000-0000-000c-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0"),
			Ts: new Date().toISOString().replace("Z", "0000Z"), Code: row.Code, Op: "test", Ms: res.Ms, Outcome: "S", Msg: res.Message, ServerId: "" });
		return res;
	}
};
