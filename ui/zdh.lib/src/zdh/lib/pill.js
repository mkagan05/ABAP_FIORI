sap.ui.define([], function () {
	"use strict";

	// Prototip core.js PILL renk eşlemesi; metin yerine dilden bağımsız durum kodu kullanılır.
	var TONES = {
		Success: ["signed", "online", "active", "connected", "ontime", "done", "published", "answered", "sent",
			"accepted", "final", "success", "effective", "approved"],
		Warning: ["inflow", "warning", "atrisk", "waiting", "awaitreply", "awaitapproval", "editing", "revision"],
		Error: ["rejected", "offline", "locked", "late", "high", "overdue", "error", "denied", "withdrawn"],
		Information: ["archived", "inprogress", "registered", "routed", "interim", "new"],
		Indication06: ["planned", "checkedout", "finalpending", "designing"]
	};
	var MAP = {};
	Object.keys(TONES).forEach(function (sState) {
		TONES[sState].forEach(function (sCode) { MAP[sCode] = sState; });
	});

	/**
	 * Durum kodu → sap.m.ObjectStatus durumu (sap.ui.core.ValueState / IndicationColor).
	 * @namespace zdh.lib.pill
	 * @public
	 */
	return {
		state: function (sCode) {
			return MAP[sCode] || "None";
		}
	};
});
