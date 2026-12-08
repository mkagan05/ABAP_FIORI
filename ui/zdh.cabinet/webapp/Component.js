sap.ui.define(["sap/ui/core/UIComponent"], function (UIComponent) {
	"use strict";

	/**
	 * DocHub kabinetler: klasör ağacı, doluluk haritası, klasördeki belgeler (FLP: DocHubCabinet-display, isteğe bağlı Folder).
	 */
	return UIComponent.extend("zdh.cabinet.Component", {
		metadata: {
			manifest: "json"
		},

		/** @returns {string} başlangıçta seçilecek klasör (FLP parametresi Folder) veya boş */
		getStartupFolder: function () {
			var mParams = (this.getComponentData() || {}).startupParameters || {};
			return (mParams.Folder && mParams.Folder[0]) || "";
		}
	});
});
