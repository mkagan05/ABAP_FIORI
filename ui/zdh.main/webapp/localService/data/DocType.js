// Üretildi: ui/scripts/types-mock.mjs. Yalnız yerel test.
"use strict";
// suggestFields: ZCL_DH_DTYPE_SUGGEST gibi; tanımlı olmayan en çok 3 alan. Yasal dayanak "HATA" kaydı reddedilir
// (OPA: kaydetme hatasında eski değer kalır).
const DD = {"BKPF":[["BUKRS","C",4],["BELNR","C",10],["GJAHR","N",4],["BLART","C",2],["BLDAT","D",8],["BUDAT","D",8],["XBLNR","C",16],["WAERS","C",5],["BKTXT","C",25]],"VBAK":[["VBELN","C",10],["AUART","C",4],["VKORG","C",4],["KUNNR","C",10],["GUEBG","D",8],["GUEEN","D",8],["NETWR","N",15],["WAERK","C",5]],"PREL":[["PERNR","N",8],["ENAME","C",40],["BUKRS","C",4],["ORGEH","N",8],["PLANS","N",8]]};
module.exports = {
	getInitialDataSet: () => require("./DocType.json"),
	async onBeforeUpdateEntry(keys, data) {
		if (data && data.LegalBasis === "HATA") {
			this.throwError("Yasal dayanak kaydedilemedi", 400, { error: { code: "ZDH_MSG/999", message: "Yasal dayanak kaydedilemedi" } });
		}
	},
	async executeAction(action, data) {
		if (action.name !== "suggestFields") { return undefined; }
		const sObj = String(data.SapObj || "").toUpperCase();
		const oFields = await this.base.getEntityInterface("DocTypeField");
		const aHave = ((await oFields.fetchEntries({ Doctype: data.Doctype, IsActiveEntity: true })) || []).map((f) => f.Fieldname);
		return (DD[sObj] || []).filter((f) => aHave.indexOf(f[0]) < 0).slice(0, 3)
			.map((f) => ({ Fieldname: f[0], Ftype: f[1], Flen: f[2], SapSrc: sObj + "-" + f[0] }));
	}
};
