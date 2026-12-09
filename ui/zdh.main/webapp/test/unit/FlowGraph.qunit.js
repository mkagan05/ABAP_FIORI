/* global QUnit */
sap.ui.define(["zdh/main/screens/designer/FlowGraph"], function (FlowGraph) {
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

	QUnit.test("KINDS: 12 tür, şekil ve etiket anahtarı", function (assert) {
		var a = Object.keys(FlowGraph.KINDS);
		assert.deepEqual(a, ["start", "end", "task", "parallel", "gateway", "review", "final", "esign", "sap", "mail", "timer", "sub"]);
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
		assert.deepEqual(g.edges[0].cond, { field: "", op: "", low: "", high: "" });
		assert.strictEqual(g.edges[0].ret, false);
		var g2 = FlowGraph.fromJson(FlowGraph.toJson(g));
		assert.deepEqual(g2, g, "aynı");
		assert.deepEqual(FlowGraph.fromJson(""), { steps: [], edges: [] }, "boş");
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
});
