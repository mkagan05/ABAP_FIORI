// Üretildi: ui/scripts/reg-mock.mjs. Yalnız yerel test.
"use strict";
const USERS = {"DKARIMOV":"Dilshod Karimov","EPETROVA":"Elena Petrova","BTURSUNOV":"Bekzod Tursunov","SIVANOV":"Sergey Ivanov","ZKOC":"Zeynep Koç","JERGASHEV":"Jasur Ergashev","MAYDIN":"Murat Aydın","TESTUSER":"Test Kullanıcısı"};
const UNITS = [{"code":"EN-HK","OrgId":"00000000-0000-0000-0000-0000000006a0","Text":"Hukuk","path":"Enerji / Hukuk","mgr":"ZKOC"},{"code":"HQ-FN","OrgId":"00000000-0000-0000-0000-0000000006a1","Text":"Finans","path":"Merkez / Finans","mgr":"SIVANOV"},{"code":"EN-SA","OrgId":"00000000-0000-0000-0000-0000000006a2","Text":"Satınalma","path":"Enerji / Satınalma","mgr":"EPETROVA"},{"code":"IN-SL","OrgId":"00000000-0000-0000-0000-0000000006a3","Text":"Satış","path":"İnşaat / Satış","mgr":"BTURSUNOV"},{"code":"TX-HK","OrgId":"00000000-0000-0000-0000-0000000006a4","Text":"Hukuk","path":"Tekstil / Hukuk","mgr":"ZKOC"},{"code":"EN-MH","OrgId":"00000000-0000-0000-0000-0000000006a5","Text":"Muhasebe","path":"Enerji / Muhasebe","mgr":"MAYDIN"}];
const FOLDERS = [{"FolderId":"00000000-0000-0000-0000-00000000f100","Text":"Gelen-giden evrak"},{"FolderId":"00000000-0000-0000-0000-00000000f101","Text":"2026"},{"FolderId":"00000000-0000-0000-0000-00000000f111","Text":"Kasım"},{"FolderId":"00000000-0000-0000-0000-00000000f112","Text":"Aralık"},{"FolderId":"00000000-0000-0000-0000-00000000f200","Text":"Sözleşmeler / Navoi Metall / Yazışmalar"},{"FolderId":"00000000-0000-0000-0000-00000000f201","Text":"Vergi / 2026 / Yazışmalar"}];
const ME = "TESTUSER";
const iso = (ms) => new Date(ms).toISOString().replace(/\.(\d{3})Z$/, ".$10000Z");
const today = () => new Date().toISOString().slice(0, 10);
let counter = { I: 4531, O: 4531 };
function nextNo(dir) {
	const n = counter[dir]++;
	return (dir === "I" ? "GLN" : "GDN") + "-" + today().slice(0, 4) + "-" + String(n).padStart(6, "0");
}
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
// İş günü: hafta içi (REG_CALENDAR boş); W3/W10 kayıt gününden sonraki iş günleri, D30 takvim günü.
function dueDate(from, rule) {
	if (!rule) { return null; }
	const d = new Date(from + "T00:00:00Z");
	if (rule === "D30") { d.setUTCDate(d.getUTCDate() + 30); return d.toISOString().slice(0, 10); }
	let left = rule === "W3" ? 3 : 10;
	while (left > 0) {
		d.setUTCDate(d.getUTCDate() + 1);
		if (d.getUTCDay() !== 0 && d.getUTCDay() !== 6) { left--; }
	}
	return d.toISOString().slice(0, 10);
}
const MONTHS = ["Ocak", "Şubat", "Mart", "Nisan", "Mayıs", "Haziran", "Temmuz", "Ağustos", "Eylül", "Ekim", "Kasım", "Aralık"];
async function addLog(base, row, event, extra) {
	const oLog = await base.base.getEntityInterface("RegLog");
	const all = await oLog.getAllEntries();
	const no = all.filter((l) => l.RegId === row.RegId).reduce((m, l) => Math.max(m, l.LogNo), 0) + 1;
	const unit = UNITS.find((u) => u.OrgId === row.OrgId);
	await oLog.addEntry(Object.assign({ RegId: row.RegId, LogNo: no, Ts: iso(Date.now()), Event: event, Uname: ME,
		UserName: USERS[ME], OrgId: row.OrgId, OrgPath: unit ? unit.path : "", Resp: row.Resp, RespName: USERS[row.Resp] || row.Resp,
		Note: "" }, extra || {}));
}
const unitOf = (id) => UNITS.find((u) => u.OrgId === id);
// check_transition (Ruling 2)
const MATRIX = { I: { register: ["D", "H"], route: ["HW", "H"], reply: ["HW", "W"], close: ["HWA", "C"] },
	O: { register: ["D", "P"], send: ["P", "S"] } };
function transition(base, row, action) {
	const m = (MATRIX[row.Dir] || {})[action];
	if (!m || m[0].indexOf(row.Status) < 0) { fail(base, "140", "Bu durumda yapılamaz: " + row.Status + " → " + action); }
	return m[1];
}
function required(base, row) {
	const need = ["Party", "Subject", "OrgId"].concat(row.Dir === "I" ? ["Rtype", "Channel"] : []);
	const miss = need.find((f) => !row[f]);
	if (miss) { fail(base, "137", "Zorunlu alan boş: " + miss); }
}
module.exports = { USERS, UNITS, FOLDERS, ME, iso, today, nextNo, fail, dueDate, MONTHS, addLog, unitOf, transition, required };
