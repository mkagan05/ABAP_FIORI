sap.ui.define([
	"sap/ui/core/mvc/Controller",
	"sap/ui/core/Fragment",
	"sap/ui/model/json/JSONModel",
	"sap/ui/model/Sorter",
	"sap/ui/model/Filter",
	"sap/ui/model/FilterOperator",
	"sap/ui/core/format/DateFormat",
	"sap/m/MessageToast",
	"sap/m/MessageBox",
	"./FlowGraph",
	"./Expr",
	"./SysPanel",
	"./TryResult",
	"zdh/main/model/WfApi",
	"zdh/main/model/ServicePost",
	"zdh/main/model/Once"
], function (Controller, Fragment, JSONModel, Sorter, Filter, FilterOperator, DateFormat, MessageToast, MessageBox, FlowGraph, Expr,
	SysPanel, TryResult, WfApi, ServicePost, Once) {
	"use strict";

	var DATE = DateFormat.getDateInstance({ style: "medium" });
	var STATE = { P: "Success", D: "Indication06", O: "None" };
	var STEP_KEYS = ["assign", "role", "user", "rule", "slaAct", "form"];
	var SLA_KINDS = ["task", "parallel", "review", "esign", "timer"];
	var SYS_KINDS = ["sap", "code"];
	/** Panel imzasına girmeyen, ekrandan türeyen alanlar. */
	var DERIVED = ["fields", "params", "paramRows", "missingText", "outs", "issue", "issueText"];
	var SIM_MS = 650;
	/** ZC_DH_WfTry Vars süzgecinin en büyük uzunluğu (ZCL_DH_WF_TRY_Q gc_max_vars). */
	var MAX_VARS = 1333;

	/**
	 * Akış tasarımcısı (prototip "designer"): palet, SVG tuval (FlowCanvas), özellik paneli. Grafik istemcide
	 * düzenlenir, ZUI_DH_WF Flow eylemleriyle (getGraph, saveGraph, validate, publish) yazılır. "designer?f=<akış>".
	 */
	return Controller.extend("zdh.main.screens.designer.Designer", {
		onInit: function () {
			var that = this;
			this._g = { steps: [], edges: [], vars: [] };
			this._mParams = {};
			this._bDirty = false;
			this.getView().setModel(new JSONModel({
				busy: false, flowId: "", flows: [], info: {}, roles: [], users: [], doctypes: [], p: { mode: "none" },
				tab: "props", vars: [], varNames: [], funcs: [], actions: [], needsAdmin: false,
				kinds: Object.keys(FlowGraph.KINDS).map(function (k) {
					var o = FlowGraph.KINDS[k];
					return { key: k, text: that._text(o.textKey), icon: o.icon, tone: o.tone || "x", planned: !!o.planned };
				}),
				sim: { fields: [], vars: [], sys: "ok", real: false }, "try": { vars: [], rows: [] }, simRes: { steps: [], vars: [] }, nf: { id: "", name: "", doctypes: [] }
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
				// İzin listeleri (yalnız etkinler): okunamazsa seçim kutusu boş kalır, roller etkilenmez.
				var aActive = [new Filter("Active", FilterOperator.EQ, true)];
				WfApi.read(oWf, "/WfFunc", aActive, [new Sorter("FuncName")], 1000).then(function (a) {
					oDs.setProperty("/funcs", a);
				}, function () { /* izin listesi yoksa boş */ });
				WfApi.read(oWf, "/WfAction", aActive, [new Sorter("ClassName")], 1000).then(function (a) {
					oDs.setProperty("/actions", a);
				}, function () { /* izin listesi yoksa boş */ });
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
				that._needsAdmin();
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
				that._syncVars();
				that._needsAdmin();
				oDs.setProperty("/busy", false);
				that._select(that._g.steps.length > 1 ? that._g.steps[1].id : "");
			}, function (oError) {
				// Okunamayan akışın kimliği altında önceki akışın çizimi kalmasın (Kaydet yanlış akışa yazardı);
				// aynı akış yeniden seçilince yeniden okunur.
				that._sOpen = "";
				that._g = FlowGraph.fromJson("");
				that._bDirty = false;
				that._syncVars();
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
			if (o && this._sig(p) !== this._sPanel0) {
				FlowGraph.applyPanel(o, p);
				this._sPanel0 = this._sig(p);
				this._changed();
			}
		},

		/** Panelin adıma yazılacak kısmı (ekrandan türeyen alanlar hariç): değişiklik denetimi için. */
		_sig: function (p) {
			return JSON.stringify(p, function (k, v) { return DERIVED.indexOf(k) >= 0 ? undefined : v; });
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
				this._sPanel0 = this._sig(oDs.getProperty("/p"));
				this._loadParams();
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
			if (String(c.expr || "").trim()) {
				return c.expr;
			}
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
				set: SysPanel.toPanel(o.kind, FlowGraph.settings(o), this._paramsOf(o.kind, FlowGraph.settings(o))),
				params: this._paramsOf(o.kind, FlowGraph.settings(o)), missingText: "",
				hasSla: SLA_KINDS.indexOf(o.kind) >= 0, skipped: FlowGraph.SKIPPED_KINDS.indexOf(o.kind) >= 0,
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
			var bExpr = !!String(e.cond.expr || "").trim();
			return {
				mode: "edge", edge: {
					id: e.src + ">" + e.tgt, fromTo: this._text("dsEdgeFromTo", [this._stepName(e.src), this._stepName(e.tgt)]),
					label: e.label, ret: e.ret, err: !!e.err, field: e.cond.field, op: e.cond.op, low: e.cond.low, high: e.cond.high,
					fieldState: "None", expr: e.cond.expr || "", exprState: "None", exprStateText: "",
					mode: bExpr ? "expr" : "simple", isElse: !bExpr && !e.cond.field
				}
			};
		},

		_changed: function () {
			this._bDirty = true;
			this._needsAdmin();
		},

		/** Yayın düğmesi: SAP (fonksiyonlu) ya da kod adımı varsa yalnız yönetici (ileti 188). */
		_needsAdmin: function () {
			var oRow = this._row(this._ds().getProperty("/flowId"));
			var bServer = !!(oRow && !this._bDirty && oRow.last.Status === "D" && oRow.last.NeedsAdmin);
			this._ds().setProperty("/needsAdmin", bServer || FlowGraph.needsAdmin(this._g));
		},

		// --- Değişkenler sekmesi ---------------------------------------------------------------------------

		/** Sekmedeki tablo grafiğin değişken dizisine bağlıdır; adlar ve sorunlar yenilenir. */
		_syncVars: function () {
			var oDs = this._ds(), that = this, aVars = this._g.vars;
			var aIssues = FlowGraph.varIssues(aVars);
			aVars.forEach(function (v, i) {
				v.issue = aIssues[i];
				v.issueText = aIssues[i] ? that._text(aIssues[i] === "dup" ? "dsVarErr_dup" : "dsVarErr_name") : "";
			});
			oDs.setProperty("/vars", aVars);
			oDs.setProperty("/varNames", [{ key: "", text: "" }].concat(aVars.filter(function (v) { return !v.issue; }).map(function (v) {
				return { key: v.name, text: v.name };
			})));
			oDs.refresh(true);
			return aIssues.filter(Boolean).length === 0;
		},

		onVarAdd: function () {
			this._g.vars.push({ name: "", type: "S", init: "", descr: "" });
			this._changed();
			this._syncVars();
		},

		onVarDelete: function (oEvent) {
			var oCtx = oEvent.getSource().getBindingContext("ds"), i = Number(oCtx.getPath().split("/").pop());
			this._g.vars.splice(i, 1);
			this._changed();
			this._syncVars();
		},

		onVarChange: function (oEvent) {
			var v = oEvent.getSource().getBindingContext("ds").getObject();
			v.name = String(v.name || "").trim().toUpperCase();
			this._changed();
			this._syncVars();
		},

		// --- SAP / kod adımı ----------------------------------------------------------------------------------

		_target: function (sKind, oSet) {
			return String((sKind === "sap" ? oSet.func : oSet["class"]) || "").trim().toUpperCase();
		},

		_paramsOf: function (sKind, oSet) {
			var a = SYS_KINDS.indexOf(sKind) >= 0 && this._mParams[sKind + ":" + this._target(sKind, oSet)];
			return SysPanel.params(a || []);
		},

		/** Seçili SAP/kod adımının parametreleri (WfFuncParam, FuncName ya da ClassName süzgeci); önbellekli. */
		_loadParams: function () {
			var oDs = this._ds(), p = oDs.getProperty("/p"), that = this;
			if (!p || p.mode !== "step" || SYS_KINDS.indexOf(p.kind) < 0) {
				return Promise.resolve();
			}
			var sTarget = this._target(p.kind, p.set), sKey = p.kind + ":" + sTarget, sId = p.id;
			var pRows = !sTarget ? Promise.resolve([]) : this._mParams[sKey] ? Promise.resolve(this._mParams[sKey]) :
				WfApi.read(this._wf(), "/WfFuncParam", [new Filter(p.kind === "sap" ? "FuncName" : "ClassName", FilterOperator.EQ, sTarget)],
					[new Sorter("Param")], 500).then(function (a) {
					that._mParams[sKey] = a;
					return a;
				}, function () { return []; });
			return pRows.then(function (aRows) {
				var q = oDs.getProperty("/p");
				if (!q || q.id !== sId || that._target(q.kind, q.set) !== sTarget) {
					return;
				}
				q.params = SysPanel.params(aRows);
				q.paramRows = aRows;
				SysPanel.refreshFields(q.set, q.params);
				that._missing();
			});
		},

		_missing: function () {
			var oDs = this._ds(), q = oDs.getProperty("/p"), a = SysPanel.missing(q.paramRows, q.set["in"]);
			q.missingText = a.length ? this._text("dsSysMissing", [a.join(", ")]) : "";
			oDs.refresh(true);
		},

		onSysTargetChange: function () {
			this._loadParams();
		},

		onSysParamChange: function (oEvent) {
			var oCtx = oEvent.getSource().getBindingContext("ds"), m = oCtx.getObject(), q = this._ds().getProperty("/p");
			var bOut = oCtx.getPath().indexOf("/out/") >= 0;
			m.fields = SysPanel.fieldsOf(q.params[bOut ? "out" : "in"], m.param);
			m.field = "";
			m.row = 0;
			this._missing();
		},

		_addRow: function (sList, oRow) {
			var oDs = this._ds(), a = (oDs.getProperty("/p/set/" + sList) || []).slice();
			a.push(oRow);
			oDs.setProperty("/p/set/" + sList, a);
			if (sList === "in") {
				this._missing();
			}
		},

		_delRow: function (oEvent, sList) {
			var oDs = this._ds(), i = Number(oEvent.getSource().getBindingContext("ds").getPath().split("/").pop());
			var a = (oDs.getProperty("/p/set/" + sList) || []).slice();
			a.splice(i, 1);
			oDs.setProperty("/p/set/" + sList, a);
			if (sList === "in") {
				this._missing();
			}
		},

		onSysAddIn: function () {
			this._addRow("in", { param: "", field: "", row: 0, expr: "", fields: [] });
		},

		onSysAddOut: function () {
			this._addRow("out", { param: "", field: "", row: 0, "var": "", count: false, fields: [] });
		},

		onSysDelIn: function (oEvent) {
			this._delRow(oEvent, "in");
		},

		onSysDelOut: function (oEvent) {
			this._delRow(oEvent, "out");
		},

		// --- Atama adımı ve ifadeler --------------------------------------------------------------------------

		onAssignAdd: function () {
			this._addRow("lines", { text: "" });
		},

		onAssignDel: function (oEvent) {
			this._delRow(oEvent, "lines");
		},

		/** İfade hatasının metni (ileti 178-193 karşılıkları). */
		_exprMsg: function (e) {
			// Boş argüman dizisi getText'i biçimlemeye zorlar: tek kesme işareti ("Nolga bo'lish") yutulur.
			return e && e.msgno ? this._text("dsExprErr" + e.msgno, e.args && e.args.length ? e.args : undefined)
				: String(e && e.message || e);
		},

		/** "Dene" ortamı: simülasyon penceresindeki alan ve başlangıç değerleri. */
		_tryEnv: function () {
			var oSim = this._ds().getProperty("/sim"), mVal = { DECISION: "A" }, mVars = {};
			oSim.fields.forEach(function (o) { mVal[o.field] = o.value; });
			oSim.vars.forEach(function (o) { mVars[o.name] = o.value; });
			return FlowGraph.env(this._g, mVal, FlowGraph.initVars(this._g, mVars));
		},

		_try: function (sExpr, sPrefix) {
			try {
				var v = Expr.evaluate(sExpr, this._tryEnv());
				MessageToast.show((sPrefix || "") + this._text("dsTryResult", [Expr.toText(v), this._text("dsVarType_" + v.kind)]));
			} catch (e) {
				MessageBox.error(this._exprMsg(e));
			}
		},

		onTryCond: function () {
			this._try(this._ds().getProperty("/p/edge/expr"));
		},

		onAssignTry: function (oEvent) {
			var sLine = oEvent.getSource().getBindingContext("ds").getProperty("text");
			try {
				var a = FlowGraph.parseAssign(sLine);
				this._try(a.expr, a.name + " · ");
			} catch (e) {
				MessageBox.error(this._exprMsg(e));
			}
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
			var oNone = { field: "", op: "", low: "", high: "", expr: "" };
			if (!e) {
				return;
			}
			var bCond = !q.err && !q.isElse;
			if (bCond && q.mode === "expr") {
				var aErr = String(q.expr || "").trim() ? Expr.check(q.expr, this._g.vars.map(function (v) { return v.name; })) :
					[{ msgno: "178", args: ["1", "END"] }];
				oDs.setProperty("/p/edge/exprState", aErr.length ? "Error" : "None");
				oDs.setProperty("/p/edge/exprStateText", aErr.length ? this._exprMsg(aErr[0]) : "");
				if (aErr.length) {
					this.byId("dsCondExpr").focus();
					return;
				}
			}
			if (bCond && q.mode === "simple" && q.op && !String(q.field || "").trim()) {
				oDs.setProperty("/p/edge/fieldState", "Error");
				this.byId("dsCondField").focus();
				return;
			}
			e.label = q.label;
			e.ret = !!q.ret;
			e.err = !!q.err;
			e.cond = !bCond ? oNone : q.mode === "expr" ? Object.assign({}, oNone, { expr: q.expr.trim() }) :
				q.op ? { field: String(q.field).trim().toUpperCase(), op: q.op, low: q.low || "", high: q.op === "BT" ? q.high || "" : "", expr: "" } :
					oNone;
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
			if (!this._syncVars()) {
				this._ds().setProperty("/tab", "vars");
				return Promise.reject(new Error(this._text("dsVarsInvalid")));
			}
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
		/** Koşul alanı, değişken ya da SAP/kod adımı varsa değerler sorulur; yoksa doğrudan çalışır. */
		onSimulate: function () {
			this._takePanel();
			var g = this._g, aFields = FlowGraph.condFields(g), oSim = this._ds().getProperty("/sim");
			var bSys = g.steps.some(FlowGraph.isSystemStep);
			if (!aFields.length && !g.vars.length && !bSys) {
				this._runSim({}, {});
				return;
			}
			var old = function (a, sKey, s) {
				var o = a.filter(function (x) { return x[sKey] === s; })[0];
				return o && o.value;
			};
			this._ds().setProperty("/sim", {
				fields: aFields.map(function (f) { return { field: f, value: old(oSim.fields, "field", f) || "" }; }),
				vars: g.vars.map(function (v) {
					var s = old(oSim.vars, "name", v.name);
					return { name: v.name, value: s === undefined ? v.init : s };
				}),
				sys: oSim.sys || "ok", hasSys: bSys, real: !!oSim.real && bSys && !!this._isAdmin()
			});
			this._dialog("Simulate").then(function (oDialog) { oDialog.open(); });
		},

		onSimulateRun: function () {
			var m = {}, mVars = {}, oSim = this._ds().getProperty("/sim");
			oSim.fields.forEach(function (o) { m[o.field] = o.value; });
			oSim.vars.forEach(function (o) { mVars[o.name] = o.value; });
			this.byId("simDialog").close();
			return this._runSim(m, { vars: mVars, sys: oSim.sys, real: !!oSim.real && !!this._isAdmin() });
		},

		_isAdmin: function () {
			var oView = this.getOwnerComponent().getModel("view");
			return !!(oView && oView.getProperty("/admin"));
		},

		/**
		 * Simülasyon: oOpt.real ise (yönetici) önce kaydedilir, SAP/kod adımları WfTry ile gerçekten çağrılır (geri
		 * alınır), dönen değişkenler sonraki koşullarda kullanılır; sonunda adım başına sonuç penceresi.
		 */
		_runSim: function (mValues, oOpt) {
			var that = this, oDs = this._ds();
			if (!oOpt || !oOpt.real) {
				this._play(FlowGraph.simulate(this._g, mValues, oOpt), false);
				return Promise.resolve();
			}
			this._stopSim();
			oDs.setProperty("/busy", true);
			return this._save().then(function () {
				return FlowGraph.simulateAsync(that._g, mValues, { vars: oOpt.vars, call: function (oStep, mVars) {
					return that._tryCall(oStep.id, Object.keys(mVars).map(function (k) { return { name: k, value: mVars[k] }; }))
						.then(function (o) { return { ok: o.ok, error: o.error, vars: o.varMap }; });
				} });
			}).then(function (r) {
				oDs.setProperty("/busy", false);
				that._play(r, true);
			}, this._error.bind(this));
		},

		/** Yol 650 ms arayla vurgulanır, sonunda adım sayısı ve SLA toplamı (Ruling 9). */
		_play: function (r, bReal) {
			var that = this, i = 0;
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
					MessageToast.show(that._simText(r));
					if (bReal && r.sys.length) {
						that._showSimResult(r);
					}
				}
			}, SIM_MS);
		},

		_simText: function (r) {
			if (r.done) {
				return this._text("dsSimDone", [r.path.length, r.hours]);
			}
			if (r.failed) {
				var sName = this._stepName(r.failed);
				return r.wait ? this._text("dsSimWait", [sName, r.sysError]) :
					r.error ? this._text("dsSimFailedErr", [sName, this._exprMsg(r.error)]) :
						r.sysError ? this._text("dsSimFailedErr", [sName, r.sysError]) : this._text("dsSimFailed", [sName]);
			}
			return r.loop ? this._text("dsSimLoop", [this._stepName(r.loop)]) :
				this._text("dsSimStuck", [this._stepName(r.path[r.path.length - 1])]);
		},

		_showSimResult: function (r) {
			var that = this;
			this._ds().setProperty("/simRes", {
				steps: r.sys.map(function (o) {
					return { name: that._stepName(o.id), ok: o.ok,
						text: o.ok ? that._text("dsSimResOk") : that._text("dsSimResErr") + (o.error ? ": " + o.error : "") };
				}),
				vars: Object.keys(r.vars || {}).map(function (k) { return { name: k, value: r.vars[k] }; })
			});
			this._dialog("SimResult").then(function (oDialog) { oDialog.open(); });
		},

		// --- SAP / kod adımını deneme (WfTry) -------------------------------------------------------------------

		/**
		 * Kaydedilmiş son sürümdeki adımı ZUI_DH_WF WfTry ile çağırır (yönetici; her zaman geri alınır).
		 * @param {string} sStepId adım
		 * @param {Array<{name: string, value: string}>} aVars değişken başlangıç değerleri
		 * @returns {Promise<object>} TryResult.group sonucu
		 */
		_tryCall: function (sStepId, aVars) {
			var sVars = TryResult.varsJson(aVars), oRow = this._row(this._ds().getProperty("/flowId"));
			if (sVars.length > MAX_VARS) {
				return Promise.reject(new Error(this._text("dsTryVarsLong", [MAX_VARS])));
			}
			// Doğrudan istek: Vars JSON'u toplu isteğe girmez; sonuç her çağrıda yeniden okunur.
			return WfApi.read(this._wf(), "/WfTry", TryResult.filters(oRow.id, oRow.last.Ver, sStepId, sVars),
				[new Sorter("Seq")], 1000, { $$groupId: "$direct" }).then(TryResult.group);
		},

		/** Seçili SAP/kod adımı için deneme penceresi; kaydedilmemiş çizim Çalıştır'da önce kaydedilir. */
		onTry: function () {
			this._takePanel();
			var oDs = this._ds(), p = oDs.getProperty("/p"), oOld = oDs.getProperty("/try") || {};
			var mOld = {};
			(oOld.vars || []).forEach(function (v) { mOld[v.name] = v.value; });
			oDs.setProperty("/try", {
				id: p.id, title: this._text("dsTryTitle", [this._stepName(p.id)]), dirty: this._bDirty, busy: false, done: false,
				ok: false, strip: "", rows: [],
				vars: this._g.vars.filter(function (v) { return String(v.name || "").trim(); }).map(function (v) {
					return { name: v.name, value: mOld[v.name] === undefined ? v.init : mOld[v.name] };
				})
			});
			this._dialog("Try").then(function (oDialog) { oDialog.open(); });
		},

		onTryRun: function () {
			var oDs = this._ds(), t = oDs.getProperty("/try"), that = this;
			oDs.setProperty("/try/busy", true);
			return this._save().then(function () {
				oDs.setProperty("/try/dirty", false);
				return that._tryCall(t.id, t.vars);
			}).then(function (o) {
				oDs.setProperty("/try/ok", o.ok);
				oDs.setProperty("/try/strip", o.ok ? that._text("dsTryOk", [o.target]) : that._text("dsTryErr", [o.error || o.target]));
				oDs.setProperty("/try/rows", o.rows.map(function (r) {
					return { section: that._text("dsTrySec_" + r.kind), name: r.name, value: r.value, state: r.state };
				}));
			}, function (oError) {
				oDs.setProperty("/try/ok", false);
				oDs.setProperty("/try/strip", that._text("dsTryErr", [WfApi.message(oError)]));
				oDs.setProperty("/try/rows", []);
			}).then(function () {
				oDs.setProperty("/busy", false);
				oDs.setProperty("/try/done", true);
				oDs.setProperty("/try/busy", false);
			});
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
