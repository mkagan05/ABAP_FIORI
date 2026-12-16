sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Sorter",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"./FlowGraph",
	"zdh/main/model/WfApi",
	"zdh/main/model/ServicePost",
	"zdh/main/model/Once"
], function (Controller, Fragment, JSONModel, Sorter, DateFormat, MessageToast, MessageBox, FlowGraph, WfApi, ServicePost, Once) {
	"use strict";

	var DATE = DateFormat.getDateInstance({ style: "medium" });
	var STATE = { P: "Success", D: "Indication06", O: "None" };
	var STEP_KEYS = ["assign", "role", "user", "rule", "slaAct", "form"];
	var SLA_KINDS = ["task", "parallel", "review", "esign", "timer"];
	var SKIPPED_KINDS = ["sap", "mail", "timer", "sub"];
	var SIM_MS = 650;

	/**
	 * Akış tasarımcısı (prototip "designer"): palet, SVG tuval (FlowCanvas), özellik paneli. Grafik istemcide
	 * düzenlenir, ZUI_DH_WF Flow eylemleriyle (getGraph, saveGraph, validate, publish) yazılır. "designer?f=<akış>".
	 */
	return Controller.extend("zdh.main.screens.designer.Designer", {
		onInit: function () {
			var that = this;
			this._g = { steps: [], edges: [] };
			this._bDirty = false;
			this.getView().setModel(new JSONModel({
				busy: false, flowId: "", flows: [], info: {}, roles: [], users: [], doctypes: [], p: { mode: "none" },
				kinds: Object.keys(FlowGraph.KINDS).map(function (k) {
					var o = FlowGraph.KINDS[k];
					return { key: k, text: that._text(o.textKey), icon: o.icon, tone: o.tone || "x", planned: !!o.planned };
				}),
				sim: { fields: [] }, nf: { id: "", name: "", doctypes: [] }
			}), "ds");
			this.getOwnerComponent().getRouter().getRoute("designer").attachPatternMatched(this._onMatched, this);
		},

		onExit: function () {
			clearInterval(this._iSim);
		},

		_text: function (sKey, aArgs) {
			return this.getOwnerComponent().getModel("i18n").getResourceBundle().getText(sKey, aArgs);
		},

		_wf: function () {
			return this.getOwnerComponent().getModel("wf");
		},

		_ds: function () {
			return this.getView().getModel("ds");
		},

		_canvas: function () {
			return this.byId("dsCanvas");
		},

		_error: function (oError) {
			this._ds().setProperty("/busy", false);
			if (!oError || !oError.canceled) {
				MessageBox.error(WfApi.message(oError));
			}
		},

		/** Seçim listeleri (rol, kullanıcı, belge türü) bir kez okunur. */
		_lists: function () {
			var oDs = this._ds(), oWf = this._wf();
			if (!this._pLists) {
				this._pLists = Promise.all([
					WfApi.read(oWf, "/RoleName", null, [new Sorter("Text")], 500),
					WfApi.read(oWf, "/UserName", null, [new Sorter("Name")], 2000),
					WfApi.read(oWf, "/DocTypeName", null, [new Sorter("Doctype")], 500)
				]).then(function (a) {
					oDs.setProperty("/roles", a[0]);
					oDs.setProperty("/users", a[1]);
					oDs.setProperty("/doctypes", a[2]);
				}, function () {
					this._pLists = null;
				}.bind(this));
			}
			return this._pLists;
		},

		_onMatched: function (oEvent) {
			var oQuery = oEvent.getParameter("arguments")["?query"] || {}, that = this;
			this._stopSim();
			this._lists();
			return this._loadFlows().then(function () {
				var aFlows = that._ds().getProperty("/flows");
				var sId = FlowGraph.pickFlow(oQuery.f, that._sOpen, aFlows.map(function (f) { return f.id; }));
				var p = sId && sId !== that._sOpen ? that._askUnsaved().then(function (bGo) {
					return bGo ? that._open(sId) : undefined;
				}) : Promise.resolve();
				return p.then(function () {
					if (oQuery["new"]) {
						that.onNewFlow();
					}
				});
			});
		},

		/** Akış başına bir satır: son sürüm, yayındaki sürüm, belge türleri, son değişiklik. */
		_loadFlows: function () {
			var that = this, oDs = this._ds();
			return WfApi.read(this._wf(), "/Flow", null, [new Sorter("FlowId"), new Sorter("Ver")], 1000).then(function (aRows) {
				var mBy = {};
				aRows.forEach(function (r) { (mBy[r.FlowId] = mBy[r.FlowId] || []).push(r); });
				oDs.setProperty("/flows", Object.keys(mBy).sort().map(function (sId) {
					var a = mBy[sId], oLast = a[a.length - 1];
					var oPub = a.filter(function (r) { return r.Status === "P"; })[0];
					return { id: sId, text: oLast.Name + " · v" + oLast.Ver, last: oLast, pubVer: oPub ? oPub.Ver : 0 };
				}));
				that._info();
			}, this._error.bind(this));
		},

		_row: function (sId) {
			return this._ds().getProperty("/flows").filter(function (r) { return r.id === sId; })[0];
		},

		/** Araç çubuğu: durum, sürüm çipi ("v3 yayında · v4 taslak"), belge türleri, son değişiklik. */
		_info: function () {
			var oDs = this._ds(), oRow = this._row(oDs.getProperty("/flowId"));
			if (!oRow) {
				oDs.setProperty("/info", { lastChange: this._text("dsNoFlow") });
				return;
			}
			var o = oRow.last, iPub = oRow.pubVer, that = this;
			var sVer = o.Status === "D" && iPub ? this._text("dsVerBoth", [iPub, o.Ver]) :
				o.Status === "D" ? this._text("dsVerDraft", [o.Ver]) : this._text("dsVerPub", [iPub || o.Ver]);
			var oUser = oDs.getProperty("/users").filter(function (u) { return u.Uname === o.ChangedBy; })[0];
			oDs.setProperty("/info", {
				statusText: this._text("flStatus" + o.Status), statusState: STATE[o.Status] || "None", verText: sVer,
				doctypes: String(o.Doctypes || "").split(",").filter(Boolean).join(", "),
				lastChange: o.ChangedAt ? that._text("dsLastChange", [oUser ? oUser.Name : o.ChangedBy, DATE.format(new Date(o.ChangedAt))]) : ""
			});
		},

		_flowPath: function () {
			var oRow = this._row(this._ds().getProperty("/flowId"));
			return WfApi.path("Flow", { FlowId: oRow.id, Ver: oRow.last.Ver });
		},

		/** Son sürümün grafiğini açar, ikinci adımı seçer (prototip). */
		_open: function (sId) {
			var that = this, oDs = this._ds();
			this._sOpen = sId;
			oDs.setProperty("/flowId", sId);
			oDs.setProperty("/busy", true);
			this._lists().then(this._info.bind(this));
			return WfApi.call(this._wf(), this._flowPath(), "getGraph").then(function (r) {
				that._g = FlowGraph.fromJson(r && r.Graph);
				that._bDirty = false;
				oDs.setProperty("/busy", false);
				that._select(that._g.steps.length > 1 ? that._g.steps[1].id : "");
			}, function (oError) {
				// Okunamayan akışın kimliği altında önceki akışın çizimi kalmasın (Kaydet yanlış akışa yazardı);
				// aynı akış yeniden seçilince yeniden okunur.
				that._sOpen = "";
				that._g = FlowGraph.fromJson("");
				that._bDirty = false;
				that._select("");
				that._error(oError);
			});
		},

		/** Kaydedilmemiş çizim varsa sorar. @returns {Promise<boolean>} devam edilsin mi */
		_askUnsaved: function () {
			var that = this;
			if (!this._bDirty) {
				return Promise.resolve(true);
			}
			return new Promise(function (resolve) {
				MessageBox.confirm(that._text("dsUnsaved"), {
					onClose: function (sAction) {
						resolve(sAction === MessageBox.Action.OK);
					}
				});
			});
		},

		/** Panelde yazılıp "Uygula"ya basılmamış adım değerleri kaydetmeden önce adıma alınır. */
		/** Kullanıcı kutusuna yazılan değeri (kod ya da ad) panelin anahtarına çevirir. */
		_syncUser: function () {
			var oDs = this._ds(), p = oDs.getProperty("/p") || {}, oBox = this.byId("dsUser");
			if (p.assign === "user" && oBox) {
				oDs.setProperty("/p/user", FlowGraph.userKey(oDs.getProperty("/users"), p.user, oBox.getValue()));
			}
		},

		_takePanel: function () {
			this._syncUser();
			var p = this._ds().getProperty("/p") || {}, o = p.mode === "step" && FlowGraph.step(this._g, p.id);
			if (o && JSON.stringify(p) !== this._sPanel0) {
				FlowGraph.applyPanel(o, p);
				this._sPanel0 = JSON.stringify(p);
				this._changed();
			}
		},

		onFlowChange: function (oEvent) {
			var sId = oEvent.getParameter("selectedItem").getKey(), that = this, sOld = this._sOpen;
			var fnGo = function () {
				that._bDirty = false;
				that.getOwnerComponent().getRouter().navTo("designer", { "?query": { f: sId } }, true);
			};
			if (!this._bDirty) {
				fnGo();
				return;
			}
			this._ds().setProperty("/flowId", sOld);
			MessageBox.confirm(this._text("dsUnsaved"), {
				onClose: function (sAction) {
					if (sAction === MessageBox.Action.OK) {
						fnGo();
					}
				}
			});
		},

		/** Tuvali çizer; seçim ve simülasyon vurgusu. */
		_redraw: function () {
			this._canvas().setGraph(this._g).setSelected(this._sSel || "").setHighlight(this._aHl || []).invalidate();
		},

		/** Adım ("n3") ya da kenar ("n3>n5") seçer; özellik panelini doldurur. */
		_select: function (sId) {
			var oDs = this._ds();
			this._stopSim();
			this._sSel = sId;
			var oStep = sId && sId.indexOf(">") < 0 && FlowGraph.step(this._g, sId);
			var oEdge = sId && sId.indexOf(">") > 0 && this._edge(sId);
			if (oStep) {
				oDs.setProperty("/p", this._stepPanel(oStep));
				this._sPanel0 = JSON.stringify(oDs.getProperty("/p"));
			} else if (oEdge) {
				oDs.setProperty("/p", this._edgePanel(oEdge));
			} else {
				this._sSel = "";
				oDs.setProperty("/p", { mode: "none" });
			}
			this._redraw();
		},

		_edge: function (sId) {
			var a = sId.split(">");
			return this._g.edges.filter(function (e) { return e.src === a[0] && e.tgt === a[1]; })[0];
		},

		_stepName: function (sId) {
			var o = FlowGraph.step(this._g, sId);
			return o ? o.name || o.id : sId;
		},

		_condText: function (c) {
			if (!c.field) {
				return this._text("dsOp_");
			}
			return c.field + " " + this._text("dsOp_" + c.op) + " " + c.low + (c.op === "BT" ? " – " + c.high : "");
		},

		_stepPanel: function (o) {
			var k = FlowGraph.KINDS[o.kind] || FlowGraph.KINDS.task, that = this;
			var p = {
				mode: "step", id: o.id, kind: o.kind, kindText: this._text(k.textKey), icon: k.icon, tone: k.tone || "x",
				name: o.name, sub: o.sub, sla: o.sla, decisions: String(o.decisions || "").split(""),
				set: FlowGraph.settings(o), hasSla: SLA_KINDS.indexOf(o.kind) >= 0, skipped: SKIPPED_KINDS.indexOf(o.kind) >= 0,
				outs: this._g.edges.filter(function (e) { return e.src === o.id; }).map(function (e) {
					return { id: e.src + ">" + e.tgt, label: e.label || "—", target: that._stepName(e.tgt), cond: that._condText(e.cond) };
				})
			};
			STEP_KEYS.forEach(function (s) { p[s] = o[s]; });
			p.assignee = FlowGraph.hasAssignee(o.kind);
			if (p.assignee) {
				p.assign = p.assign || "unitmgr";
				p.slaAct = p.slaAct || "n";
				p.form = p.form || "ro";
				p.rule = o.kind === "parallel" ? p.rule || "all" : "";
				if (!p.decisions.length) {
					p.decisions = ["A"];
				}
			}
			return p;
		},

		_edgePanel: function (e) {
			return {
				mode: "edge", edge: {
					id: e.src + ">" + e.tgt, fromTo: this._text("dsEdgeFromTo", [this._stepName(e.src), this._stepName(e.tgt)]),
					label: e.label, ret: e.ret, field: e.cond.field, op: e.cond.op, low: e.cond.low, high: e.cond.high, fieldState: "None"
				}
			};
		},

		_changed: function () {
			this._bDirty = true;
		},

		onCanvasSelect: function (oEvent) {
			this._select(oEvent.getParameter("id"));
		},

		onOutPress: function (oEvent) {
			this._select(oEvent.getParameter("listItem").getBindingContext("ds").getProperty("id"));
		},

		onCanvasMove: function (oEvent) {
			var o = FlowGraph.step(this._g, oEvent.getParameter("id"));
			o.x = oEvent.getParameter("x");
			o.y = oEvent.getParameter("y");
			this._changed();
			if (o.id === this._sSel) {
				// Seçili adım taşınırken panelde yazılmış değerler silinmesin.
				this._redraw();
			} else {
				this._select(o.id);
			}
		},

		onCanvasConnect: function (oEvent) {
			var e = FlowGraph.connect(this._g, oEvent.getParameter("src"), oEvent.getParameter("tgt"));
			if (!e) {
				MessageToast.show(this._text("dsConnectRefused"));
				return;
			}
			this._changed();
			MessageToast.show(this._text("dsConnected"));
			this._select(e.src + ">" + e.tgt);
		},

		onCanvasDelete: function (oEvent) {
			this._removeStep(oEvent.getParameter("id"));
		},

		/** Paletten tuvale bırakma: bırakılan noktaya yeni adım. */
		onCanvasDrop: function (oEvent) {
			var oItem = oEvent.getParameter("draggedControl"), oBrowser = oEvent.getParameter("browserEvent");
			var oCtx = oItem && oItem.getBindingContext("ds");
			if (!oCtx) {
				return;
			}
			var p = this._canvas().toSvgPoint(oBrowser.clientX, oBrowser.clientY);
			this._add(oCtx.getProperty("key"), p.x, p.y);
		},

		/** Palet öğesine basınca (klavye ile de) adım en alta eklenir. */
		onPalettePress: function (oEvent) {
			var sKind = oEvent.getSource().getBindingContext("ds").getProperty("key");
			var iY = Math.max.apply(null, this._g.steps.map(function (s) { return s.y; }).concat([0])) + 90;
			this._add(sKind, 380, iY);
		},

		_add: function (sKind, x, y) {
			if (!this._ds().getProperty("/flowId")) {
				return;
			}
			var sText = this._text(FlowGraph.KINDS[sKind].textKey);
			var o = FlowGraph.addStep(this._g, sKind, Math.max(40, x), Math.max(40, y), sText);
			this._changed();
			MessageToast.show(this._text("dsAdded", [sText]));
			this._select(o.id);
		},

		_removeStep: function (sId) {
			if (FlowGraph.remove(this._g, sId)) {
				this._changed();
				MessageToast.show(this._text("dsDeleted"));
				this._select("");
			}
		},

		onDeleteStep: function () {
			this._removeStep(this._ds().getProperty("/p/id"));
		},

		/** Paneldeki değerler adıma yazılır (yalnız istemcide; Kaydet ile arka uca). */
		onApply: function () {
			this._syncUser();
			var p = this._ds().getProperty("/p"), o = FlowGraph.step(this._g, p.id);
			if (!o) {
				return;
			}
			FlowGraph.applyPanel(o, p);
			this._changed();
			MessageToast.show(this._text("dsApplied"));
			this._select(o.id);
		},

		onApplyEdge: function () {
			var oDs = this._ds(), q = oDs.getProperty("/p/edge"), e = this._edge(q.id);
			if (!e) {
				return;
			}
			if (q.op && !String(q.field || "").trim()) {
				oDs.setProperty("/p/edge/fieldState", "Error");
				this.byId("dsCondField").focus();
				return;
			}
			e.label = q.label;
			e.ret = !!q.ret;
			e.cond = q.op ? { field: String(q.field).trim().toUpperCase(), op: q.op, low: q.low || "", high: q.op === "BT" ? q.high || "" : "" } :
				{ field: "", op: "", low: "", high: "" };
			this._changed();
			MessageToast.show(this._text("dsApplied"));
			this._select(q.id);
		},

		onDeleteEdge: function () {
			var sId = this._ds().getProperty("/p/edge/id");
			this._g.edges = this._g.edges.filter(function (e) { return e.src + ">" + e.tgt !== sId; });
			this._changed();
			MessageToast.show(this._text("dsEdgeDeleted"));
			this._select("");
		},

		/** Değişiklik varsa saveGraph (son sürüm taslaksa günceller, yayındaysa yeni taslak açar). */
		_save: function (bForce) {
			var that = this;
			this._takePanel();
			if (!this._bDirty && !bForce) {
				return Promise.resolve(null);
			}
			return WfApi.call(this._wf(), this._flowPath(), "saveGraph", { Graph: FlowGraph.toJson(this._g) }).then(function (r) {
				that._bDirty = false;
				return that._loadFlows().then(function () { return r; });
			});
		},

		onSave: function () {
			var that = this, oDs = this._ds();
			oDs.setProperty("/busy", true);
			this._save(true).then(function (r) {
				oDs.setProperty("/busy", false);
				// Eylem yayındaki satırı döndürür; yeni taslağın sürümü yeniden okunan listededir.
				var oRow = that._row(oDs.getProperty("/flowId"));
				MessageToast.show(that._text("dsSaved", [oRow ? oRow.last.Ver : r.Ver]));
			}, this._error.bind(this));
		},

		_issues: function () {
			return WfApi.call(this._wf(), this._flowPath(), "validate").then(function (r) {
				return Array.isArray(r) ? r : r && r.value || [];
			});
		},

		_issueText: function (aIssues) {
			var nErr = aIssues.filter(function (i) { return i.Severity === "E"; }).length;
			var s = this._text("dsValResult", [nErr, aIssues.length - nErr]);
			return aIssues.length ? s + " (" + aIssues[0].Message + ")" : s;
		},

		onValidate: function () {
			var that = this, oDs = this._ds();
			oDs.setProperty("/busy", true);
			this._save().then(this._issues.bind(this)).then(function (aIssues) {
				oDs.setProperty("/busy", false);
				MessageToast.show(that._issueText(aIssues), { duration: 5000 });
				var oFirst = aIssues.filter(function (i) { return i.StepId; })[0];
				if (oFirst && FlowGraph.step(that._g, oFirst.StepId)) {
					that._select(oFirst.StepId);
				}
			}, this._error.bind(this));
		},

		/** Önce kaydet ve doğrula; hata varsa yayınlanmaz. Açık örnekler eski sürümle sürer. */
		onPublish: function () {
			var that = this, oDs = this._ds(), oRow = this._row(oDs.getProperty("/flowId"));
			this._takePanel();
			if (!this._bDirty && oRow.last.Status !== "D") {
				MessageToast.show(this._text("dsNothingToPublish"));
				return;
			}
			var iOldPub = oRow.pubVer;
			oDs.setProperty("/busy", true);
			this._save().then(this._issues.bind(this)).then(function (aIssues) {
				var aErr = aIssues.filter(function (i) { return i.Severity === "E"; });
				if (aErr.length) {
					oDs.setProperty("/busy", false);
					MessageBox.error(that._text("dsPublishBlocked", [aErr.length, aErr[0].Message]));
					return undefined;
				}
				return WfApi.call(that._wf(), that._flowPath(), "publish").then(function (r) {
					return that._loadFlows().then(function () {
						oDs.setProperty("/busy", false);
						MessageToast.show(iOldPub ? that._text("dsPublished", [r.Ver, iOldPub]) : that._text("dsPublishedFirst", [r.Ver]));
					});
				});
			}).catch(this._error.bind(this));
		},

		_dialog: function (sName) {
			var that = this;
			this._mDialogs = this._mDialogs || {};
			if (!this._mDialogs[sName]) {
				this._mDialogs[sName] = Fragment.load({
					id: this.getView().getId(), name: "zdh.main.screens.designer." + sName, controller: this
				}).then(function (oDialog) {
					that.getView().addDependent(oDialog);
					return oDialog;
				});
			}
			return this._mDialogs[sName];
		},

		onDialogClose: function (oEvent) {
			oEvent.getSource().getParent().close();
		},

		/** Koşul alanı varsa örnek değer sorulur; yoksa doğrudan çalışır. */
		onSimulate: function () {
			var aFields = FlowGraph.condFields(this._g);
			if (!aFields.length) {
				this._runSim({});
				return;
			}
			var aOld = this._ds().getProperty("/sim/fields");
			this._ds().setProperty("/sim/fields", aFields.map(function (f) {
				var o = aOld.filter(function (x) { return x.field === f; })[0];
				return { field: f, value: o ? o.value : "" };
			}));
			this._dialog("Simulate").then(function (oDialog) { oDialog.open(); });
		},

		onSimulateRun: function () {
			var m = {};
			this._ds().getProperty("/sim/fields").forEach(function (o) { m[o.field] = o.value; });
			this.byId("simDialog").close();
			this._runSim(m);
		},

		/** Yol 650 ms arayla vurgulanır, sonunda adım sayısı ve SLA toplamı (Ruling 9). */
		_runSim: function (mValues) {
			var r = FlowGraph.simulate(this._g, mValues), that = this, i = 0;
			if (!r.path.length) {
				MessageToast.show(this._text("dsSimNoStart"));
				return;
			}
			this._stopSim();
			this._iSim = setInterval(function () {
				i++;
				that._aHl = r.path.slice(0, i);
				that._redraw();
				if (i >= r.path.length) {
					clearInterval(that._iSim);
					that._iSim = null;
					MessageToast.show(r.done ? that._text("dsSimDone", [r.path.length, r.hours]) : r.loop ?
						that._text("dsSimLoop", [that._stepName(r.loop)]) : that._text("dsSimStuck", [that._stepName(r.path[r.path.length - 1])]));
				}
			}, SIM_MS);
		},

		_stopSim: function () {
			if (this._iSim) {
				clearInterval(this._iSim);
				this._iSim = null;
			}
			this._aHl = [];
		},

		onNewFlow: function () {
			this._ds().setProperty("/nf", { id: "", name: "", doctypes: [] });
			this._lists();
			this._dialog("NewFlow").then(function (oDialog) { oDialog.open(); });
		},

		/** ZC_DH_Flow oluşturma: v1 taslak, başlangıç → bitiş; sonra açılır. */
		onNewFlowCreate: function () {
			var that = this, oNf = this._ds().getProperty("/nf"), sId = String(oNf.id || "").trim().toUpperCase();
			if (!sId || !String(oNf.name || "").trim()) {
				MessageToast.show(this._text("dsNewMissing"));
				return;
			}
			// Doğrudan POST: kod kullanımdaysa (094) ya da yetki yoksa (040) ileti gösterilir, pencere açık kalır.
			return Once.run(this, "newFlow", function () {
				return ServicePost.create(that._wf(), "Flow",
					{ FlowId: sId, Ver: 1, Name: oNf.name.trim(), Doctypes: (oNf.doctypes || []).join(",") });
			}).then(function () {
				that.byId("newFlowDialog").close();
				MessageToast.show(that._text("dsCreated", [sId]));
				return that._loadFlows().then(function () {
					that._bDirty = false;
					that.getOwnerComponent().getRouter().navTo("designer", { "?query": { f: sId } }, true);
				});
			}).catch(function (oError) {
				that._error(oError);
			});
		}
	});
});
