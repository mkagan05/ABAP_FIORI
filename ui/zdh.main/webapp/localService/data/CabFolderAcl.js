// Üretildi: ui/scripts/content-mock.mjs. Yalnız yerel test.
"use strict";
function has(n, name, seen) {
	if (!n || typeof n !== "object" || seen.has(n)) { return false; }
	seen.add(n);
	if (n.identifier === name) { return true; }
	return Object.values(n).some((v) => has(v, name, seen));
}
module.exports = {
	getInitialDataSet: () => require("./CabFolderAcl.json"),
	async getAllEntries(req) {
		const rows = await this.base.getAllEntries(req);
		// İstek yoksa sahte sunucunun kendi iç okuması (grant/revoke): hepsi.
		return !req || has(req.filterDefinition, "FolderId", new Set()) ? rows : [];
	}
};
