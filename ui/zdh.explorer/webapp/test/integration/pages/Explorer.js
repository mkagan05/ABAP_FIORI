sap.ui.define([
	"sap/ui/test/Opa5",
	"sap/ui/test/actions/Press",
	"sap/ui/test/actions/EnterText"
], function (Opa5, Press, EnterText) {
	"use strict";

	var D1 = "00000000-0000-0000-0000-0000000000d1";
	var COLLAB = "/sap/opu/odata4/sap/zui_dh_collab_o4/srvd/sap/zui_dh_collab/0001/";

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
				iDrawHighlight: function () {
					// Katman araç çubuğundan Vurgula seçilir, yüzeyde sürüklenir (çerçevenin PointerEvent'i).
					return this.waitFor({
						controlType: "zdh.lib.MarkupLayer",
						matchers: function (o) { return !!(o.getEditable() && o.getDomRef() && o.getDomRef().querySelector(".zdhMarkupSurface")); },
						success: function (aLayers) {
							var oWin = Opa5.getWindow();
							var oLayer = aLayers[0];
							var aBtn = Array.prototype.slice.call(oLayer.getDomRef().querySelectorAll(".zdhMarkupBtn"));
							aBtn[1].click();
							var oSurf = oLayer.getDomRef().querySelector(".zdhMarkupSurface");
							var r = oSurf.getBoundingClientRect();
							["pointerdown", "pointermove", "pointerup"].forEach(function (sType, i) {
								oSurf.dispatchEvent(new oWin.PointerEvent(sType, { bubbles: true, pointerId: 1, button: 0,
									clientX: r.left + r.width * (0.2 + 0.15 * i), clientY: r.top + r.height * (0.6 + 0.05 * i) }));
							});
						},
						errorMessage: "düzenlenebilir işaret katmanı yok"
					});
				},
				iStubMarkedSave: function () {
					// İndirme penceresi testte açılmaz: kaydetme işlevi kayda alınır.
					return this.waitFor({
						success: function () {
							var oFrame = Opa5.getWindow();
							this.iWaitForPromise(new Promise(function (resolve) {
								oFrame.sap.ui.require(["zdh/explorer/ext/controller/DocMarkup"], function (DocMarkup) {
									oFrame.__zdhSaved = [];
									DocMarkup.save = function (aBytes, sName) {
										oFrame.__zdhSaved.push({ name: sName, size: aBytes.length, head: String.fromCharCode.apply(null, aBytes.slice(0, 5)) });
									};
									resolve();
								});
							}));
						}
					});
				},
				iStubNavigation: function () {
					return this.waitFor({
						success: function () {
							var oFrame = Opa5.getWindow();
							this.iWaitForPromise(new Promise(function (resolve) {
								oFrame.sap.ui.require(["zdh/explorer/ext/controller/DocActions"], function (DocActions) {
									oFrame.__zdhNav = [];
									DocActions.navigate = function (sHash) { oFrame.__zdhNav.push(sHash); };
									resolve();
								});
							}));
						}
					});
				},
				iPressButton: function (sIdEnd) {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (o) { return !!(o.getId().endsWith(sIdEnd) && o.getVisible() && o.getEnabled() && o.getDomRef()); },
						actions: new Press(),
						errorMessage: "düğme yok: " + sIdEnd
					});
				},
				iPressDialogButton: function (sIdEnd) {
					return this.waitFor({
						controlType: "sap.m.Button",
						searchOpenDialogs: true,
						matchers: function (o) { return o.getId().endsWith(sIdEnd) && o.getEnabled(); },
						actions: new Press(),
						errorMessage: "pencere düğmesi yok: " + sIdEnd
					});
				},
				iEnterHoldReason: function (sText) {
					return this.waitFor({
						controlType: "sap.m.TextArea",
						searchOpenDialogs: true,
						matchers: function (o) { return /holdReason$/.test(o.getId()); },
						actions: new EnterText({ text: sText }),
						errorMessage: "kilit gerekçesi alanı yok"
					});
				},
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
				iPressHeaderAction: function (sKey) {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (oButton) {
							return new RegExp("CustomAction::" + sKey + "$").test(oButton.getId()) && oButton.getVisible() &&
								oButton.getEnabled();
						},
						actions: new Press(),
						errorMessage: "başlık eylemi yok: " + sKey
					});
				},
				iOpenDocumentById: function (sDocId) {
					// Liste önceki testlerin süzgeçlerini taşır: belge doğrudan adresle açılır.
					return this.waitFor({
						success: function () {
							var oWin = Opa5.getWindow();
							oWin.location.hash = oWin.location.hash.split("&/")[0] + "&/Document(" + sDocId + ")";
						}
					});
				},
				iScrollToTop: function () {
					// Bölüme kaydırınca başlık içeriği (çipler) daralır.
					return this.waitFor({
						controlType: "sap.uxap.ObjectPageLayout",
						success: function (aLayouts) {
							// Sayfa en üste kayınca ObjectPage başlığı yeniden açar.
							var oWrapper = aLayouts[0].getDomRef().querySelector(".sapUxAPObjectPageWrapper");
							oWrapper.scrollTop = 0;
							oWrapper.dispatchEvent(new Event("scroll"));
						}
					});
				},
				iGoToCustomSection: function (sKey) {
					return this.waitFor({
						controlType: "sap.uxap.ObjectPageLayout",
						matchers: function (oLayout) {
							return oLayout.getSections().some(function (o) { return /CustomSection::/.test(o.getId()) && o.getId().indexOf("::" + sKey) > 0; });
						},
						success: function (aLayouts) {
							var oSection = aLayouts[0].getSections().filter(function (o) { return o.getId().indexOf("CustomSection::" + sKey) > 0; })[0];
							aLayouts[0].scrollToSection(oSection.getId(), 0);
						},
						errorMessage: "özel bölüm yok: " + sKey
					});
				},
				iPostComment: function (sText) {
					return this.waitFor({
						controlType: "sap.m.TextArea",
						matchers: function (o) { return /--commentInput$/.test(o.getId()); },
						actions: new EnterText({ text: sText }),
						success: function () {
							this.waitFor({
								controlType: "sap.m.Button",
								matchers: function (o) { return /--commentPost$/.test(o.getId()) && o.getEnabled(); },
								actions: new Press(),
								errorMessage: "yorum gönder düğmesi yok"
							});
						},
						errorMessage: "yorum alanı yok"
					});
				},
				iAddTag: function (sTag) {
					return this.waitFor({
						controlType: "sap.m.Button",
						matchers: function (o) { return /--addTag$/.test(o.getId()); },
						actions: new Press(),
						success: function () {
							this.waitFor({
								controlType: "sap.m.Input",
								searchOpenDialogs: true,
								matchers: function (o) { return /--tagInput$/.test(o.getId()); },
								actions: new EnterText({ text: sTag, pressEnterKey: true }),
								errorMessage: "etiket alanı yok"
							});
						},
						errorMessage: "etiket ekle düğmesi yok"
					});
				},
				iFillShareField: function (sPart, sValue) {
					return this.waitFor({
						controlType: "sap.m.Input",
						searchOpenDialogs: true,
						matchers: function (o) { return new RegExp("--" + sPart + "$").test(o.getId()); },
						actions: new EnterText({ text: sValue }),
						errorMessage: "paylaşım alanı yok: " + sPart
					});
				},
				iPressShareButton: function (sPart) {
					return this.waitFor({
						controlType: "sap.m.Button",
						searchOpenDialogs: true,
						matchers: function (o) { return new RegExp("--" + sPart + "$").test(o.getId()) && o.getEnabled(); },
						actions: new Press(),
						errorMessage: "paylaşım düğmesi yok: " + sPart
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
				iSeeHeaderActions: function (aKeys) {
					var sGot = "";
					return this.waitFor({
						timeout: 30,
						controlType: "sap.m.Button",
						check: function (aButtons) {
							// Araç çubuğundaki sırayla (OPA denetimleri başka sırada bulur).
							var a = aButtons.filter(function (o) {
								// Tablo eylemleri (Sürümler: reviewChanges, compare) başlık eylemi değildir.
								return /CustomAction::\w+$/.test(o.getId()) && o.getId().indexOf("::table::") < 0 && o.getVisible() &&
									o.getParent();
							}).sort(function (x, y) {
								return x.getParent().indexOfContent(x) - y.getParent().indexOfContent(y);
							}).map(function (o) { return o.getId().split("CustomAction::").pop(); });
							sGot = a.join(",");
							return JSON.stringify(a) === JSON.stringify(aKeys);
						},
						success: function () {
							Opa5.assert.ok(true, "başlık eylemleri: " + aKeys.join(","));
						},
						error: function () {
							Opa5.assert.ok(false, "başlık eylemleri: " + sGot + " (beklenen " + aKeys.join(",") + ")");
						}
					});
				},
				iSeeToast: function (sText) {
					return this.waitFor({
						check: function () {
							return Opa5.getJQuery()(".sapMMessageToast").toArray().some(function (o) {
								return o.textContent.indexOf(sText) >= 0;
							});
						},
						success: function () {
							Opa5.assert.ok(true, "bildirim: " + sText);
						},
						errorMessage: "bildirim yok: " + sText
					});
				},
				iSeeCheckoutChip: function (sName) {
					return this.waitFor({
						controlType: "sap.m.ObjectStatus",
						matchers: function (o) {
							return /--coChip$/.test(o.getId()) && o.getVisible() && String(o.getTooltip_Text() || "").indexOf(sName) >= 0;
						},
						success: function () {
							Opa5.assert.ok(true, "teslim alındı çipi: " + sName);
						},
						error: function () {
							var a = Opa5.getPlugin().getMatchingControls({ controlType: "sap.m.ObjectStatus" }).filter(function (o) {
								return /--coChip$/.test(o.getId());
							}).map(function (o) {
								var c = o.getBindingContext();
								return o.getVisible() + "|" + o.getTooltip_Text() + "|" + (c && JSON.stringify(c.getObject()));
							});
							Opa5.assert.ok(false, "teslim alındı çipi yok: " + sName + " · " + (a.join(";") || "denetim yok"));
						}
					});
				},
				iSeeHoldReasonError: function () {
					return this.waitFor({
						controlType: "sap.m.TextArea",
						searchOpenDialogs: true,
						matchers: function (o) { return /holdReason$/.test(o.getId()) && o.getValueState() === "Error"; },
						success: function () { Opa5.assert.ok(true, "gerekçe zorunlu"); },
						errorMessage: "boş gerekçe hata göstermedi"
					});
				},
				iSeeHoldChip: function (bVisible) {
					return this.waitFor({
						controlType: "sap.m.ObjectStatus",
						visible: false,
						matchers: function (o) { return /--holdChip$/.test(o.getId()); },
						check: function (a) { return a.some(function (o) { return o.getVisible() === bVisible; }); },
						success: function () { Opa5.assert.ok(true, "kilit çipi " + (bVisible ? "görünür" : "gizli")); },
						errorMessage: "kilit çipi " + (bVisible ? "görünmüyor" : "hâlâ görünür")
					});
				},
				iSeeNoCheckoutChip: function () {
					return this.waitFor({
						controlType: "sap.m.ObjectStatus",
						visible: false,
						matchers: function (o) { return /--coChip$/.test(o.getId()); },
						check: function (a) { return !a[0].getVisible(); },
						success: function () {
							Opa5.assert.ok(true, "teslim alındı çipi kalktı");
						},
						errorMessage: "teslim alındı çipi hâlâ görünür"
					});
				},
				iSeeLastNewVersionPost: function (aExpected) {
					return this.waitFor({
						check: function () {
							var bOk = false;
							// Eşzamanlı XHR: OPA check'i söz beklemez.
							var oXhr = new XMLHttpRequest();
							oXhr.open("GET", "/__dochub_test/counts", false);
							oXhr.send();
							var a = JSON.parse(oXhr.responseText).newVersion || [];
							var o = a[a.length - 1];
							bOk = !!o && o.DocId === aExpected[0] && o.FileName === aExpected[1];
							return bOk;
						},
						success: function () {
							Opa5.assert.ok(true, "son uploadNewVersion: " + aExpected.join(", "));
						},
						errorMessage: "uploadNewVersion yok: " + aExpected.join(", ")
					});
				},
				iSeeListItems: function (sPart, iCount) {
					return this.waitFor({
						controlType: "sap.m.List",
						matchers: function (o) { return new RegExp("--" + sPart + "$").test(o.getId()); },
						check: function (a) { return a[0].getItems().length === iCount; },
						success: function () {
							Opa5.assert.ok(true, sPart + ": " + iCount + " öğe");
						},
						errorMessage: sPart + ": " + iCount + " öğe yok"
					});
				},
				iSeeTableRows: function (sPart, iCount) {
					return this.waitFor({
						controlType: "sap.m.Table",
						matchers: function (o) { return new RegExp("--" + sPart + "$").test(o.getId()); },
						check: function (a) { return a[0].getItems().length === iCount; },
						success: function () {
							Opa5.assert.ok(true, sPart + ": " + iCount + " satır");
						},
						errorMessage: sPart + ": " + iCount + " satır yok"
					});
				},
				iSeeStoredComment: function (sText, sMentions) {
					var that = this;
					return this.waitFor({
						success: function () {
							return that.iWaitForPromise(fetchJson(COLLAB + "Comment?$filter=DocId%20eq%20" + D1).then(function (o) {
								var oRow = o.value.filter(function (r) { return r.Text === sText; })[0];
								Opa5.assert.strictEqual(oRow && oRow.Mentions, sMentions, "yorum bahsetmeleri");
							}));
						}
					});
				},
				iSeeTags: function (aTags) {
					return this.waitFor({
						controlType: "sap.m.ObjectStatus",
						check: function (a) {
							var aGot = a.filter(function (o) { return /--tagChip-/.test(o.getId()); }).map(function (o) { return o.getText(); });
							return JSON.stringify(aGot) === JSON.stringify(aTags.map(function (t) { return "#" + t; }));
						},
						success: function () {
							Opa5.assert.ok(true, "etiketler: " + aTags.join(","));
						},
						errorMessage: "etiketler beklenen değil: " + aTags.join(",")
					});
				},
				iSeeShareText: function (sPart, sText) {
					return this.waitFor({
						searchOpenDialogs: true,
						controlType: "sap.ui.core.Control",
						matchers: function (o) {
							return new RegExp("--" + sPart + "$").test(o.getId()) && o.getVisible() && o.getText &&
								o.getText().indexOf(sText) >= 0;
						},
						success: function () {
							Opa5.assert.ok(true, sPart + ": " + sText);
						},
						errorMessage: sPart + " metni yok: " + sText
					});
				},
				iSeeSignaturesPlanned: function () {
					return this.waitFor({
						controlType: "sap.m.MessageStrip",
						matchers: function (o) { return /--signPlanned$/.test(o.getId()) && /planned/i.test(o.getText()); },
						success: function () {
							Opa5.assert.ok(true, "imzalar: planlandı");
						},
						errorMessage: "imzalar bölümü planlandı göstermiyor"
					});
				},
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
				iSeeHeaderAction: function (sKey, bVisible) {
					return this.waitFor({
						controlType: "sap.m.Button",
						visible: false,
						check: function (aButtons) {
							return aButtons.some(function (o) {
								return new RegExp("fe::CustomAction::" + sKey + "$").test(o.getId()) && o.getVisible() === bVisible;
							});
						},
						success: function () { Opa5.assert.ok(true, sKey + (bVisible ? " görünür" : " gizli")); },
						errorMessage: sKey + " görünürlüğü " + bVisible + " değil"
					});
				},
				iSeeMarks: function (iCount) {
					var iGot;
					return this.waitFor({
						controlType: "zdh.lib.MarkupLayer",
						check: function (aLayers) {
							var oDom = aLayers[0].getDomRef();
							iGot = oDom ? oDom.querySelectorAll("[data-mark]").length : -1;
							return iGot === iCount;
						},
						success: function () { Opa5.assert.ok(true, iCount + " işaret çizildi"); },
						error: function () { Opa5.assert.ok(false, "işaret sayısı " + iGot + " (beklenen " + iCount + ")"); }
					});
				},
				iSeeMarkupBar: function () {
					return this.waitFor({
						controlType: "sap.m.OverflowToolbar",
						matchers: function (o) { return /--markupBar$/.test(o.getId()) && o.getVisible(); },
						success: function () {
							var oBar = Opa5.getWindow().document.querySelector(".zdhMarkupLayer .zdhMarkupBar");
							Opa5.assert.ok(oBar, "işaret araçları açık");
						},
						errorMessage: "işaretleme araç çubuğu yok"
					});
				},
				iSeeMarkedPdf: function (sName) {
					return this.waitFor({
						check: function () {
							var a = Opa5.getWindow().__zdhSaved || [];
							return a.length === 1 && a[0].name === sName && a[0].head === "%PDF-" && a[0].size > 500;
						},
						success: function () { Opa5.assert.ok(true, "işaretli PDF üretildi: " + sName); },
						errorMessage: "işaretli PDF üretilmedi"
					});
				},
				iSeeAccessLog: function (sDocId, sAction) {
					var that = this;
					return this.waitFor({
						success: function () {
							return that.iWaitForPromise(fetchJson(COLLAB + "DocAccessLog?$filter=DocId eq " + sDocId + " and Action eq '" + sAction + "'")
								.then(function (o) { Opa5.assert.ok(o.value.length >= 1, "erişim günlüğünde " + sAction); }));
						}
					});
				},
				iSeeFakeEditor: function (sText) {
					return this.waitFor({
						controlType: "zdh.lib.OfficeEditor",
						check: function (a) {
							var o = a[0].getDomRef() && a[0].getDomRef().querySelector(".zdhFakeOnlyOffice");
							return o && o.textContent === sText;
						},
						success: function () { Opa5.assert.ok(true, "düzenleyici: " + sText); },
						errorMessage: "sahte OnlyOffice açılmadı"
					});
				},
				iSeeNavigation: function (sHash) {
					return this.waitFor({
						check: function () { return (Opa5.getWindow().__zdhNav || []).indexOf(sHash) >= 0; },
						success: function () { Opa5.assert.ok(true, "gidilen adres " + sHash); },
						errorMessage: "adrese gidilmedi: " + sHash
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
