sap.ui.define(["sap/ui/core/UIComponent"], function (UIComponent) {
	"use strict";

	/**
	 * DocHub belge yükleme (FLP: DocHubDocument-upload, isteğe bağlı Folder parametresi).
	 */
	return UIComponent.extend("zdh.upload.Component", {
		metadata: {
			manifest: "json"
		},

		/** @returns {string} başlangıç klasörü (FLP parametresi Folder) veya boş */
		getStartupFolder: function () {
			var mParams = (this.getComponentData() || {}).startupParameters || {};
			return (mParams.Folder && mParams.Folder[0]) || "";
		}
	});
});
