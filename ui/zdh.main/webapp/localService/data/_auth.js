// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test. ZCL_DH_AUTH kurallarının JS karşılığı.
"use strict";
const TODAY = "2026-12-04";
const ACTIONS = ["RD", "DW", "UP", "CH", "DL", "PR", "SH", "WF", "SG"];
const active = (a) => a.filter((r) => r.IsActiveEntity !== false);
async function all(base, name) {
	return active(await (await base.getEntityInterface(name)).getAllEntries());
}
/** Süzgeçteki ad eq 'değer' karşılaştırmasının değeri (iç içe and dahil). */
function filterValue(req, name) {
	let found;
	(function walk(n) {
		if (!n || typeof n !== "object" || found !== undefined) { return; }
		if (n.identifier === name && n.literal !== undefined) {
			found = String(n.literal).replace(/^'(.*)'$/, "$1").replace(/''/g, "'");
			return;
		}
		Object.values(n).forEach(walk);
	})(req && req.filterDefinition);
	return found;
}
async function load(base) {
	const [orgs, users, locks, assigns, perms, rules, types, docs] = await Promise.all(["Org", "User", "UserLock",
		"UserRole", "RolePerm", "FieldRule", "DocType", "Document"].map((n) => all(base, n).catch(() => [])));
	return { orgs, users, locks, assigns, perms, rules, types, docs };
}
const valid = (a) => (!a.ValidFrom || a.ValidFrom <= TODAY) && (!a.ValidTo || a.ValidTo >= TODAY);
function subtree(d, root) {
	const out = [root];
	for (let i = 0; i < out.length; i++) {
		d.orgs.filter((o) => o.ParentId === out[i]).forEach((o) => out.push(o.OrgId));
	}
	return out;
}
/** Kapsam görünümü (ZI_DH_RoleCover): atamanın kapsadığı birimler. */
function cover(d, a, home) {
	const scope = a.Scope || "B";
	if (scope === "A") { return d.orgs.map((o) => o.OrgId); }
	if (scope === "B") { return a.InclSub ? subtree(d, a.OrgId) : [a.OrgId]; }
	if (!home) { return []; }
	if (scope === "O") { return subtree(d, home); }
	const unit = d.orgs.find((o) => o.OrgId === home);
	return unit && unit.ParentId ? subtree(d, unit.ParentId) : [];
}
const hasPerm = (d, role, doctype, action) =>
	d.perms.some((p) => p.RoleId === role && p.Action === action && (p.Doctype === doctype || p.Doctype === "*"));
function fieldRules(d, roles, doctype) {
	const fields = [...new Set(d.rules.filter((r) => roles.includes(r.RoleId) && (r.Doctype === doctype || r.Doctype === "*"))
		.map((r) => r.Fieldname))].sort();
	return fields.map((f) => {
		const own = roles.map((role) => d.rules.filter((r) => r.RoleId === role && r.Fieldname === f &&
			(r.Doctype === doctype || r.Doctype === "*")).map((r) => r.RuleCode));
		if (own.some((x) => !x.length)) { return ""; }
		const flat = own.flat();
		const rule = ["R", "M", "H"].find((x) => flat.includes(x));
		return rule ? f + "=" + rule : "";
	}).filter(Boolean).join(",");
}
function matrix(d, uname) {
	const locked = d.locks.some((l) => l.Uname === uname);
	const mine = d.assigns.filter((a) => a.Uname === uname && valid(a));
	return d.types.map((t) => t.Doctype).sort().flatMap((dt) => ACTIONS.map((act) => {
		const src = mine.filter((a) => hasPerm(d, a.RoleId, dt, act)).map((a) => a.RoleId + ":" + (a.Scope || "B") + ":" + a.OrgId);
		return { Uname: uname, Doctype: dt, Action: act, Allowed: src.length > 0 && !locked, Locked: locked, Sources: src.join(";") };
	}));
}
function findDoc(d, no) {
	const s = String(no || "").trim().toLowerCase();
	return d.docs.find((x) => String(x.DocId).toLowerCase() === s || String(x.Title || "").toLowerCase() === s);
}
function explain(d, uname, doctype, action, doc) {
	const steps = [];
	const step = (no, result, detail) => steps.push({ StepNo: no, Outcome: result, Detail: detail || "" });
	const locked = d.locks.some((l) => l.Uname === uname);
	const user = d.users.find((u) => u.Uname === uname) || {};
	const mine = d.assigns.filter((a) => a.Uname === uname && valid(a));
	const roles = [...new Set(mine.map((a) => a.RoleId))];
	step(1, locked ? "F" : "P", locked ? "LOCKED" : "");
	step(2, "N");
	const permitted = mine.filter((a) => hasPerm(d, a.RoleId, doctype, action));
	step(3, permitted.length ? "P" : "F", permitted.length ? "" : "NOPERM");
	if (!doc) {
		step(4, "N"); step(5, "N");
	} else if (!permitted.length) {
		step(4, "F", "NOPERM"); step(5, "N");
	} else {
		const covering = locked ? [] : permitted.filter((a) => cover(d, a, user.OrgId).includes(doc.OrgId));
		if (covering.length) {
			const max = Math.max.apply(null, covering.map((a) => Number(a.ConfLevel) || 0));
			step(4, "P");
			step(5, Number(doc.ConfLevel) > max ? "F" : "P", Number(doc.ConfLevel) > max ? "CONF" : "");
		} else {
			const noHome = !user.OrgId && permitted.some((a) => a.Scope === "O" || a.Scope === "S");
			step(4, "F", noHome ? "NOHOME" : "SCOPE"); step(5, "N");
		}
	}
	step(6, "N");
	const f = fieldRules(d, roles, doctype);
	step(7, f ? "P" : "N", f ? "FIELDS:" + f : "");
	return steps;
}
function decide(steps) {
	const r = (n) => steps[n - 1].Outcome;
	if (r(1) === "F" || r(2) === "F") { return false; }
	if (r(6) === "P") { return true; }
	return ![3, 4, 5].some((n) => r(n) === "F");
}
module.exports = { load, filterValue, matrix, explain, decide, findDoc };
