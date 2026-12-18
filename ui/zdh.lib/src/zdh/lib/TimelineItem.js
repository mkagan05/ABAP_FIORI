sap.ui.define(["sap/ui/core/Element"], function (Element) {
	"use strict";

	/**
	 * Zaman çizelgesi adımı.
	 * @class
	 * @extends sap.ui.core.Element
	 * @alias zdh.lib.TimelineItem
	 * @public
	 */
	return Element.extend("zdh.lib.TimelineItem", {
		metadata: {
			library: "zdh.lib",
			properties: {
				title: { type: "string", defaultValue: "" },
				text: { type: "string", defaultValue: "" },
				/** done | current | todo | bad */
				state: { type: "string", defaultValue: "done" }
			}
		}
	});
});
