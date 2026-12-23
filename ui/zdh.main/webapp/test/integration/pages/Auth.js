sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	function byId(sId) {
		return new RegExp("--" + sId + "$");
	}
	// Pencere denetimleri statik alanda: yeni birim (orgNew…), rol ata (usAs…), kilitle (usLk…), yeni rol (rlNr…),
	// alan kuralı (rlFr…).
	function inDialog(sId) {
		return /^(orgNew|usAs|usLk|rlNr|rlFr)[A-Z]/.test(sId);
	}
	/** Tablo/listede "au" bağlamında sProp = vValue olan satır. */
	function rowOf(oList, sProp, vValue) {
		return oList.getItems().filter(function (i) {
			var c = i.getBindingContext("au");
			return c && c.getProperty(sProp) === vValue;
		})[0];
	}
	// Şablon kopyası kimliği: "<görünüm>--rlMxWF-<görünüm>--rlMatrix-3".
	function cellOf(oRow, sCellId) {
		return oRow && oRow.getCells().filter(function (c) { return c.getId().indexOf("--" + sCellId + "-") >= 0; })[0];
	}
	function texts(oControl) {
		var a = [];
		(function walk(o) {
			if (o.getText) {
				a.push(o.getText());
			}
			if (o.getTitle) {
				a.push(o.getTitle());
			}
			(o.getCells ? o.getCells() : o.getItems ? o.getItems() : []).forEach(walk);
		})(oControl);
		return a;
	}

	Opa5.createPageObjects({
		onTheAuth: {
			actions: {
				iPress: function (sId) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						matchers: function (o) { return o.getEnabled ? o.getEnabled() : true; },
						actions: new Press(),
						errorMessage: "düğme yok: " + sId
					});
				},
				iEnterText: function (sId, sText) {
					return this.waitFor({ id: byId(sId), searchOpenDialogs: inDialog(sId), actions: new EnterText({ text: sText }),
						errorMessage: "alan yok: " + sId });
				},
				iSelectKey: function (sId, sKey) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						check: function (a) { return a[0].getItems().some(function (i) { return i.getKey() === sKey; }); },
						success: function (a) {
							a[0].setSelectedKey(sKey);
							a[0].fireChange({ selectedItem: a[0].getSelectedItem() });
						},
						errorMessage: "seçim yok: " + sId + " = " + sKey
					});
				},
				/** Ağaçta kodu (ya da adı) verilen düğüm. */
				iSelectOrgNode: function (sCode) {
					return this.waitFor({
						id: /--orgTree$/,
						check: function (a) {
							return a[0].getItems().some(function (i) { return i.getBindingContext("au").getProperty("code") === sCode; });
						},
						success: function (a) {
							var oItem = a[0].getItems().filter(function (i) {
								return i.getBindingContext("au").getProperty("code") === sCode;
							})[0];
							new Press().executeOn(oItem);
						},
						errorMessage: "ağaç düğümü yok: " + sCode
					});
				},
				/** Kullanıcı tablosunda SAP kullanıcısı adıyla satır. */
				iSelectUser: function (sUname) {
					return this.waitFor({
						id: /--usTable$/,
						check: function (a) {
							return a[0].getItems().some(function (i) { return i.getBindingContext("au").getProperty("Uname") === sUname; });
						},
						success: function (a) {
							var oItem = a[0].getItems().filter(function (i) {
								return i.getBindingContext("au").getProperty("Uname") === sUname;
							})[0];
							new Press().executeOn(oItem);
						},
						errorMessage: "kullanıcı yok: " + sUname
					});
				},
				/** Listede/tabloda satıra bas (ör. rol listesinde Code = R04). */
				iPressRow: function (sListId, sProp, vValue) {
					return this.waitFor({
						id: byId(sListId),
						check: function (a) { return !!rowOf(a[0], sProp, vValue); },
						success: function (a) { new Press().executeOn(rowOf(a[0], sProp, vValue)); },
						errorMessage: sListId + " satırı yok: " + sProp + " = " + vValue
					});
				},
				/** Satırdaki hücre denetimine bas (onay kutusu ya da düğme; hücre kimliği şablondaki gibi). */
				iPressCell: function (sTableId, sProp, vValue, sCellId) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) { return !a[0].getBusy() && !!cellOf(rowOf(a[0], sProp, vValue), sCellId); },
						success: function (a) { new Press().executeOn(cellOf(rowOf(a[0], sProp, vValue), sCellId)); },
						errorMessage: sTableId + " hücresi yok: " + vValue + " / " + sCellId
					});
				},
				iSelectTab: function (sId, sKey) {
					return this.waitFor({
						id: byId(sId),
						success: function (a) {
							var oItem = a[0].getItems().filter(function (i) { return i.getKey && i.getKey() === sKey; })[0];
							a[0].setSelectedKey(sKey);
							a[0].fireSelect({ key: sKey, item: oItem, selectedKey: sKey, selectedItem: oItem });
						},
						errorMessage: "sekme yok: " + sKey
					});
				}
			},
			assertions: {
				/** Satırın "au" nesnesinde yalnız verilen eylemler doğru (aAll içinden). */
				iSeeRowFlags: function (sTableId, sProp, vValue, aOn, aAll) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) {
							var r = rowOf(a[0], sProp, vValue);
							var o = r && r.getBindingContext("au").getObject();
							return !!o && aAll.every(function (k) { return !!o[k] === (aOn.indexOf(k) >= 0); });
						},
						success: function () { Opa5.assert.ok(true, vValue + ": " + aOn.join(",")); },
						errorMessage: vValue + " satırında izinler " + aOn.join(",") + " değil"
					});
				},
				/** Satırın "au" nesnesinde sProp2 = vExpected. */
				iSeeRowValue: function (sTableId, sProp, vValue, sProp2, vExpected) {
					return this.waitFor({
						id: byId(sTableId),
						check: function (a) {
							var r = rowOf(a[0], sProp, vValue);
							return !!r && r.getBindingContext("au").getProperty(sProp2) === vExpected;
						},
						success: function () { Opa5.assert.ok(true, vValue + "." + sProp2 + " = " + vExpected); },
						errorMessage: vValue + "." + sProp2 + " " + vExpected + " değil"
					});
				},
				iSeeTreeNodes: function (iCount) {
					return this.waitFor({
						id: /--orgTree$/,
						check: function (a) { return a[0].getItems().length === iCount; },
						success: function () { Opa5.assert.ok(true, iCount + " ağaç düğümü"); },
						errorMessage: iCount + " ağaç düğümü yok"
					});
				},
				iSeeRows: function (sId, iCount) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return !a[0].getBusy() && a[0].getItems().length === iCount; },
						success: function () { Opa5.assert.ok(true, sId + ": " + iCount + " satır"); },
						errorMessage: sId + " " + iCount + " satır değil"
					});
				},
				/** Ayrıntı kartında etiket → değer. */
				iSeeDetail: function (sLabel, sValue) {
					return this.waitFor({
						id: /--orgFacts$/,
						check: function (a) {
							return a[0].getItems().some(function (o) {
								var t = texts(o);
								return t[0] === sLabel && t[1] === sValue;
							});
						},
						success: function () { Opa5.assert.ok(true, sLabel + " = " + sValue); },
						errorMessage: "ayrıntıda " + sLabel + " = " + sValue + " yok"
					});
				},
				iSeeText: function (sId, sText) {
					return this.waitFor({
						id: byId(sId),
						check: function (a) { return a[0].getText() === sText; },
						success: function () { Opa5.assert.ok(true, sId + " = " + sText); },
						errorMessage: sId + " metni " + sText + " değil"
					});
				},
				iSeeFieldError: function (sId) {
					return this.waitFor({
						id: byId(sId),
						searchOpenDialogs: inDialog(sId),
						check: function (a) { return a[0].getValueState() === "Error"; },
						success: function () { Opa5.assert.ok(true, sId + " alan hatası"); },
						errorMessage: sId + " alan hatası göstermiyor"
					});
				}
			}
		}
	});
});
