// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, addLog, iso } = require("./_common");
const rows = require("./Task.json");
module.exports = {
	getInitialDataSet: () => shiftRows(rows, ["OpenedAt", "DueAt", "DecidedAt"]),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status !== "O") { fail(this, "073", "Görev zaten kapandı"); }
		if (action.name === "decide") {
			if (["R", "B"].indexOf(data.Decision) >= 0 && !(data.Note || "").trim()) {
				fail(this, "072", "Reddet ve iade için açıklama yazın");
			}
			const patch = { Status: "D", Decision: data.Decision, Note: data.Note || "", DecidedAt: iso(Date.now()) };
			await this.base.updateEntry(keys, patch);
			await addLog(this, row, row.StepId, "DECIDE", row.Assignee, (data.Decision + " " + (data.Note || "")).trim());
			return Object.assign({}, row, patch);
		}
		if (action.name === "forward") {
			if (!data.ToUser || data.ToUser === row.Assignee) { fail(this, "011", "Devredilecek kişi geçersiz: " + (data.ToUser || "")); }
			const patch = { Status: "D", Decision: "F", DecidedAt: iso(Date.now()) };
			await this.base.updateEntry(keys, patch);
			await addLog(this, row, row.StepId, "FORWARD", row.Assignee, row.Assignee + ">" + data.ToUser);
			return Object.assign({}, row, patch);
		}
		return data;
	}
};
