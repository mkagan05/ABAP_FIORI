sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/m/ColumnListItem",
	"sap/m/Text",
	"sap/m/Dialog",
	"sap/m/Button",
	"sap/m/Input",
	"sap/m/Label",
	"sap/m/Select",
	"sap/m/VBox",
	"sap/ui/core/Item",
	"sap/m/MessageBox",
	"sap/m/MessageToast",
	"sap/m/library",
	"sap/ui/core/format/DateFormat",
	"zdh/lib/ODataHttp",
	"zdh/lib/i18n",
	"zdh/cabinet/model/FolderTree",
	"zdh/cabinet/model/Treemap",
	"zdh/cabinet/model/CabinetState",
	"zdh/cabinet/model/FolderActions"
], function (Controller, Filter, FilterOperator, ColumnListItem, Text, Dialog, Button, Input, Label, Select, VBox, Item,
	MessageBox, MessageToast, mobileLibrary, DateFormat, ODataHttp, libI18n, FolderTree, Treemap, CabinetState, FolderActions) {
	"use strict";

	var oDateFormat = DateFormat.getDateTimeInstance({ style: "medium" });

	function idFilter(aIds) {
		return aIds.map(function (s) {
			return "FolderId eq " + s;
		}).join(" or ");
	}

	return Controller.extend("zdh.cabinet.controller.Cabinet", {
		onInit: function () {
			var oComponent = this.getOwnerComponent();
			this._oHttp = new ODataHttp(oComponent.getManifestEntry("/sap.app/dataSources/mainService/uri"));
			this._oActions = new FolderActions(this._oHttp);
			this._oState = new CabinetState();
			this._oTree = new FolderTree(this._loadChildren.bind(this));
			this.getView().setModel(this._oState, "state");
			this.getView().setModel(this._oTree.getModel(), "tree");
			this._pLang = this._oHttp.get("UserLang?$top=1").then(function (o) {
				return ((o.value || [])[0] || {}).Lang || "en";
			}, function () {
				return "en";
			});
			this._run(Promise.all([this._oTree.loadRoots(), this._loadTreemap()]).then(function () {
				var sStart = oComponent.getStartupFolder();
				return sStart ? this._selectById(sStart) : null;
			}.bind(this)));
		},

		// --- okuma ---------------------------------------------------------------

		_texts: function (aIds) {
			if (!aIds.length) {
				return Promise.resolve({});
			}
			return this._oHttp.get("FolderName?$filter=" + encodeURIComponent(idFilter(aIds))).then(function (o) {
				var m = {};
				(o.value || []).forEach(function (r) {
					m[r.FolderId] = r.Text;
				});
				return m;
			});
		},

		_loadChildren: function (sParent) {
			var that = this;
			return this._oHttp.get("Folder?$select=FolderId,Code&$filter=" + encodeURIComponent("ParentId eq " + sParent))
				.then(function (o) {
					var aRows = o.value || [];
					return that._texts(aRows.map(function (r) {
						return r.FolderId;
					})).then(function (mText) {
						return aRows.map(function (r) {
							return { id: r.FolderId, text: mText[r.FolderId] || r.Code };
						}).sort(function (a, b) {
							return a.text.localeCompare(b.text);
						});
					});
				});
		},

		_loadTreemap: function () {
			var that = this;
			return this._oHttp.get("FolderUsage").then(function (o) {
				var aUsage = o.value || [];
				return that._texts(aUsage.map(function (r) {
					return r.FolderId;
				})).then(function (mText) {
					var aData = Treemap.build(aUsage, mText);
					that._oState.setProperty("/hasUsage", aData.length > 0);
					that.byId("treemap").setOption(Treemap.option(aData, libI18n.language()));
				});
			});
		},

		// --- seçim ----------------------------------------------------------------

		onToggleOpenState: function (oEvent) {
			if (oEvent.getParameter("expanded")) {
				var oItem = oEvent.getParameter("itemContext") || oEvent.getParameter("item").getBindingContext("tree");
				this._run(this._oTree.expand(oItem.getPath()));
			}
		},

		onTreeSelect: function (oEvent) {
			var oNode = oEvent.getParameter("listItem").getBindingContext("tree").getObject();
			if (!oNode.placeholder) {
				this._oState.select(oNode.id, oNode.text);
				this._bindDocs();
			}
		},

		onTreemapClick: function (oEvent) {
			if (this._oState.selectFromChart({ data: oEvent.getParameter("data") })) {
				this._syncTreeSelection();
				this._bindDocs();
			}
		},

		_selectById: function (sId) {
			var that = this;
			return this._texts([sId]).then(function (mText) {
				that._oState.select(sId, mText[sId] || sId);
				that._syncTreeSelection();
				that._bindDocs();
			});
		},

		_syncTreeSelection: function () {
			var oTree = this.byId("tree");
			var sPath = this._oTree.pathOf(this._oState.getProperty("/selectedId"));
			oTree.removeSelections(true);
			oTree.getItems().forEach(function (oItem) {
				if (sPath && oItem.getBindingContext("tree").getPath() === sPath) {
					oItem.setSelected(true);
				}
			});
		},

		_bindDocs: function () {
			var sId = this._oState.getProperty("/selectedId");
			this.byId("docs").bindItems({
				path: "/SearchResult",
				parameters: { $count: true, $orderby: "ChangedAt desc" },
				filters: [new Filter("FolderId", FilterOperator.EQ, sId), new Filter("Status", FilterOperator.EQ, "A")],
				template: new ColumnListItem({
					type: "Navigation",
					press: this.onDocPress.bind(this),
					cells: [
						new Text({ text: "{Title}" }),
						new Text({ text: "{DocTypeText}" }),
						new Text({ text: "{OrgText}" }),
						new Text({ text: { path: "ChangedAt", formatter: function (v) {
							return v ? oDateFormat.format(new Date(v)) : "";
						} } })
					]
				}),
				templateShareable: false
			});
		},

		onDocPress: function (oEvent) {
			var sDocId = oEvent.getSource().getBindingContext().getProperty("DocId");
			mobileLibrary.URLHelper.redirect("#DocHubDocument-display?DocId=" + sDocId, false);
		},

		// --- değişiklik --------------------------------------------------------------

		_parentOf: function (sId) {
			var sPath = this._oTree.pathOf(sId);
			var sParentPath = sPath ? sPath.replace(/\/nodes\/\d+$/, "") : "";
			return sParentPath ? this._oTree.getModel().getProperty(sParentPath + "/id") : FolderTree.ROOT;
		},

		onNewFolder: function () {
			var that = this;
			var sParent = this._oState.getProperty("/selectedId") || FolderTree.ROOT;
			var oCode = new Input({ maxLength: 20, required: true });
			var oName = new Input({ maxLength: 60, required: true });
			this._ask(this._text("newFolder"), [
				new Label({ text: this._text("code"), labelFor: oCode, required: true }), oCode,
				new Label({ text: this._text("name"), labelFor: oName, required: true }), oName
			], function () {
				return !!(oCode.getValue().trim() && oName.getValue().trim());
			}, function () {
				return that._pLang.then(function (sLang) {
					return that._oActions.create(sParent, oCode.getValue().trim().toUpperCase(), oName.getValue().trim(), sLang);
				}).then(function () {
					return that._oTree.reloadChildren(sParent);
				});
			});
		},

		onRename: function () {
			var that = this;
			var sId = this._oState.getProperty("/selectedId");
			var oName = new Input({ maxLength: 60, required: true, value: this._oState.getProperty("/selectedText") });
			this._ask(this._dh("common.edit"), [new Label({ text: this._text("name"), labelFor: oName, required: true }), oName], function () {
				return !!oName.getValue().trim();
			}, function () {
				var sText = oName.getValue().trim();
				return that._pLang.then(function (sLang) {
					return that._oActions.rename(sId, sLang, sText);
				}).then(function () {
					that._oState.select(sId, sText);
					return Promise.all([that._oTree.reloadChildren(that._parentOf(sId)), that._loadTreemap()]);
				});
			});
		},

		onMove: function () {
			var that = this;
			var sId = this._oState.getProperty("/selectedId");
			var sOldParent = this._parentOf(sId);
			var oTarget = new Select({ width: "100%" });
			this._run(this._oHttp.get("FolderName?$orderby=Text").then(function (o) {
				oTarget.addItem(new Item({ key: FolderTree.ROOT, text: that._text("rootFolder") }));
				(o.value || []).filter(function (r) {
					return r.FolderId !== sId;
				}).forEach(function (r) {
					oTarget.addItem(new Item({ key: r.FolderId, text: r.Text }));
				});
				that._ask(that._dh("common.move"), [new Label({ text: that._text("newParent"), labelFor: oTarget }), oTarget], function () {
					return true;
				}, function () {
					var sNew = oTarget.getSelectedKey();
					return that._oActions.move(sId, sNew).then(function () {
						return that._oTree.reloadChildren(sOldParent);
					}).then(function () {
						return that._oTree.reloadChildren(sNew);
					}).then(function () {
						that._syncTreeSelection();
					});
				});
			}));
		},

		onDelete: function () {
			var that = this;
			var sId = this._oState.getProperty("/selectedId");
			var sParent = this._parentOf(sId);
			MessageBox.confirm(this._text("confirmDelete", [this._oState.getProperty("/selectedText")]), {
				onClose: function (sAction) {
					if (sAction !== MessageBox.Action.OK) {
						return;
					}
					that._run(that._oActions.remove(sId).then(function () {
						that._oState.select("", "");
						that.byId("docs").unbindItems();
						MessageToast.show(that._dh("msg.saved"));
						return Promise.all([that._oTree.reloadChildren(sParent), that._loadTreemap()]);
					}));
				}
			});
		},

		// --- yardımcılar -------------------------------------------------------------

		/**
		 * Basit giriş kutusu: Kaydet yalnız fnValid doğruyken çalışır; fnSave başarısızsa kutu açık kalır.
		 */
		_ask: function (sTitle, aContent, fnValid, fnSave) {
			var that = this;
			var oDialog = new Dialog({
				title: sTitle,
				content: [new VBox({ items: aContent }).addStyleClass("sapUiSmallMargin")],
				beginButton: new Button({
					text: this._dh("common.save"),
					type: "Emphasized",
					press: function () {
						if (!fnValid()) {
							MessageToast.show(that._dh("msg.requiredMissing"));
							return;
						}
						oDialog.setBusy(true);
						fnSave().then(function () {
							oDialog.close();
							MessageToast.show(that._dh("msg.saved"));
						}, function (oError) {
							oDialog.setBusy(false);
							that._showError(oError);
						});
					}
				}),
				endButton: new Button({
					text: this._dh("common.cancel"),
					press: function () {
						oDialog.close();
					}
				}),
				afterClose: function () {
					oDialog.destroy();
				}
			});
			this.getView().addDependent(oDialog);
			oDialog.open();
		},

		_run: function (pWork) {
			var oState = this._oState;
			oState.setProperty("/busy", true);
			return pWork.then(function () {
				oState.setProperty("/busy", false);
			}, function (oError) {
				oState.setProperty("/busy", false);
				this._showError(oError);
			}.bind(this));
		},

		_showError: function (oError) {
			MessageBox.error(FolderActions.errorText(oError, this.getOwnerComponent().getModel("dh").getResourceBundle()));
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_dh: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("dh").getResourceBundle().getText(sKey, aArgs);
		}
	});
});
