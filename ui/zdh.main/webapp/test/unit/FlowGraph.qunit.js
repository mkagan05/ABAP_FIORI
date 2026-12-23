/* global QUnit */
sap.ui.define(["zdh/main/screens/designer/FlowGraph", "zdh/main/screens/designer/SysPanel"], function (FlowGraph, SysPanel) {
	"use strict";

	var pGraphs = fetch(sap.ui.require.toUrl("zdh/main/localService/wf/data/graphs.json")).then(function (r) { return r.json(); });
	function graph(sKey) {
		return pGraphs.then(function (m) { return FlowGraph.fromJson(JSON.stringify(m[sKey])); });
	}
	function tiny() {
		return FlowGraph.fromJson(JSON.stringify({ steps: [
			{ id: "n1", kind: "start", x: 100, y: 40 }, { id: "n2", kind: "task", x: 100, y: 140 }, { id: "n3", kind: "end", x: 100, y: 240 }
		], edges: [{ src: "n1", tgt: "n2" }, { src: "n2", tgt: "n3" }] }));
	}

	QUnit.module("FlowGraph");

	QUnit.test("KINDS: 14 tür, şekil ve etiket anahtarı", function (assert) {
		var a = Object.keys(FlowGraph.KINDS);
		assert.deepEqual(a, ["start", "end", "task", "parallel", "gateway", "review", "final", "esign", "sap", "code", "assign", "mail",
			"timer", "sub"]);
		assert.equal(FlowGraph.KINDS.assign.icon, "sap-icon://edit-outside");
		assert.equal(FlowGraph.KINDS.assign.shape, "rect");
		assert.equal(FlowGraph.KINDS.code.icon, "sap-icon://syntax");
		assert.deepEqual(FlowGraph.SKIPPED_KINDS, ["mail", "timer", "sub"]);
		assert.equal(FlowGraph.KINDS.start.shape, "circle");
		assert.equal(FlowGraph.KINDS.gateway.shape, "diamond");
		assert.equal(FlowGraph.KINDS.esign.shape, "rect");
		assert.equal(FlowGraph.KINDS.esign.planned, true);
		assert.equal(FlowGraph.KINDS.task.textKey, "dsKindTask");
	});

	QUnit.test("fromJson eksik alanları doldurur, toJson ile gidiş-dönüş", function (assert) {
		var g = tiny();
		assert.equal(g.steps[1].name, "");
		assert.equal(g.steps[1].sla, 0);
		assert.deepEqual(g.edges[0].cond, { field: "", op: "", low: "", high: "", expr: "" });
		assert.strictEqual(g.edges[0].ret, false);
		assert.strictEqual(g.edges[0].err, false);
		var g2 = FlowGraph.fromJson(FlowGraph.toJson(g));
		assert.deepEqual(g2, g, "aynı");
		assert.deepEqual(FlowGraph.fromJson(""), { steps: [], edges: [], vars: [] }, "boş");
	});

	QUnit.test("JSON gidiş-dönüş: vars, cond.expr ve err korunur", function (assert) {
		var g = FlowGraph.fromJson(JSON.stringify({
			steps: [{ id: "n1", kind: "start" }, { id: "n2", kind: "sap" }, { id: "n3", kind: "end" }],
			edges: [{ src: "n1", tgt: "n2" }, { src: "n2", tgt: "n3", cond: { expr: "TUTAR > 10" } }, { src: "n2", tgt: "n1", err: true }],
			vars: [{ name: "TUTAR", type: "N", init: "0", descr: "Tutar" }, { name: "AD" }]
		}));
		assert.deepEqual(g.vars, [{ name: "TUTAR", type: "N", init: "0", descr: "Tutar" }, { name: "AD", type: "S", init: "", descr: "" }]);
		assert.equal(g.edges[1].cond.expr, "TUTAR > 10");
		assert.strictEqual(g.edges[2].err, true);
		g.vars[0].nameState = "Error";
		var o = JSON.parse(FlowGraph.toJson(g));
		assert.deepEqual(o.vars[0], { name: "TUTAR", type: "N", init: "0", descr: "Tutar" }, "yalnız tanım alanları yazılır");
		assert.equal(o.edges[1].cond.expr, "TUTAR > 10");
		assert.strictEqual(o.edges[2].err, true);
		assert.deepEqual(FlowGraph.fromJson(FlowGraph.toJson(g)).edges, g.edges);
	});

	QUnit.test("normalizeSettings: eski onError eşlemesi, op silinir", function (assert) {
		assert.deepEqual(FlowGraph.normalizeSettings("sap", { onError: "r" }), { retry: 3, onError: "wait" });
		assert.deepEqual(FlowGraph.normalizeSettings("sap", { op: "inv", onError: "s" }), { onError: "stop" });
		assert.deepEqual(FlowGraph.normalizeSettings("sap", { onError: "r", retry: 2 }), { retry: 2, onError: "wait" }, "verilen retry korunur");
		assert.deepEqual(FlowGraph.normalizeSettings("code", { onError: "branch" }), { onError: "branch" });
		var o = FlowGraph.settings({ kind: "sap", settings: "{\"op\":\"inv\",\"onError\":\"r\"}" });
		assert.equal(o.onError, "wait");
		assert.equal(o.retry, 3);
		assert.equal(o.waitMin, 5, "varsayılan");
		assert.equal(o.commit, "auto");
		assert.strictEqual(o.op, undefined);
		assert.deepEqual(FlowGraph.settings({ kind: "code", settings: "" }).commit, "none");
		assert.deepEqual(FlowGraph.settings({ kind: "assign", settings: "" }), { lines: [] });
	});

	QUnit.test("applyPanel: atama satırları ve sistem adımı eşlemeleri temizlenerek yazılır", function (assert) {
		var o = bare("assign");
		FlowGraph.applyPanel(o, { name: "Ata", set: { lines: [{ text: "TUTAR = 1 + 2" }, { text: "  " }] } });
		assert.deepEqual(JSON.parse(o.settings), { lines: ["TUTAR = 1 + 2"] });
		var s = bare("sap");
		FlowGraph.applyPanel(s, { name: "BAPI", set: { func: "bapi_x", returnVar: "", commit: "auto", retry: 0, waitMin: 5, onError: "stop",
			rerun: false, op: "inv",
			"in": [{ param: "DOCUMENTHEADER", field: "COMP_CODE", row: 0, expr: "'1000'", fields: [{ key: "COMP_CODE" }] }, { param: "", expr: "1" }],
			out: [{ param: "OBJ_KEY", field: "", row: 0, "var": "KEY", count: false, fields: [] },
				{ param: "RETURN", count: true, "var": "N", field: "X", row: 2 }] } });
		var j = JSON.parse(s.settings);
		assert.equal(j.func, "BAPI_X");
		assert.strictEqual(j.op, undefined);
		assert.deepEqual(j["in"], [{ param: "DOCUMENTHEADER", field: "COMP_CODE", expr: "'1000'" }]);
		assert.deepEqual(j.out, [{ param: "OBJ_KEY", "var": "KEY" }, { param: "RETURN", count: true, "var": "N" }]);
	});

	QUnit.test("needsAdmin: kod adımı ya da fonksiyonu dolu SAP adımı", function (assert) {
		var g = tiny();
		assert.notOk(FlowGraph.needsAdmin(g));
		var s = FlowGraph.addStep(g, "sap", 0, 0);
		assert.notOk(FlowGraph.needsAdmin(g), "fonksiyonsuz SAP adımı atlanır");
		s.settings = JSON.stringify({ func: "BAPI_X" });
		assert.ok(FlowGraph.needsAdmin(g));
		s.kind = "assign";
		assert.notOk(FlowGraph.needsAdmin(g));
		FlowGraph.addStep(g, "code", 0, 0);
		assert.ok(FlowGraph.needsAdmin(g));
	});

	QUnit.test("varIssues: ad kuralı, ayrılmış ad, yineleme ve tip", function (assert) {
		var a = FlowGraph.varIssues([{ name: "TUTAR", type: "N" }, { name: "1X", type: "S" }, { name: "AND", type: "S" },
			{ name: "TUTAR", type: "S" }, { name: "OK", type: "Q" }]);
		assert.deepEqual(a, ["", "name", "name", "dup", "type"]);
	});

	QUnit.test("nodeBox: daire 44, eşkenar dörtgen 68, dikdörtgen 200×56", function (assert) {
		assert.deepEqual(FlowGraph.nodeBox({ kind: "start", x: 10, y: 20 }), { x: 10, y: 20, w: 44, h: 44 });
		assert.deepEqual(FlowGraph.nodeBox({ kind: "gateway", x: 10, y: 20 }), { x: 10, y: 20, w: 68, h: 68 });
		assert.deepEqual(FlowGraph.nodeBox({ kind: "task", x: 10, y: 20 }), { x: 10, y: 20, w: 200, h: 56 });
	});

	QUnit.test("edgePath: aynı sütunda düz, değilse dik açılı; iade solda", function (assert) {
		var a = { kind: "task", x: 380, y: 130 }, b = { kind: "gateway", x: 380, y: 232 }, c = { kind: "task", x: 170, y: 336 };
		assert.equal(FlowGraph.edgePath(a, b).d, "M380 158 V198");
		assert.equal(FlowGraph.edgePath(b, c).d, "M380 266 V287 H170 V308");
		var r = FlowGraph.edgePath(c, a, true, 40);
		assert.equal(r.d, "M70 336 H40 V130 H280");
		assert.equal(r.lx, 46);
	});

	QUnit.test("addStep benzersiz kimlik verir", function (assert) {
		var g = tiny();
		var s = FlowGraph.addStep(g, "mail", 300, 400, "Bildirim");
		assert.equal(s.id, "n4");
		assert.equal(s.kind, "mail");
		assert.equal(s.name, "Bildirim");
		assert.equal(g.steps.length, 4);
		g.steps.push({ id: "s9", kind: "task" });
		assert.equal(FlowGraph.addStep(g, "task", 0, 0).id, "n10", "en büyük sayının bir fazlası");
	});

	QUnit.test("connect refuses duplicate and self", function (assert) {
		var g = tiny();
		assert.ok(FlowGraph.connect(g, "n1", "n3"), "yeni kenar");
		assert.strictEqual(FlowGraph.connect(g, "n1", "n3"), null, "ikinci kez yok");
		assert.strictEqual(FlowGraph.connect(g, "n2", "n2"), null, "kendine yok");
		assert.strictEqual(FlowGraph.connect(g, "n2", "x"), null, "olmayan adım");
		assert.equal(g.edges.length, 3);
	});

	QUnit.test("remove drops edges", function (assert) {
		var g = tiny();
		assert.ok(FlowGraph.remove(g, "n2"));
		assert.deepEqual(g.steps.map(function (s) { return s.id; }), ["n1", "n3"]);
		assert.equal(g.edges.length, 0);
		assert.notOk(FlowGraph.remove(g, "n2"), "yok");
	});

	QUnit.test("evalCond: sayısal, metin, içerir, aralık, eksik değer", function (assert) {
		var c = function (field, op, low, high) { return { field: field, op: op, low: low, high: high || "" }; };
		assert.ok(FlowGraph.evalCond(c("WRBTR", "GT", "50000000"), { WRBTR: "120000000" }));
		assert.ok(FlowGraph.evalCond(c("X", "LT", "10"), { X: "9" }), "sayısal");
		assert.ok(FlowGraph.evalCond(c("X", "CP", "fatura"), { X: "Gelen FATURA" }), "içerir");
		assert.ok(FlowGraph.evalCond(c("X", "BT", "5", "10"), { X: "10" }), "kapalı aralık");
		assert.notOk(FlowGraph.evalCond(c("X", "GT", "5"), {}), "eksik değer yanlış");
		assert.ok(FlowGraph.evalCond(c("", "", ""), {}), "koşulsuz doğru");
		assert.ok(FlowGraph.evalCond(c("DOCTYPE", "EQ", "ZFI_INV"), { DOCTYPE: "ZFI_INV" }));
	});

	QUnit.test("simulate WF01 120 mn → n1,n2,n3,n5,n6,n7,n8", function (assert) {
		return graph("WF01-3").then(function (g) {
			var r = FlowGraph.simulate(g, { WRBTR: "120000000" });
			assert.deepEqual(r.path, ["n1", "n2", "n3", "n5", "n6", "n7", "n8"]);
			assert.equal(r.hours, 40);
			assert.ok(r.done, "bitişe ulaştı");
		});
	});

	QUnit.test("simulate WF01 10 mn → n4 yolu", function (assert) {
		return graph("WF01-3").then(function (g) {
			assert.deepEqual(FlowGraph.simulate(g, { WRBTR: "10000000" }).path, ["n1", "n2", "n3", "n4", "n6", "n7", "n8"]);
		});
	});

	QUnit.test("simulate: koşulun sağlandığı iade dalı döngüyü durdurur", function (assert) {
		return graph("WF02-2").then(function (g) {
			assert.deepEqual(FlowGraph.simulate(g, {}).path, ["s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8"]);
			var r = FlowGraph.simulate(g, { OPENCHG: "2" });
			assert.notOk(r.done, "bitmedi");
			assert.equal(r.loop, "s2", "döngü adımı");
		});
	});

	function sysGraph(sOnError) {
		return FlowGraph.fromJson(JSON.stringify({
			steps: [{ id: "n1", kind: "start" }, { id: "n2", kind: "assign", settings: JSON.stringify({ lines: ["TUTAR = TUTAR * 2"] }) },
				{ id: "n3", kind: "sap", settings: JSON.stringify({ func: "BAPI_X", onError: sOnError }) },
				{ id: "n4", kind: "gateway" }, { id: "n5", kind: "end" }, { id: "n6", kind: "end" }, { id: "n7", kind: "task" }],
			edges: [{ src: "n1", tgt: "n2" }, { src: "n2", tgt: "n3" }, { src: "n3", tgt: "n4" }, { src: "n3", tgt: "n7", err: true },
				{ src: "n4", tgt: "n5", cond: { expr: "TUTAR > 100 AND DOC.DOCTYPE = 'ZFI'" } }, { src: "n4", tgt: "n6" }, { src: "n7", tgt: "n6" }],
			vars: [{ name: "TUTAR", type: "N", init: "60" }]
		}));
	}

	QUnit.test("simulate: atama ve ifadeli koşul değerlendirilir, sistem adımı başarı varsayılır", function (assert) {
		var r = FlowGraph.simulate(sysGraph("stop"), { DOCTYPE: "ZFI" });
		assert.deepEqual(r.path, ["n1", "n2", "n3", "n4", "n5"]);
		assert.equal(r.vars.TUTAR, "120");
		r = FlowGraph.simulate(sysGraph("stop"), { DOCTYPE: "ZFI" }, { vars: { TUTAR: "10" } });
		assert.deepEqual(r.path, ["n1", "n2", "n3", "n4", "n6"], "başlangıç değeri verilir, koşul yanlış: Değilse kenarı");
	});

	QUnit.test("simulate: sistem adımı hatası onError'a göre hata kenarı ya da durma", function (assert) {
		var r = FlowGraph.simulate(sysGraph("branch"), {}, { sys: "err" });
		assert.deepEqual(r.path, ["n1", "n2", "n3", "n7", "n6"], "hata kenarı");
		r = FlowGraph.simulate(sysGraph("stop"), {}, { sys: "err" });
		assert.deepEqual(r.path, ["n1", "n2", "n3"]);
		assert.equal(r.failed, "n3");
		assert.notOk(r.done);
	});

	QUnit.test("simulateAsync: gerçek çağrının döndürdüğü değişkenler sonraki koşulda kullanılır", function (assert) {
		var aCalls = [];
		var fnCall = function (oStep, mVars) {
			aCalls.push({ id: oStep.id, vars: Object.assign({}, mVars) });
			return Promise.resolve({ ok: true, vars: { TUTAR: "500" } });
		};
		return FlowGraph.simulateAsync(sysGraph("stop"), { DOCTYPE: "ZFI" }, { vars: { TUTAR: "10" }, call: fnCall }).then(function (r) {
			assert.deepEqual(r.path, ["n1", "n2", "n3", "n4", "n5"], "dönen TUTAR 500: koşul doğru");
			assert.deepEqual(aCalls, [{ id: "n3", vars: { TUTAR: "20" } }], "çağrıya atama sonrası değerler gider");
			assert.equal(r.vars.TUTAR, "500");
			assert.deepEqual(r.sys, [{ id: "n3", ok: true, error: "" }]);
			assert.ok(r.done);
		});
	});

	QUnit.test("simulateAsync: çağrı hatası onError'a göre (branch, stop, wait); reddedilen çağrı hata sayılır", function (assert) {
		var fnErr = function () { return Promise.resolve({ ok: false, error: "RW 609", vars: {} }); };
		return Promise.all([
			FlowGraph.simulateAsync(sysGraph("branch"), {}, { call: fnErr }).then(function (r) {
				assert.deepEqual(r.path, ["n1", "n2", "n3", "n7", "n6"], "hata kenarı");
				assert.deepEqual(r.sys, [{ id: "n3", ok: false, error: "RW 609" }]);
			}),
			FlowGraph.simulateAsync(sysGraph("stop"), {}, { call: fnErr }).then(function (r) {
				assert.equal(r.failed, "n3");
				assert.notOk(r.wait);
				assert.equal(r.sysError, "RW 609");
			}),
			FlowGraph.simulateAsync(sysGraph("wait"), {}, { call: fnErr }).then(function (r) {
				assert.equal(r.failed, "n3");
				assert.ok(r.wait, "örnek yönetici kararını bekler");
			}),
			FlowGraph.simulateAsync(sysGraph("stop"), {}, { call: function () { return Promise.reject(new Error("HTTP 500")); } }).then(function (r) {
				assert.equal(r.failed, "n3");
				assert.equal(r.sysError, "HTTP 500");
			})
		]);
	});

	QUnit.test("simulateAsync: çağrı yoksa simulate ile aynı (sys ok/err)", function (assert) {
		return FlowGraph.simulateAsync(sysGraph("branch"), {}, { sys: "err" }).then(function (r) {
			assert.deepEqual(r.path, FlowGraph.simulate(sysGraph("branch"), {}, { sys: "err" }).path);
			assert.deepEqual(r.sys, [{ id: "n3", ok: false, error: "" }]);
		});
	});

	QUnit.test("simulate: atama hatası örneği durdurur", function (assert) {
		var g = sysGraph("stop");
		g.steps[1].settings = JSON.stringify({ lines: ["TUTAR = 1/0"] });
		var r = FlowGraph.simulate(g, {});
		assert.equal(r.failed, "n2");
		assert.equal(r.error.msgno, "181");
	});

	QUnit.test("evalCond: ifade doluysa basit koşul yok sayılır; hata yanlış", function (assert) {
		assert.ok(FlowGraph.evalCond({ field: "X", op: "EQ", low: "1", expr: "IDX.X = 2" }, { X: "2" }));
		assert.notOk(FlowGraph.evalCond({ field: "", expr: "1/0 = 1" }, {}), "hata yanlış");
		assert.notOk(FlowGraph.evalCond({ field: "", expr: "1 + 1" }, {}), "mantıksal değil: yanlış");
	});

	QUnit.test("condFields: ifadedeki belge ve indeks alanları da sorulur", function (assert) {
		assert.deepEqual(FlowGraph.condFields(sysGraph("stop")), ["DOCTYPE"]);
	});

	QUnit.test("condFields: koşul alanları (DECISION hariç) tekil", function (assert) {
		return graph("WF02-2").then(function (g) {
			assert.deepEqual(FlowGraph.condFields(g), ["OPENCHG"]);
		});
	});

	QUnit.test("settings: türün varsayılanları ve kayıtlı değerler", function (assert) {
		var o = FlowGraph.settings({ kind: "review", settings: "{\"mode\":\"suggest\",\"ext\":true}" });
		assert.equal(o.mode, "suggest");
		assert.strictEqual(o.ext, true);
		assert.equal(o.rounds, 3, "varsayılan");
		assert.strictEqual(FlowGraph.settings({ kind: "task", settings: "" }).subst, true);
		assert.deepEqual(FlowGraph.settings({ kind: "gateway", settings: "bozuk" }), {}, "bozuk JSON yok sayılır");
		assert.equal(FlowGraph.settings({ kind: "esign", settings: "" }).format, "pades");
	});

	QUnit.test("pickSettings: yalnız türün ayar anahtarları", function (assert) {
		assert.deepEqual(FlowGraph.pickSettings("task", { subst: false, mode: "track", collab: "co" }), { subst: false });
		assert.deepEqual(FlowGraph.pickSettings("gateway", { mode: "track" }), {});
	});
	function bare(sKind) {
		return { id: "s1", kind: sKind, name: "", sub: "", x: 0, y: 0, assign: "", role: "", user: "", rule: "", sla: 0, slaAct: "",
			decisions: "", form: "", settings: "" };
	}

	QUnit.test("hasAssignee: görev, paralel onay ve belge inceleme atanan ister (doğrulayıcı 084)", function (assert) {
		assert.deepEqual(Object.keys(FlowGraph.KINDS).filter(FlowGraph.hasAssignee), ["task", "parallel", "review"]);
	});

	QUnit.test("applyPanel: inceleme adımına atanan ve görev alanları yazılır", function (assert) {
		var o = bare("review");
		FlowGraph.applyPanel(o, { name: "İnceleme", sub: "hukuk", hasSla: true, sla: "3", assign: "role", role: "R1", user: "U1", rule: "any",
			slaAct: "d", form: "ro", decisions: ["R", "A"], set: { mode: "suggest", subst: true } });
		assert.equal(o.name, "İnceleme");
		assert.equal(o.sla, 3);
		assert.equal(o.assign, "role");
		assert.equal(o.role, "R1");
		assert.equal(o.user, "", "atama türü rol: kullanıcı boş");
		assert.equal(o.rule, "", "kural yalnız paralel onayda");
		assert.equal(o.decisions, "AR");
		assert.equal(JSON.parse(o.settings).mode, "suggest");
		assert.strictEqual(JSON.parse(o.settings).subst, undefined, "yalnız türün ayarları");
	});

	QUnit.test("applyPanel: atanan istemeyen türde atama alanlarına dokunulmaz", function (assert) {
		var o = bare("gateway");
		FlowGraph.applyPanel(o, { name: "Karar", sub: "", hasSla: false, sla: "9", assign: "role", role: "R1", decisions: ["A"], set: {} });
		assert.equal(o.name, "Karar");
		assert.equal(o.sla, 0, "SLA'sı olmayan türde SLA yazılmaz");
		assert.equal(o.assign, "");
		assert.equal(o.decisions, "");
		assert.equal(o.settings, "");
	});

	QUnit.test("pickFlow: adres akış vermezse açık akış korunur", function (assert) {
		assert.equal(FlowGraph.pickFlow("WF05", "WF02", ["WF01", "WF02", "WF05"]), "WF05", "adresteki akış");
		assert.equal(FlowGraph.pickFlow("", "WF02", ["WF01", "WF02"]), "WF02", "açık akış kalır");
		assert.equal(FlowGraph.pickFlow("YOK", "WF02", ["WF01", "WF02"]), "WF02", "bilinmeyen akış: açık olan");
		assert.equal(FlowGraph.pickFlow(undefined, "", ["WF01", "WF02"]), "WF01", "hiçbiri: ilk akış");
		assert.equal(FlowGraph.pickFlow("", "SILINDI", ["WF01"]), "WF01");
		assert.equal(FlowGraph.pickFlow("", "", []), "");
	});

	QUnit.test("userKey: seçili anahtar yoksa yazılan değer kullanıcı koduna ya da adına göre çözülür", function (assert) {
		var aUsers = [{ Uname: "31200", Name: "EL\u0130F BEKTA\u015eO\u011eLU" }, { Uname: "DH_TEST_A", Name: "Test A" }];
		assert.strictEqual(FlowGraph.userKey(aUsers, "DH_TEST_A", "31200"), "DH_TEST_A", "seçili anahtar önce gelir");
		assert.strictEqual(FlowGraph.userKey(aUsers, "", " 31200 "), "31200", "kodla yazılan");
		assert.strictEqual(FlowGraph.userKey(aUsers, "", "test a"), "DH_TEST_A", "adla yazılan (büyük-küçük harf fark etmez)");
		assert.strictEqual(FlowGraph.userKey(aUsers, "", "x_user"), "X_USER", "listede yoksa SAP kullanıcı kodu olarak büyük harf");
		assert.strictEqual(FlowGraph.userKey(aUsers, "", "  "), "", "boş");
		assert.strictEqual(FlowGraph.userKey(null, "", "31200"), "31200", "liste yüklenmemişse");
	});
	QUnit.module("SysPanel");

	var ROWS = [
		{ Param: "HEADER", Kind: "I", Type: "BAPIACHE09", Optional: false, Fields: "[\"COMP_CODE\"]" },
		{ Param: "OPT", Kind: "I", Type: "", Optional: true, Fields: "[]" },
		{ Param: "KEY", Kind: "E", Type: "C", Optional: true, Fields: "[]" },
		{ Param: "ITEMS", Kind: "T", Type: "BAPIACGL09", Optional: true, Fields: "[\"GL_ACCOUNT\"]" },
		{ Param: "SUM", Kind: "O", Type: "N", Optional: true, Fields: "bozuk" }
	];

	QUnit.test("params: girdi I/C/T, çıktı E/C/T/O; alanlar JSON'dan", function (assert) {
		var p = SysPanel.params(ROWS);
		assert.deepEqual(p["in"].map(function (x) { return x.key; }), ["HEADER", "OPT", "ITEMS"]);
		assert.deepEqual(p.out.map(function (x) { return x.key; }), ["KEY", "ITEMS", "SUM"]);
		assert.deepEqual(p["in"][0].fields, [{ key: "COMP_CODE" }]);
		assert.deepEqual(p.out[2].fields, [], "bozuk JSON");
		assert.equal(p["in"][0].text, "HEADER · I · BAPIACHE09 *", "zorunlu işaretli");
	});

	QUnit.test("missing: eşlenmemiş zorunlu girdiler (186)", function (assert) {
		assert.deepEqual(SysPanel.missing(ROWS, []), ["HEADER"]);
		assert.deepEqual(SysPanel.missing(ROWS, [{ param: "header", field: "COMP_CODE" }]), []);
	});

	QUnit.test("toPanel → applyPanel gidiş-dönüş", function (assert) {
		var oSet = { func: "BAPI_X", "in": [{ param: "HEADER", field: "COMP_CODE", expr: "'1000'" }], out: [{ param: "ITEMS", count: true, "var": "N" }] };
		var oPanel = SysPanel.toPanel("sap", oSet, SysPanel.params(ROWS));
		assert.deepEqual(oPanel["in"][0].fields, [{ key: "COMP_CODE" }]);
		assert.strictEqual(oPanel.out[0].count, true);
		var o = { id: "s1", kind: "sap", settings: "" };
		FlowGraph.applyPanel(o, { name: "x", set: oPanel });
		var j = JSON.parse(o.settings);
		assert.deepEqual(j["in"], oSet["in"]);
		assert.deepEqual(j.out, oSet.out);
		assert.deepEqual(SysPanel.toPanel("assign", { lines: ["A = 1"] }).lines, [{ text: "A = 1" }]);
	});

	QUnit.test("startValues: başlangıç değeri değişince pencere yenilenir, değişmezse girilen değer kalır", function (assert) {
		var aFirst = FlowGraph.startValues([{ name: "D", type: "D", init: "21.12.2026" }], []);
		assert.deepEqual(aFirst, [{ name: "D", value: "21.12.2026", init: "21.12.2026" }]);
		aFirst[0].value = "20260101";
		assert.equal(FlowGraph.startValues([{ name: "D", type: "D", init: "21.12.2026" }], aFirst)[0].value, "20260101");
		assert.equal(FlowGraph.startValues([{ name: "D", type: "D", init: "20261223" }], aFirst)[0].value, "20261223");
		assert.deepEqual(FlowGraph.startValues([{ name: "E" }], undefined), [{ name: "E", value: "", init: "" }]);
	});
});
