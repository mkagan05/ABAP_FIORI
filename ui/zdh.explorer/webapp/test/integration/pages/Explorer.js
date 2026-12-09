sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	var D1 = "00000000-0000-0000-0000-0000000000d1";

	function rowsOf(sPage, iRows) {
		return function (oTable) {
			return oTable.getId().indexOf(sPage) >= 0 && oTable.getItems().length === iRows;
		};
	}

	function chartsShown() {
		return Opa5.getPlugin().getMatchingControls({ controlType: "zdh.lib.EChart" }).filter(function (o) {
			return o.data("facetField") && o.getChartInstance();
		});
	}

	function fetchJson(sUrl, sMethod) {
		return fetch(sUrl, { method: sMethod || "GET" }).then(function (r) { return r.json(); });
	}

	Opa5.createPageObjects({
		onTheExplorer: {
			actions: {
				iResetServerCounters: function () {
					return this.iWaitForPromise(fetchJson("/__dochub_test/reset", "POST"));
				},
				iPickFileForNewVersion: function (sName) {
					// Yerel dosya penceresi testte açılamaz: uygulama çerçevesindeki seçici değiştirilir
					// (FE işleyici modülünü ilk basışta yükler; burada önceden yüklenir, aynı örnek kullanılır).
					// Sözün sırayla (önceki adımlardan sonra) oluşması için kuyruktaki bir adımın içinde kurulur.
					return this.waitFor({
						success: function () {
							var oFrame = Opa5.getWindow();
							this.iWaitForPromise(new Promise(function (resolve) {
								oFrame.sap.ui.require(["zdh/explorer/ext/controller/NewVersion"], function (NewVersion) {
									NewVersion.pickFile = function () {
										return Promise.resolve(new oFrame.File(["%PDF-1.4 v2"], sName, { type: "application/pdf" }));
									};
									resolve();
								});
							}));
						}
					});
				},
				iPressNewVersion: function () {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (oButton) {
							return /CustomAction::newVersion$/.test(oButton.getId());
						},
						actions: new Press(),
						errorMessage: "Yeni sürüm düğmesi yok"
					});
				},
				iPressStartFlow: function () {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (oButton) {
							return /CustomAction::startFlow$/.test(oButton.getId()) && oButton.getVisible();
						},
						actions: new Press(),
						errorMessage: "Akış başlat düğmesi yok"
					});
				},
				iGiveDuplicateReason: function (sReason) {
					return this.waitFor({
						controlType: "sap.m.TextArea",
						searchOpenDialogs: true,
						actions: new EnterText({ text: sReason }),
						success: function () {
							this.waitFor({
								controlType: "sap.m.Button",
								searchOpenDialogs: true,
								matchers: function (oButton) {
									return oButton.getType() === "Emphasized" && oButton.getEnabled();
								},
								actions: new Press(),
								errorMessage: "gerekçe onay düğmesi yok"
							});
						},
						errorMessage: "gerekçe penceresi yok"
					});
				},
				iClickFacet: function (sField, sKey) {
					return this.waitFor({
						check: function () {
							return chartsShown().some(function (o) { return o.data("facetField") === sField; });
						},
						success: function () {
							var oChart = chartsShown().filter(function (o) { return o.data("facetField") === sField; })[0];
							oChart.getChartInstance().trigger("click", { name: sKey, value: 2, data: { field: sField, key: sKey } });
						},
						errorMessage: "faset grafiği yok: " + sField
					});
				},
				iGoToSection: function (sKey) {
					return this.waitFor({
						controlType: "sap.uxap.ObjectPageLayout",
						matchers: function (oLayout) {
							return oLayout.getSections().some(function (o) { return /FacetSection::/.test(o.getId()) && o.getId().indexOf("::" + sKey) > 0; });
						},
						success: function (aLayouts) {
							var oSection = aLayouts[0].getSections().filter(function (o) { return o.getId().indexOf("FacetSection::" + sKey) > 0; })[0];
							aLayouts[0].scrollToSection(oSection.getId(), 0);
						},
						errorMessage: "bölüm yok: " + sKey
					});
				},
				iOpenDocument: function (sTitle) {
					return this.waitFor({
						controlType: "sap.m.ColumnListItem",
						matchers: function (oItem) {
							return oItem.getId().indexOf("SearchResultList") >= 0 &&
								oItem.getCells().some(function (c) {
									return c.getDomRef() && c.getDomRef().textContent.indexOf(sTitle) >= 0;
								});
						},
						actions: new Press(),
						errorMessage: "satır yok: " + sTitle
					});
				}
			},
			assertions: {
				iSeeResultRows: function (iRows) {
					return this.waitFor({
						controlType: "sap.m.Table",
						matchers: rowsOf("SearchResultList", iRows),
						success: function () {
							Opa5.assert.ok(true, iRows + " sonuç satırı");
						},
						errorMessage: iRows + " sonuç satırı görünmedi"
					});
				},
				iSeeFacetFields: function (aFields) {
					return this.waitFor({
						check: function () {
							var a = chartsShown().map(function (o) { return o.data("facetField"); });
							return JSON.stringify(a) === JSON.stringify(aFields);
						},
						success: function () {
							Opa5.assert.ok(true, "faset alanları: " + aFields.join(","));
						},
						errorMessage: "faset alanları beklenen değil: " + aFields.join(",")
					});
				},
				iSeeFilterCondition: function (sProperty, sValue) {
					return this.waitFor({
						id: /fe::FilterBar::SearchResult$/,
						check: function (aBars) {
							var a = (aBars[0].getConditions() || {})[sProperty] || [];
							return a.some(function (c) { return c.values[0] === sValue; });
						},
						success: function () {
							Opa5.assert.ok(true, sProperty + " = " + sValue);
						},
						errorMessage: "filtre koşulu yok: " + sProperty
					});
				},
				iSeeObjectPageTables: function () {
					return this.waitFor({
						controlType: "sap.m.Table",
						check: function (aTables) {
							var oIndex = aTables.filter(function (t) { return t.getId().indexOf("_Index") >= 0; })[0];
							var oVer = aTables.filter(function (t) { return t.getId().indexOf("_Versions") >= 0; })[0];
							return oIndex && oVer && oIndex.getItems().length === 2 && oVer.getItems().length === 2;
						},
						success: function () {
							Opa5.assert.ok(true, "indeks tablosu 2, sürüm tablosu 2 satır");
						},
						errorMessage: "nesne sayfası tabloları yok"
					});
				},
				iSeePdfPreview: function () {
					return this.waitFor({
						controlType: "zdh.lib.DocPreview",
						check: function (aPreviews) {
							var oDom = aPreviews[0].getDomRef();
							return oDom && oDom.querySelector("canvas.zdhPreviewPage") &&
								oDom.querySelector(".zdhPreviewPageLabel").textContent === "Page 1 of 2";
						},
						success: function () {
							Opa5.assert.ok(true, "PDF önizleme çizildi");
						},
						errorMessage: "PDF önizleme çizilmedi"
					});
				},
				iSeeNewVersionPosts: function (aExpected) {
					var that = this;
					return this.waitFor({
						success: function () {
							return that.iWaitForPromise(new Promise(function (r) { setTimeout(r, 1000); })
								.then(function () { return fetchJson("/__dochub_test/counts"); })
								.then(function (m) {
									var aGot = m.newVersion.map(function (o) {
										return [o.DocId, o.FileName, o.Mime, !!o.Content, o.DupReason];
									});
									Opa5.assert.deepEqual(aGot, aExpected, "uploadNewVersion çağrıları");
								}));
						}
					});
				},
				iSeeStartFlowPosts: function (aExpected) {
					var that = this;
					return this.waitFor({
						success: function () {
							return that.iWaitForPromise(new Promise(function (r) { setTimeout(r, 1000); })
								.then(function () { return fetchJson("/__dochub_test/counts"); })
								.then(function (m) {
									Opa5.assert.deepEqual((m.startFlow || []).map(function (o) { return [o.DocId, o.FlowId]; }),
										aExpected, "startFlow çağrıları");
								}));
						}
					});
				},
				iSeeErrorDialog: function (sPart) {
					// MessageBox, denetim türüyle (sap.m.Dialog) bulunamıyor: uygulama çerçevesindeki açık
					// iletişim kutusunun metnine bakılır, sonra kutu kapatılır.
					var sId;
					return this.waitFor({
						check: function () {
							var $D = Opa5.getJQuery()(".sapMDialog.sapMMessageBoxError:visible");
							sId = $D.attr("id");
							return $D.text().indexOf(sPart) >= 0;
						},
						success: function () {
							Opa5.assert.ok(true, "hata penceresi: " + sPart);
							Opa5.getWindow().sap.ui.getCore().byId(sId).close();
						},
						errorMessage: "hata penceresi yok: " + sPart
					});
				},
				iSeeViewRegisteredOnce: function () {
					var that = this;
					return this.waitFor({
						controlType: "zdh.lib.DocPreview",
						success: function () {
							// Olası ikinci (yinelenen) isteğe zaman tanı, sonra say.
							return that.iWaitForPromise(new Promise(function (r) { setTimeout(r, 1500); })
								.then(function () { return fetchJson("/__dochub_test/counts"); })
								.then(function (m) {
									Opa5.assert.strictEqual(m.docView[D1], 1, "DocView tam bir kez okundu");
								}));
						}
					});
				}
			}
		}
	});
});
