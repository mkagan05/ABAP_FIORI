// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { fail, iso, ME } = require("./_common");
const rows = require("./Flow.json");
const GRAPHS = JSON.parse(JSON.stringify(require("./graphs.json")));
function needsAdmin(g) {
	return (g.steps || []).some((s) => {
		if (s.kind === "code") { return true; }
		if (s.kind !== "sap") { return false; }
		try { return !!(JSON.parse(s.settings || "{}").func || "").trim(); } catch (e) { return false; }
	});
}
const empty = () => ({ steps: [
	{ id: "n1", kind: "start", name: "Başlangıç", sub: "", x: 380, y: 44, assign: "", role: "", user: "", rule: "", sla: 0, slaAct: "", decisions: "", form: "", settings: "" },
	{ id: "n2", kind: "end", name: "Bitiş", sub: "", x: 380, y: 200, assign: "", role: "", user: "", rule: "", sla: 0, slaAct: "", decisions: "", form: "", settings: "" }],
	edges: [{ src: "n1", tgt: "n2", label: "", ret: false, cond: { field: "", op: "", low: "", high: "" } }] });
function issues(g) {
	const out = [];
	const add = (sev, no, id, msg) => out.push({ Severity: sev, Msgno: no, StepId: id, Message: msg });
	const starts = g.steps.filter((s) => s.kind === "start");
	if (starts.length !== 1) { add("E", "079", "", "Akışta tek bir başlangıç adımı olmalı"); }
	if (!g.steps.some((s) => s.kind === "end")) { add("E", "080", "", "Akışta bitiş adımı yok"); }
	for (const s of g.steps) {
		if (s.kind !== "end" && !g.edges.some((e) => e.src === s.id)) { add("E", "081", s.id, s.name + " adımının çıkışı yok"); }
		if (["task", "parallel", "review"].indexOf(s.kind) >= 0 && !s.assign) { add("E", "084", s.id, s.name + " adımının ataması yok"); }
		if (["sap", "timer", "sub"].indexOf(s.kind) >= 0) { add("W", "086", s.id, s.name + " adımı henüz çalıştırılamaz, atlanır"); }
	}
	const seen = new Set(starts.map((s) => s.id)), todo = [...seen];
	while (todo.length) { const id = todo.pop(); g.edges.filter((e) => e.src === id).forEach((e) => { if (!seen.has(e.tgt)) { seen.add(e.tgt); todo.push(e.tgt); } }); }
	g.steps.filter((s) => !seen.has(s.id)).forEach((s) => add("E", "082", s.id, s.name + " adımına başlangıçtan ulaşılamıyor"));
	return out;
}
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const all = await this.base.getAllEntries();
		if (all.some((r) => r.FlowId === entry.FlowId)) { fail(this, "094", "Akış " + entry.FlowId + " zaten var"); }
		GRAPHS[entry.FlowId + "-1"] = empty();
		return this.base.addEntry(Object.assign(entry, { Ver: 1, Status: "D", Owner: ME, ChangedBy: ME, ChangedAt: iso(Date.now()),
			Running: 0, AvgHours: 0, SlaPct: 0, NeedsAdmin: false }));
	},
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		const all = await this.base.getAllEntries();
		const versions = all.filter((r) => r.FlowId === row.FlowId).sort((a, b) => a.Ver - b.Ver);
		const latest = versions[versions.length - 1];
		const key = (r) => r.FlowId + "-" + r.Ver;
		switch (action.name) {
			case "getGraph":
				return { Graph: JSON.stringify(GRAPHS[key(row)] || empty()) };
			case "validate":
				return issues(GRAPHS[key(row)] || empty());
			case "saveGraph": {
				const g = JSON.parse(data.Graph);
				if (latest.Status === "D") {
					GRAPHS[key(latest)] = g;
					const patch = { ChangedBy: ME, ChangedAt: iso(Date.now()), NeedsAdmin: needsAdmin(g) };
					await this.base.updateEntry({ FlowId: latest.FlowId, Ver: latest.Ver }, patch);
					return Object.assign({}, latest, patch);
				}
				const draft = Object.assign({}, latest, { Ver: latest.Ver + 1, Status: "D", ChangedBy: ME, ChangedAt: iso(Date.now()),
					Running: 0, AvgHours: 0, SlaPct: 0, NeedsAdmin: needsAdmin(g) });
				GRAPHS[key(draft)] = g;
				await this.base.addEntry(draft);
				return draft;
			}
			case "publish": {
				if (latest.Status !== "D") { fail(this, "095", "Akış " + row.FlowId + " için yayınlanacak taslak yok"); }
				const err = issues(GRAPHS[key(latest)] || empty()).filter((i) => i.Severity === "E");
				if (err.length) { fail(this, err[0].Msgno, err[0].Message); }
				for (const v of versions.filter((r) => r.Status === "P")) {
					await this.base.updateEntry({ FlowId: v.FlowId, Ver: v.Ver }, { Status: "O" });
				}
				await this.base.updateEntry({ FlowId: latest.FlowId, Ver: latest.Ver }, { Status: "P", ChangedBy: ME, ChangedAt: iso(Date.now()) });
				return Object.assign({}, latest, { Status: "P" });
			}
			case "copy": {
				if (all.some((r) => r.FlowId === data.NewId)) { fail(this, "094", "Akış " + data.NewId + " zaten var"); }
				const copy = Object.assign({}, row, { FlowId: data.NewId, Ver: 1, Status: "D", Name: data.Name || row.Name, Owner: ME,
					ChangedBy: ME, ChangedAt: iso(Date.now()), Running: 0, AvgHours: 0, SlaPct: 0 });
				GRAPHS[key(copy)] = JSON.parse(JSON.stringify(GRAPHS[key(row)] || empty()));
				await this.base.addEntry(copy);
				return copy;
			}
			default:
				return data;
		}
	}
};
