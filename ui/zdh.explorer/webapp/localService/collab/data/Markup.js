// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
const { shiftRows, fail, iso, newId, USERS, ME } = require("./_common");
const KINDS = { H: ["x", "y", "w", "h"], N: ["x", "y"], S: ["x", "y"], D: ["pts"] };
function check(base, m) {
	if (!(m.PageNo >= 1)) { fail(base, "130", "İşaret geçersiz: PAGE"); }
	if (!KINDS[m.Kind]) { fail(base, "130", "İşaret geçersiz: KIND"); }
	let g;
	try { g = JSON.parse(m.Geom || ""); } catch (e) { fail(base, "130", "İşaret geçersiz: GEOM"); }
	const nums = m.Kind === "D" ? [].concat.apply([], g.pts || []) : KINDS[m.Kind].map((k) => g[k]);
	if ((m.Kind === "D" && !((g.pts || []).length >= 2 && g.pts.length <= 500)) ||
		nums.some((n) => typeof n !== "number" || n < 0 || n > 1)) { fail(base, "130", "İşaret geçersiz: GEOM"); }
	if ((m.Text || "").length > 500) { fail(base, "130", "İşaret geçersiz: TEXT"); }
}
module.exports = {
	getInitialDataSet: () => shiftRows(require("./Markup.json"), ["CreatedAt"]).map((m) => Object.assign(m, { IsMine: m.CreatedBy === ME })),
	async addEntry(entry) {
		check(this, entry);
		Object.assign(entry, { MarkId: entry.MarkId || newId(), CreatedBy: ME, CreatedByName: USERS[ME], CreatedAt: iso(Date.now()),
			IsMine: true });
		return this.base.addEntry(entry);
	},
	async updateEntry(keys, data) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.CreatedBy !== ME) { fail(this, "131", "Yalnız işareti ekleyen ya da yönetici silebilir"); }
		check(this, Object.assign({}, row, data));
		return this.base.updateEntry(keys, data);
	},
	async removeEntry(keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (row && row.CreatedBy !== ME) { fail(this, "131", "Yalnız işareti ekleyen ya da yönetici silebilir"); }
		return this.base.removeEntry(keys);
	}
};
