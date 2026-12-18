// Üretildi: ui/scripts/auth-mock.mjs. Yalnız yerel test.
"use strict";
// SAP OM eşitlemesi yerelde değişiklik bulmaz (ZCL_DH_ORG_SYNC kurulu sistemde sayıyı döndürür).
module.exports = {
	getInitialDataSet: () => require("./Org.json"),
	async executeAction(action) {
		return action.name === "syncFromOm" ? { ItemCount: 0 } : undefined;
	}
};
