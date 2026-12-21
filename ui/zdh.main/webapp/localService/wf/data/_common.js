// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.
"use strict";
const BASE = Date.parse("2026-12-08T10:00:00Z");
const USERS = {"DKARIMOV":"Dilshod Karimov","ARAKHIMOVA":"Aziza Rakhimova","MAYDIN":"Murat Aydın","EPETROVA":"Elena Petrova","BTURSUNOV":"Bekzod Tursunov","NSAIDOVA":"Nilufar Saidova","SIVANOV":"Sergey Ivanov","ZKOC":"Zeynep Koç","JERGASHEV":"Jasur Ergashev","OSMIRNOVA":"Olga Smirnova","SALIYEV":"Sardor Aliyev","MYUSUPOVA":"Malika Yusupova","TESTUSER":"Test Kullanıcısı"};
const ME = "TESTUSER";
// Kaydedilen grafikler (Flow.js yazar, WfTry.js okur): modül önbelleğinde ortak.
const GRAPHS = JSON.parse(JSON.stringify(require("./graphs.json")));
const shift = () => Date.now() - BASE;
const iso = (ms) => new Date(ms).toISOString().replace(/\.(\d{3})Z$/, ".$10000Z");
function shiftRows(rows, fields, days) {
	const d = shift();
	return rows.map((r) => {
		const o = Object.assign({}, r);
		for (const f of fields) {
			if (!o[f]) { continue; }
			o[f] = days ? new Date(Date.parse(o[f]) + Math.round(d / 86400000) * 86400000).toISOString().slice(0, 10)
				: iso(Date.parse(o[f]) + d);
		}
		return o;
	});
}
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
async function addLog(base, row, stepId, event, user, detail) {
	const oLog = await base.base.getEntityInterface("WfLog");
	const all = await oLog.getAllEntries();
	const no = all.filter((l) => l.InstId === row.InstId).reduce((m, l) => Math.max(m, l.LogNo), 0) + 1;
	await oLog.addEntry({ InstId: row.InstId, LogNo: no, DocId: row.DocId, FlowId: row.FlowId, LoggedAt: iso(Date.now()),
		StepId: stepId, StepName: row.StepName || "", Event: event, Uname: user, UserName: USERS[user] || user, Detail: detail });
}
module.exports = { shiftRows, fail, addLog, iso, USERS, ME, GRAPHS };
