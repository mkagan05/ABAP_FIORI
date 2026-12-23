// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, newId, USERS, ME, DOCS } = require("./_common");
const LINK = "https://dochub.example/s/7KQ2-M9XA";
function allowed(email, domains) {
	const host = email.split("@")[1].toLowerCase();
	const list = domains.split(",").map((d) => d.trim().toLowerCase()).filter(Boolean);
	return !list.length || list.some((d) => d.startsWith("*.") ? host === d.slice(2) || host.endsWith(d.slice(1)) : host === d);
}
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Share.json"), ["ExpiresAt", "CreatedAt", "DecidedAt"]),
	async executeAction(action, data, keys) {
		if (action.name === "createShare") {
			// Arka uçla aynı sıra ve iletiler (ZCL_DH_SHARE=>prepare).
			const oRules = await this.base.getEntityInterface("ShareRules");
			const rules = (await oRules.getAllEntries())[0];
			const doc = DOCS[data.DocId];
			if (!doc) { fail(this, "100", "Belgeyi paylaşma izniniz yok"); }
			const external = data.Kind === "E" || data.Kind === "L";
			if (external && !rules.LinksActive) { fail(this, "101", "Dış paylaşım adresi tanımlı değil (SHARE_BASE_URL)"); }
			if (external && doc[2] > rules.ExtMaxConf) { fail(this, "102", "Bu gizlilikteki belge dışarı paylaşılamaz"); }
			const seconds = (Date.parse(data.ExpiresAt) - Date.now()) / 1000;
			if (!(seconds > 0) || (external && seconds > rules.MaxDays * 86400 + 60)) {
				fail(this, "104", "Paylaşım süresi en çok " + rules.MaxDays + " gün");
			}
			if (data.Kind === "L" && doc[2] > rules.NoPwMaxConf && !data.Password) { fail(this, "105", "Bu gizlilikte parola zorunlu"); }
			let to = (data.Recipients || "").split(/[,;\s]+/).filter(Boolean);
			if (data.Kind === "L") { to = [""]; } else if (!to.length) { fail(this, "106", "Geçerli bir e-posta adresi yazın: "); }
			if (data.Kind === "E") {
				for (const m of to) {
					if (!/^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(m)) { fail(this, "106", "Geçerli bir e-posta adresi yazın: " + m); }
					if (!allowed(m, rules.Domains)) { fail(this, "103", "Alan adı izinli değil: " + m.split("@")[1]); }
				}
			}
			const result = [];
			for (const r of to) {
				const row = { ShareId: newId(), TargetKind: "D", TargetId: data.DocId, Kind: data.Kind, Recipient: r, Perm: data.Perm,
					ExpiresAt: data.ExpiresAt, HasPassword: !!data.Password, MaxViews: data.MaxViews || 0, Views: 0,
					Watermark: !!data.Watermark, OtpReq: !!data.OtpReq || (data.Kind === "E" && doc[2] > rules.NoPwMaxConf),
					NotifyRead: !!data.NotifyRead, Status: "A", EffStatus: "A", Subject: data.Subject || "", Message: data.Message || "",
					CreatedBy: ME, CreatedByName: USERS[ME], CreatedAt: iso(Date.now()), DecidedBy: "", DecidedAt: null,
					DocTitle: doc[0], DocType: doc[1] };
				await this.base.addEntry(row);
				if (data.Kind === "I") {
					const oGrant = await this.base.getEntityInterface("DocGrant");
					await oGrant.addEntry({ DocId: data.DocId, Uname: r.toUpperCase(), UserName: USERS[r.toUpperCase()] || r,
						Perm: data.Perm, ValidTo: data.ExpiresAt.slice(0, 10), GrantedBy: ME, GrantedByName: USERS[ME],
						GrantedAt: row.CreatedAt, ShareId: row.ShareId });
				}
				result.push({ ShareId: row.ShareId, Kind: row.Kind, Recipient: r, Status: "A", Url: data.Kind === "L" ? LINK : "" });
			}
			return result;
		}
		const [row] = await this.base.fetchEntries(keys);
		let patch;
		if (action.name === "revoke") {
			if (row.CreatedBy !== ME && row.CreatedBy !== "ARAKHIMOVA" && row.CreatedBy !== "MAYDIN") {
				fail(this, "100", "Belgeyi paylaşma izniniz yok");
			}
			patch = { Status: "X", EffStatus: "X" };
		} else {
			if (row.Status !== "P") { fail(this, "108", "Yalnız birim yöneticisi onaylayabilir"); }
			const st = action.name === "approve" ? "A" : "J";
			patch = { Status: st, EffStatus: st, DecidedBy: ME, DecidedAt: iso(Date.now()) };
		}
		await this.base.updateEntry(keys, patch);
		return Object.assign({}, row, patch);
	}
};
