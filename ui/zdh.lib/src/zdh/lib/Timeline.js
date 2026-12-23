sap.ui.define(["sap/ui/core/Control", "./TimelineItem"], function (Control) {
	"use strict";

	var STATE_CLASS = { done: "zdhTlDone", current: "zdhTlCurrent", todo: "zdhTlTodo", bad: "zdhTlBad" };

	/**
	 * Dikey zaman çizelgesi (prototip DH.timeline): durum noktası, bağlantı çizgisi, başlık ve açıklama.
	 * @class
	 * @extends sap.ui.core.Control
	 * @alias zdh.lib.Timeline
	 * @public
	 */
	return Control.extend("zdh.lib.Timeline", {
		metadata: {
			library: "zdh.lib",
			defaultAggregation: "items",
			aggregations: {
				items: { type: "zdh.lib.TimelineItem", multiple: true, singularName: "item" }
			}
		},

		renderer: {
			apiVersion: 2,
			render: function (oRm, oTl) {
				var aItems = oTl.getItems();
				oRm.openStart("div", oTl).class("zdhTl").attr("role", "list").openEnd();
				aItems.forEach(function (oItem, i) {
					var sState = STATE_CLASS[oItem.getState()] ? oItem.getState() : "done";
					oRm.openStart("div", oItem).class("zdhTlStep").class(STATE_CLASS[sState]).attr("role", "listitem");
					if (sState === "current") {
						oRm.attr("aria-current", "step");
					}
					oRm.openEnd();
					oRm.openStart("div").class("zdhTlRail").attr("aria-hidden", "true").openEnd();
					oRm.voidStart("span").class("zdhTlDot").voidEnd();
					if (i < aItems.length - 1) {
						oRm.voidStart("span").class("zdhTlLine").voidEnd();
					}
					oRm.close("div");
					oRm.openStart("div").class("zdhTlBody").openEnd();
					oRm.openStart("span").class("zdhTlTitle").openEnd().text(oItem.getTitle()).close("span");
					if (oItem.getText()) {
						oRm.openStart("span").class("zdhTlText").openEnd().text(oItem.getText()).close("span");
					}
					oRm.close("div");
					oRm.close("div");
				});
				oRm.close("div");
			}
		}
	});
});
