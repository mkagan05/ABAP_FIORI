// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const BASE = Date.parse("2026-12-03T12:00:00Z");
const USERS = {"DKARIMOV":"Dilshod Karimov","ARAKHIMOVA":"Aziza Rakhimova","MAYDIN":"Murat Aydın","EPETROVA":"Elena Petrova","BTURSUNOV":"Bekzod Tursunov","NSAIDOVA":"Nilufar Saidova","SIVANOV":"Sergey Ivanov","ZKOC":"Zeynep Koç","JERGASHEV":"Jasur Ergashev","OSMIRNOVA":"Olga Smirnova","SALIYEV":"Sardor Aliyev","MYUSUPOVA":"Malika Yusupova","TESTUSER":"Test Kullanıcısı"};
const ME = "TESTUSER";
const DOCS = {"00000000-0000-0000-0000-0000000000d1":["Fatura 2026-001","INVOICE",1],"00000000-0000-0000-0000-0000000000d2":["Fatura 2026-002","INVOICE",1],"00000000-0000-0000-0000-0000000000d3":["Sözleşme S-17","CONTRACT",2],"00000000-0000-0000-0000-0000000000d4":["Ödeme talimatı · KPT01","ZFI_PAY",1],"00000000-0000-0000-0000-0000000000d5":["SZL-2026-0219 · Buxoro Invest","CONTRACT",1]};
const iso = (ms) => new Date(ms).toISOString().replace(/\.(\d{3})Z$/, ".$10000Z");
function shiftRows(rows, fields, days) {
	const d = Date.now() - BASE;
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
let seq = 0;
function newId() {
	seq++;
	return "00000000-0000-0000-0002-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + seq.toString(16).padStart(4, "0");
}
module.exports = { shiftRows, fail, iso, newId, USERS, ME, DOCS };
