// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const { GRAPHS } = require("./_common");
function filterOf(url) {
	const u = decodeURIComponent(String(url || "").replace(/\+/g, " "));
	const f = {};
	for (const k of ["Flow", "Step", "Vars"]) {
		const m = new RegExp(k + " eq '((?:[^']|'')*)'").exec(u);
		if (m) { f[k] = m[1].replace(/''/g, "'"); }
	}
	const v = /Ver eq (\d+)/.exec(u);
	if (v) { f.Ver = Number(v[1]); }
	return f;
}
function lines(f) {
	const E = (t) => ({ Kind: "E", Name: "", Value: t, MsgType: "E" });
	const g = GRAPHS[f.Flow + "-" + f.Ver];
	const s = g && g.steps.find((x) => x.id === f.Step);
	if (!s || (s.kind !== "sap" && s.kind !== "code")) { return [E("Step " + f.Step + " is not a saved SAP or code step")]; }
	let set = {};
	try { set = JSON.parse(s.settings || "{}"); } catch (e) { set = {}; }
	const vars = {};
	(g.vars || []).forEach((v) => { vars[String(v.name).toUpperCase()] = v.init || ""; });
	try {
		// Ara katman (test/middleware/siblingApps.js) süzgeçteki " karakterini ″ yapar.
		const given = JSON.parse((f.Vars || "{}").replace(/″/g, "\""));
		Object.keys(given).forEach((k) => { if (vars[k.toUpperCase()] !== undefined) { vars[k.toUpperCase()] = String(given[k]); } });
	} catch (e) { return [E("System step failed: Vars")]; }
	const before = Object.assign({}, vars);
	const val = (expr) => {
		const t = String(expr || "").trim();
		if (/^'.*'$/.test(t)) { return t.slice(1, -1); }
		return vars[t.toUpperCase()] !== undefined ? vars[t.toUpperCase()] : t;
	};
	const out = [], msgs = [];
	let ok = true, error = "", target;
	if (s.kind === "code") {
		target = set["class"] || "";
		if (target !== "ZCL_DH_WF_ACT_SAMPLE") {
			ok = false;
			error = "Class " + target + " is not on the allow list or does not implement ZIF_DH_WF_ACTION";
		} else {
			const inp = {};
			(set["in"] || []).forEach((m) => { inp[m.param] = Number(val(m.expr)) || 0; });
			const sum = String((inp.A || 0) + (inp.B || 0));
			out.push({ Kind: "O", Name: "SUM", Value: sum });
			(set.out || []).forEach((m) => { if (m.param === "SUM" && m["var"] && vars[m["var"]] !== undefined) { vars[m["var"]] = sum; } });
		}
	} else {
		target = set.func || "";
		if (target === "BAPI_ACC_DOCUMENT_POST") {
			ok = false;
			error = "RW 609 Belge dengesiz (örnek)";
			msgs.push({ Kind: "R", Name: "E", Value: error, MsgType: "E" });
		} else {
			msgs.push({ Kind: "R", Name: "S", Value: "Belge 5105600123 kaydedildi (örnek)", MsgType: "S" });
			(set.out || []).forEach((m) => {
				const n = m.param + (m.field ? "-" + m.field : "");
				out.push({ Kind: "O", Name: n, Value: "5105600123" });
				if (m["var"] && vars[m["var"]] !== undefined) { vars[m["var"]] = "5105600123"; }
			});
		}
	}
	const after = ok ? vars : Object.assign({}, before);
	if (!ok && set.returnVar && after[set.returnVar] !== undefined) { after[set.returnVar] = error; }
	return [{ Kind: "S", Name: target, Value: ok ? "" : error, MsgType: ok ? "S" : "E" }].concat(ok ? [] : [E(error)], out, msgs,
		Object.keys(after).map((k) => ({ Kind: "V", Name: k, Value: after[k], MsgType: "" })));
}
module.exports = {
	getInitialDataSet: () => [],
	async getAllEntries(odataRequest) {
		const f = filterOf(odataRequest && odataRequest.url);
		if (!f.Flow || !f.Ver || !f.Step) { return []; }
		return lines(f).map((l, i) => Object.assign({ Flow: f.Flow, Ver: f.Ver, Step: f.Step, Seq: i + 1, Vars: f.Vars || "" }, l));
	}
};
