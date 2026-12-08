sap.ui.define(["sap/ui/model/json/JSONModel"], function (JSONModel) {
	"use strict";

	/**
	 * Kabinet ekranı durumu: seçili klasör (ağaçtan ya da ağaç haritasından).
	 */
	return JSONModel.extend("zdh.cabinet.model.CabinetState", {
		constructor: function () {
			JSONModel.call(this, { selectedId: "", selectedText: "", busy: false, treemap: null });
		},

		select: function (sId, sText) {
			this.setProperty("/selectedId", sId || "");
			this.setProperty("/selectedText", sText || "");
		},

		/**
		 * @param {{data: ({id: string, name: string}|null)}} oParams EChart chartClick parametreleri
		 * @returns {boolean} seçim değişti mi
		 */
		selectFromChart: function (oParams) {
			var oData = oParams && oParams.data;
			if (!oData || !oData.id) {
				return false;
			}
			this.select(oData.id, oData.name);
			return true;
		}
	});
});
