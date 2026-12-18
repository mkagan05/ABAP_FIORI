// Üretildi: ui/scripts/qm-mock.mjs. Yalnız yerel test.
"use strict";
const USERS = {"DKARIMOV":"Dilshod Karimov","ARAKHIMOVA":"Aziza Rakhimova","MAYDIN":"Murat Aydın","EPETROVA":"Elena Petrova","BTURSUNOV":"Bekzod Tursunov","NSAIDOVA":"Nilufar Saidova","SIVANOV":"Sergey Ivanov","ZKOC":"Zeynep Koç","JERGASHEV":"Jasur Ergashev","OSMIRNOVA":"Olga Smirnova","SALIYEV":"Sardor Aliyev","MYUSUPOVA":"Malika Yusupova","TESTUSER":"Test Kullanıcısı"};
const UNITS = [{"code":"HQ-KAL","OrgId":"00000000-0000-0000-0000-0000000008a0","Text":"Merkez / Kalite yönetimi","mgr":"MYUSUPOVA"},{"code":"EN-SA","OrgId":"00000000-0000-0000-0000-0000000008a1","Text":"Enerji / Satınalma","mgr":"EPETROVA"},{"code":"IN-PR","OrgId":"00000000-0000-0000-0000-0000000008a2","Text":"İnşaat / Proje ve teknik","mgr":"BTURSUNOV"},{"code":"LG-SA","OrgId":"00000000-0000-0000-0000-0000000008a3","Text":"Lojistik / Satınalma","mgr":"JERGASHEV"},{"code":"TX-UR","OrgId":"00000000-0000-0000-0000-0000000008a4","Text":"Tekstil / Üretim","mgr":"SIVANOV"}];
const ME = "TESTUSER";
const iso = (ms) => new Date(ms).toISOString().replace(/\.(\d{3})Z$/, ".$10000Z");
const today = () => new Date().toISOString().slice(0, 10);
// Kiracı (sap-client) başına: o kiracının bu yılki en büyük numarası + 1 (ZDH_NUM yıl sayacı gibi).
function nextCr(all) {
	const pre = "DDT-" + today().slice(0, 4) + "-";
	const max = all.filter((x) => (x.CrNo || "").startsWith(pre)).reduce((m, x) => Math.max(m, Number(x.CrNo.slice(pre.length)) || 0), 0);
	return pre + String(max + 1).padStart(4, "0");
}
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
// Ay ekle; gün hedef ayın son gününe kırpılır (ZCL_DH_QDM=>next_review).
function addMonths(from, months) {
	const y = Number(from.slice(0, 4)), m = Number(from.slice(5, 7)) - 1 + months, day = Number(from.slice(8, 10));
	const last = new Date(Date.UTC(y, m + 1, 0)).getUTCDate();
	return new Date(Date.UTC(y, m, Math.min(day, last))).toISOString().slice(0, 10);
}
const MATRIX = { release: "TR", startRevision: "E", reviewed: "E", withdraw: "ER", remind: "E" };
function check(base, row, action) {
	if (MATRIX[action].indexOf(row.Status) < 0) { fail(base, "140", "Bu durumda yapılamaz: " + row.Status + " → " + action); }
}
// Varlık arayüzünün updateEntry'si satırı değiştirir (birleştirmez): önce okunur, sonra birleştirilir.
async function merge(iface, keys, changes) {
	const [row] = await iface.fetchEntries(keys);
	if (row) { await iface.updateEntry(keys, Object.assign({}, row, changes)); }
}
// Dokümanın verilen durumlardaki talepleri tek değişiklikle kapatılır (yayın: A→C, geri çekme: N/A→R).
async function closeCrs(self, qdocId, statuses, changes) {
	const oCr = await self.base.getEntityInterface("QCr");
	for (const r of (await oCr.getAllEntries()).filter((x) => x.QdocId === qdocId && statuses.indexOf(x.Status) >= 0)) {
		await merge(oCr, { CrId: r.CrId }, changes);
	}
}
// Dokümanın bekleyen (P) onaylarından süzgece uyanlar silinir; onaylananlar kalır.
async function dropAcks(self, qdocId, fnWhich) {
	const oAck = await self.base.getEntityInterface("QAck");
	for (const a of (await oAck.getAllEntries()).filter((x) => x.QdocId === qdocId && x.Status === "P" && fnWhich(x))) {
		await oAck.removeEntry({ QdocId: a.QdocId, Rev: a.Rev, Uname: a.Uname });
	}
}
// Kullanıcının düzenlediği alanlar: yalnız T/R iken (RAP özelliği update). Durum ve sayılar eylemlerle değişir.
const EDITABLE = ["Code", "Cat", "ProcCode", "ReviewMonths", "AckReq", "Owner"];
module.exports = { USERS, UNITS, ME, iso, today, nextCr, fail, addMonths, check, merge, closeCrs, dropAcks, EDITABLE };
