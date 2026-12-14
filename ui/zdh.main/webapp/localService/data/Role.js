// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
// copy: ZBP_R_DH_ROLE gibi "<kod>_COPY" adlı yeni rol; izinler, metinler, uygulama izinleri ve alan kuralları kopyalanır.
let seq = 0;
const newId = () => "00000000-0000-0000-0009-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0");
module.exports = {
	getInitialDataSet: () => require("./Role.json"),
	async executeAction(action, data, keys) {
		if (action.name !== "copy") { return undefined; }
		// Taslaklı BO'da factory action: ResultIsActiveEntity verilmezse sonuç taslaktır (RAP %param-%is_draft).
		const ACT = { IsActiveEntity: !!data && data.ResultIsActiveEntity === true, HasActiveEntity: false, HasDraftEntity: false };
		const [src] = await this.base.fetchEntries(keys);
		const id = newId();
		const row = Object.assign({}, src, ACT, { RoleId: id, Code: String(src.Code).slice(0, 15) + "_COPY" });
		await this.base.addEntry(row);
		for (const name of ["RolePerm", "RoleText", "RoleApp", "FieldRule"]) {
			const o = await this.base.getEntityInterface(name);
			const rows = (await o.fetchEntries({ RoleId: src.RoleId, IsActiveEntity: true })) || [];
			for (const r of rows) { await o.addEntry(Object.assign({}, r, ACT, { RoleId: id })); }
		}
		return row;
	}
};
