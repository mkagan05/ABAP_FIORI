// Üretildi: ui/scripts/sys-mock.mjs. Yalnız yerel test.
"use strict";
// Üretilen tarihler 2026-12-03 gününe göre; en yeni satır bugün olacak biçimde gün eklenir.
function shift(rows, fields) {
	const base = Date.UTC(2026, 11, 3);
	const now = new Date();
	const days = Math.round((Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) - base) / 86400000);
	return JSON.parse(JSON.stringify(rows)).map((r) => {
		for (const f of fields) {
			if (r[f]) { r[f] = new Date(Date.parse(r[f]) + days * 86400000).toISOString().replace("Z", "0000Z"); }
		}
		return r;
	});
}
module.exports = { getInitialDataSet: () => shift(require("./Trash.json"), ["TrashedAt"]) };
