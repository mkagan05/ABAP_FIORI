// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
// Kilitle / kilidi aç: ZBP_R_DH_USER gibi UserLock alt satırını yazar ya da siler (gösterim alanları da güncellenir).
const ME = "KAGAN";
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
module.exports = {
	getInitialDataSet: () => require("./User.json"),
	async executeAction(action, data, keys) {
		const oLock = await this.base.getEntityInterface("UserLock");
		const k = { Uname: keys.Uname, IsActiveEntity: true };
		if (action.name === "lock") {
			const reason = String((data && data.Reason) || "").trim();
			if (!reason) { fail(this, "156", "Kilit nedeni zorunlu"); }
			const [old] = await oLock.fetchEntries(k);
			const row = { Uname: keys.Uname, LockedBy: ME, LockedAt: new Date().toISOString().replace("Z", "0000Z"), Reason: reason };
			if (old) { await oLock.updateEntry(k, row); } else {
				await oLock.addEntry(Object.assign(row, { IsActiveEntity: true, HasActiveEntity: false, HasDraftEntity: false }));
			}
			await this.base.updateEntry(keys, { Locked: true, LockReason: reason });
		} else if (action.name === "syncFromSap") {
			return { ItemCount: 0 };
		} else if (action.name === "unlock") {
			const [old] = await oLock.fetchEntries(k);
			if (old) { await oLock.removeEntry(k); }
			await this.base.updateEntry(keys, { Locked: false, LockReason: "" });
		} else {
			return undefined;
		}
		const [row] = await this.base.fetchEntries(keys);
		return row;
	}
};
