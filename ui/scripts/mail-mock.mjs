// zdh.main sahte E-posta kutusu (M8): ZC_DH_MailInbox / ZC_DH_MailAttachment verisi ve eylem işleyicisi.
// merge-main-mock.mjs çağırır; elle düzenlemeyin.
import { writeFileSync } from "node:fs";
import { join } from "node:path";
const OUT = "zdh.main/webapp/localService/data";
const RULE1 = "00000000-0000-0000-000e-000000000001";
const ORG = "00000000-0000-0000-0007-000000000010";
const M1 = "00000000-0000-0000-000d-000000000001";
const M2 = "00000000-0000-0000-000d-000000000002";
const M3 = "00000000-0000-0000-000d-000000000003";
const b64 = (s) => Buffer.from(s).toString("base64");
// Küçük, geçerli PDF (tek boş sayfa).
const PDF = "%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj\n" +
	"3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 200 200]>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n";
// 1×1 PNG.
const PNG = "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==";
const mail = (id, from, subj, at, status) => ({ MailId: id, RuleId: RULE1, FromAddr: from, Subject: subj, ReceivedAt: at,
	Status: status, DoneBy: "", DoneAt: null, DocIds: "", Doctype: "INVOICE", OrgId: ORG, FolderId: null, AttCount: 0 });
const inbox = [
	mail(M1, "billing@supplier.example", "Fatura 2026/0412", "2026-12-13T08:15:00.0000000Z", "N"),
	mail(M2, "accounts@vendor.example", "Invoice INV-7781", "2026-12-12T14:02:00.0000000Z", "N"),
	mail(M3, "billing@supplier.example", "Fatura 2026/0398", "2026-12-01T09:40:00.0000000Z", "I")
];
const att = [
	{ MailId: M1, AttNo: 1, FileName: "fatura-2026-0412.pdf", Mime: "application/pdf", Content: b64(PDF) },
	{ MailId: M1, AttNo: 2, FileName: "irsaliye.png", Mime: "image/png", Content: PNG },
	{ MailId: M2, AttNo: 1, FileName: "INV-7781.pdf", Mime: "application/pdf", Content: b64(PDF) },
	{ MailId: M3, AttNo: 1, FileName: "fatura-2026-0398.pdf", Mime: "application/pdf", Content: b64(PDF) }
].map((o) => Object.assign(o, { FileSize: Buffer.from(o.Content, "base64").length }));
for (const m of inbox) { m.AttCount = att.filter((a) => a.MailId === m.MailId).length; }
writeFileSync(join(OUT, "MailInbox.json"), JSON.stringify(inbox, null, 1) + "\n");
writeFileSync(join(OUT, "MailAttachment.json"), JSON.stringify(att, null, 1) + "\n");
writeFileSync(join(OUT, "MailInbox.js"), `// Üretildi: ui/scripts/mail-mock.mjs. Yalnız yerel test.
"use strict";
// markImported / dismiss: ZCL_DH_MAIL_STORE gibi; yalnız yeni (N) posta işlenir, aksi 175.
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
module.exports = {
	getInitialDataSet: () => require("./MailInbox.json"),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (!row) { fail(this, "040", "Not authorized"); }
		if (row.Status !== "N") { fail(this, "175", "This mail has already been processed"); }
		const patch = { DoneBy: "TESTUSER", DoneAt: new Date().toISOString().replace("Z", "0000Z") };
		if (action.name === "markImported") {
			Object.assign(patch, { Status: "I", DocIds: String(data.DocIds || "") });
		} else if (action.name === "dismiss") {
			patch.Status = "X";
		} else {
			return undefined;
		}
		await this.base.updateEntry(keys, patch);
		return Object.assign({}, row, patch);
	}
};
`);
