// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
const A = require("./_auth.js");
module.exports = {
	getInitialDataSet: () => [],
	async getAllEntries(req) {
		const d = await A.load(this.base);
		const [uname, doctype, action, no] = ["Uname", "Doctype", "Action", "DocNo"].map((n) => A.filterValue(req, n));
		if (!uname || !doctype || !action) { return []; }
		const doc = no ? A.findDoc(d, no) : null;
		if (no && !doc) { return []; }
		const steps = A.explain(d, uname, doctype, action, doc);
		const verdict = A.decide(steps) ? "P" : "F";
		return steps.map((s) => Object.assign(s, { Uname: uname, Doctype: doctype, Action: action, Verdict: verdict,
			DocNo: no || "", DocId: doc ? doc.DocId : null, DocTitle: doc ? doc.Title : "", OrgId: doc ? doc.OrgId : null }));
	}
};
