// Üretildi: ui/scripts/collab-mock.mjs. Yalnız yerel test.
"use strict";
module.exports = {
	getInitialDataSet: () => require("./DocText.json"),
	async getAllEntries(odataRequest) {
		const all = await this.base.getAllEntries(odataRequest);
		const url = odataRequest && odataRequest.url ? decodeURIComponent(String(odataRequest.url)) : "";
		if (!url) { return all; }
		const asked = /VerNo eq (\d+)/.exec(url);
		const cur = {};
		for (const r of all) { cur[r.DocId] = Math.max(cur[r.DocId] || 0, r.VerNo); }
		return all.filter((r) => r.VerNo === (asked ? Number(asked[1]) : cur[r.DocId]));
	}
};
