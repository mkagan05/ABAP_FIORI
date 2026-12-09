// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, addLog, iso, USERS, ME } = require("./_common");
const rows = require("./FlowInstance.json");
const GRAPHS = require("./graphs.json");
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
			const g = GRAPHS[flows[0].FlowId + "-" + flows[0].Ver];
			const start = g.steps.find((s) => s.kind === "start");
			const first = g.steps.find((s) => s.id === g.edges.find((e) => e.src === start.id).tgt);
			const row = { InstId: inst, FlowId: data.FlowId, FlowName: flows[0].Name, Ver: flows[0].Ver, DocId: data.DocId, DocTitle: "",
				Doctype: "", Status: "R", StepId: first.id, StepName: first.name, Assignee: ME, AssigneeName: USERS[ME], OpenTasks: 1,
				StartedBy: ME, StartedAt: iso(Date.now()), EndedAt: null, Round: 1, AgeHours: 0, SlaState: "O" };
			await this.base.addEntry(row);
			await addLog(this, Object.assign({}, row, { StepName: start.name }), start.id, "START", ME, "");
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
			await addLog(this, row, row.StepId, "FORWARD", ME, row.Assignee + ">" + data.ToUser);
			return Object.assign({}, row, patch);
		}
		return data;
	}
};
