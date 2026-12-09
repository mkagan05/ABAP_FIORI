// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, addLog, iso, USERS, ME } = require("./_common");
const rows = require("./FlowInstance.json");
module.exports = {
	getInitialDataSet: () => shiftRows(rows, ["StartedAt", "EndedAt"]),
	async executeAction(action, data, keys) {
		if (action.name === "startFlow") {
			const all = await this.base.getAllEntries();
			if (all.some((r) => r.DocId === data.DocId && r.Status === "R")) { fail(this, "089", "Belgenin açık akışı var"); }
			const oFlow = await this.base.getEntityInterface("Flow");
			const flows = (await oFlow.getAllEntries()).filter((f) => f.FlowId === data.FlowId && f.Status === "P");
			if (!flows.length) { fail(this, "075", "Akış " + data.FlowId + " yayında değil"); }
			const inst = "00000000-0000-0000-0001-" + String(all.length + 1).padStart(12, "0");
			const row = { InstId: inst, FlowId: data.FlowId, FlowName: flows[0].Name, Ver: flows[0].Ver, DocId: data.DocId, DocTitle: "",
				Doctype: "", Status: "R", StepId: "n2", StepName: "", Assignee: ME, AssigneeName: USERS[ME], OpenTasks: 1, StartedBy: ME,
				StartedAt: iso(Date.now()), EndedAt: null, Round: 1, AgeHours: 0, SlaState: "O" };
			await this.base.addEntry(row);
			await addLog(this, row, "n1", "START", ME, "");
			return null;
		}
		const [row] = await this.base.fetchEntries(keys);
		if (action.name === "remind") {
			await addLog(this, row, row.StepId, "REMIND", ME, row.Assignee);
			return row;
		}
		if (action.name === "reassign") {
			if (!data.ToUser) { fail(this, "011", "Devredilecek kişi geçersiz"); }
			const patch = { Assignee: data.ToUser, AssigneeName: USERS[data.ToUser] || data.ToUser };
			await this.base.updateEntry(keys, patch);
			await addLog(this, row, row.StepId, "FORWARD", ME, data.ToUser);
			return Object.assign({}, row, patch);
		}
		return data;
	}
};
