sap.ui.define(["sap/ui/base/Object", "sap/ui/model/json/JSONModel"], function (BaseObject, JSONModel) {
	"use strict";

	function node(o) {
		return { id: o.id, text: o.text, loaded: false, nodes: [{ placeholder: true, text: "…" }] };
	}

	/**
	 * Klasör ağacı (sap.m.Tree için JSON): kökler önce, alt klasörler düğüm açılınca okunur.
	 * Okunmamış düğümde tek bir yer tutucu çocuk vardır; bu sayede ağaç onu açılabilir gösterir.
	 */
	var FolderTree = BaseObject.extend("zdh.cabinet.model.FolderTree", {
		/**
		 * @param {function(string): Promise<{id: string, text: string}[]>} fnLoadChildren üst klasörün çocukları
		 */
		constructor: function (fnLoadChildren) {
			BaseObject.call(this);
			this._fnLoad = fnLoadChildren;
			this._oModel = new JSONModel({ nodes: [] });
			this._oModel.setSizeLimit(10000);
		},

		/** @returns {sap.ui.model.json.JSONModel} ağaç modeli */
		getModel: function () {
			return this._oModel;
		},

		/** @returns {Promise} kökler yüklenince */
		loadRoots: function () {
			var oModel = this._oModel;
			return this._fnLoad(FolderTree.ROOT).then(function (aChildren) {
				oModel.setProperty("/nodes", aChildren.map(node));
			});
		},

		/**
		 * @param {string} sPath düğüm yolu (ör. /nodes/0/nodes/2)
		 * @returns {Promise} çocuklar yüklenince (daha önce yüklendiyse hemen)
		 */
		expand: function (sPath) {
			var oModel = this._oModel;
			var oNode = oModel.getProperty(sPath);
			if (!oNode || oNode.loaded) {
				return Promise.resolve();
			}
			return this._fnLoad(oNode.id).then(function (aChildren) {
				oModel.setProperty(sPath + "/nodes", aChildren.map(node));
				oModel.setProperty(sPath + "/loaded", true);
			});
		},

		/**
		 * Oluşturma/taşıma/silme sonrası bir klasörün çocuklarını yeniden okur.
		 * @param {string} sParentId üst klasör (kök için ROOT)
		 * @returns {Promise} yenilenince
		 */
		reloadChildren: function (sParentId) {
			if (!sParentId || sParentId === FolderTree.ROOT) {
				return this.loadRoots();
			}
			var sPath = this.pathOf(sParentId);
			if (!sPath) {
				return Promise.resolve();
			}
			this._oModel.setProperty(sPath + "/loaded", false);
			return this.expand(sPath);
		},

		/** @returns {string|null} kimliğin yüklü ağaçtaki yolu */
		pathOf: function (sId) {
			var fnFind = function (aNodes, sBase) {
				for (var i = 0; i < aNodes.length; i++) {
					var sPath = sBase + "/" + i;
					if (aNodes[i].id === sId) {
						return sPath;
					}
					var sSub = aNodes[i].loaded ? fnFind(aNodes[i].nodes, sPath + "/nodes") : null;
					if (sSub) {
						return sSub;
					}
				}
				return null;
			};
			return fnFind(this._oModel.getProperty("/nodes"), "/nodes");
		}
	});

	/** Kök klasörlerin ParentId değeri (boş GUID) */
	FolderTree.ROOT = "00000000-0000-0000-0000-000000000000";

	return FolderTree;
});
