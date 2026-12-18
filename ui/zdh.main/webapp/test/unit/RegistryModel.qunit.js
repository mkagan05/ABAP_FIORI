/* global QUnit */
sap.ui.define(["zdh/main/screens/registry/RegistryModel"], function (RegistryModel) {
	"use strict";

	function T(sKey, aArgs) {
		return sKey + (aArgs && aArgs.length ? "(" + aArgs.join("|") + ")" : "");
	}
	function D(s) {
		return s ? "d:" + String(s).slice(0, 10) : "";
	}
	function reg(o) {
		return Object.assign({ RegId: "R", RegNo: "", Dir: "I", RegDate: "2026-12-03", Party: "P", Subject: "S", Rtype: "RY",
			Channel: "K", OrgPath: "Enerji / Hukuk", RespName: "Zeynep Koç", DueDate: "2026-12-10", Status: "H",
			StatusShown: "H", ConfLevel: "1" }, o);
	}
	var REGS = [
		reg({ RegId: "1", RegNo: "GLN-2026-004529", RegDate: "2026-12-02" }),
		reg({ RegId: "2", RegNo: "GDN-2026-004528", Dir: "O", RegDate: "2026-12-02", Status: "S", StatusShown: "S", DueDate: null }),
		reg({ RegId: "3", RegNo: "GLN-2026-004530", RegDate: "2026-12-03", ConfLevel: "2" }),
		reg({ RegId: "4", RegNo: "GLN-2026-004525", RegDate: "2026-12-01", StatusShown: "X", IsOverdue: true }),
		reg({ RegId: "5", RegNo: "GLN-2026-004531", RegDate: "2026-12-02" })
	];

	QUnit.module("RegistryModel");

	QUnit.test("rows: sekme süzgeci ve sıra (tarih, sonra numara azalan)", function (assert) {
		assert.deepEqual(RegistryModel.rows(REGS, "in", T).map(function (r) { return r.id; }), ["3", "5", "1", "4"]);
		assert.deepEqual(RegistryModel.rows(REGS, "out", T).map(function (r) { return r.id; }), ["2"]);
		assert.deepEqual(RegistryModel.rows(REGS, "all", T).map(function (r) { return r.id; }), ["3", "5", "1", "2", "4"]);
		var o = RegistryModel.rows(REGS, "in", T)[0];
		assert.equal(o.no, "GLN-2026-004530");
		assert.equal(o.typeText, "rgTypeRY");
		assert.equal(o.chText, "rgChK");
		assert.equal(o.orgPath, "Enerji / Hukuk");
		assert.equal(o.statusText, "rgStH");
		assert.equal(o.state, "info");
		assert.equal(o.confPill, "conf2", "Gizli ve üstü mor hap");
		assert.equal(RegistryModel.rows(REGS, "in", T)[1].confPill, "", "Kuruma özel hapsız");
		assert.equal(RegistryModel.rows(REGS, "out", T)[0].due, "—", "gidende cevap süresi yok");
	});

	QUnit.test("rows: süresi geçmiş satır bad, taslak numarasız", function (assert) {
		var a = RegistryModel.rows(REGS.concat([reg({ RegId: "6", RegNo: "", RegDate: null, Status: "D", StatusShown: "D" })]), "in", T);
		assert.equal(a.filter(function (r) { return r.id === "4"; })[0].state, "bad");
		assert.equal(a.filter(function (r) { return r.id === "4"; })[0].statusText, "rgStX");
		var oDraft = a.filter(function (r) { return r.id === "6"; })[0];
		assert.equal(oDraft.no, "rgDraftNo");
		assert.equal(a[0].id, "6", "taslak en üstte");
	});

	QUnit.test("statusState", function (assert) {
		assert.deepEqual(["H", "W", "A", "C", "X", "P", "S", "D", "?"].map(RegistryModel.statusState),
			["info", "warn", "good", "neutral", "bad", "warn", "good", "neutral", "neutral"]);
	});

	var LOG = [
		{ LogNo: 1, Event: "R", UserName: "Jasur Ergashev", OrgPath: "Evrak birimi", Ts: "2026-12-03T09:10:00Z" },
		{ LogNo: 2, Event: "H", UserName: "Zeynep Koç", OrgPath: "Enerji / Hukuk", RespName: "Zeynep Koç", Ts: "2026-12-03T09:40:00Z" }
	];
	function states(a) {
		return a.map(function (s) { return s.state; });
	}

	QUnit.test("timeline: havale edilmiş gelen evrak", function (assert) {
		var a = RegistryModel.timeline(reg({}), LOG, T, D);
		assert.equal(a.length, 5);
		assert.deepEqual(states(a), ["done", "done", "current", "todo", "todo"]);
		assert.equal(a[0].sub, "Jasur Ergashev · Evrak birimi · d:2026-12-03");
		assert.equal(a[1].sub, "Enerji / Hukuk · Zeynep Koç");
		assert.equal(a[2].sub, "rgTlDue(d:2026-12-10)");
	});

	QUnit.test("timeline: cevaplandı ve kapatıldı", function (assert) {
		var aLog = LOG.concat([{ LogNo: 3, Event: "A", Note: "GDN-2026-004522", Ts: "2026-12-04T16:30:00Z" }]);
		var a = RegistryModel.timeline(reg({ Status: "A", StatusShown: "A" }), aLog, T, D);
		assert.deepEqual(states(a), ["done", "done", "done", "done", "todo"]);
		assert.equal(a[3].sub, "GDN-2026-004522");
		assert.deepEqual(states(RegistryModel.timeline(reg({ Status: "C", StatusShown: "C" }), aLog, T, D)),
			["done", "done", "done", "done", "done"]);
		assert.equal(RegistryModel.timeline(reg({ DueDate: null }), LOG, T, D)[2].sub, "rgTlDue(—)");
	});

	QUnit.test("timeline: taslak ve giden evrak", function (assert) {
		assert.deepEqual(states(RegistryModel.timeline(reg({ Status: "D", StatusShown: "D" }), [], T, D)),
			["current", "todo", "todo", "todo", "todo"]);
		var aOut = RegistryModel.timeline(reg({ Dir: "O", Status: "P", StatusShown: "P" }), [], T, D);
		assert.deepEqual(aOut.map(function (s) { return s.title; }), ["rgTlDraft", "rgTlApproval", "rgTlSent"]);
		assert.deepEqual(states(aOut), ["done", "current", "todo"]);
		assert.deepEqual(states(RegistryModel.timeline(reg({ Dir: "O", Status: "S", StatusShown: "S" }), [], T, D)),
			["done", "done", "done"]);
		assert.deepEqual(states(RegistryModel.timeline(reg({ Dir: "O", Status: "D", StatusShown: "D" }), [], T, D)),
			["current", "todo", "todo"]);
	});

	QUnit.test("kpis: dört kart ve notları", function (assert) {
		var a = RegistryModel.kpis({ TodayIn: 18, YesterdayIn: 23, Waiting: 42, DueThisWeek: 11, Overdue: 6,
			OldestOverdueDays: 9, MonthOut: 214, PendingOut: 9 }, T);
		assert.deepEqual(a.map(function (k) { return k.label; }), ["rgKpiToday", "rgKpiWaiting", "rgKpiOverdue", "rgKpiMonthOut"]);
		assert.deepEqual(a.map(function (k) { return k.value; }), ["18", "42", "6", "214"]);
		assert.deepEqual(a.map(function (k) { return k.note; }),
			["rgKpiYesterday(23)", "rgKpiDueWeek(11)", "rgKpiOldest(9)", "rgKpiPending(9)"]);
		assert.deepEqual(a.map(function (k) { return k.state; }), ["neutral", "warn", "bad", "neutral"]);
		assert.deepEqual(RegistryModel.kpis(null, T).map(function (k) { return k.value; }), ["", "", "", ""]);
	});

	QUnit.test("dueOptions ve formDefaults", function (assert) {
		assert.deepEqual(RegistryModel.dueOptions(T).map(function (o) { return o.key; }), ["", "W3", "W10", "D30"]);
		var oIn = RegistryModel.formDefaults("I", new Date("2026-12-09T10:00:00Z"));
		assert.equal(oIn.Rtype, "RY");
		assert.equal(oIn.Channel, "K");
		assert.equal(oIn.DueRule, "W10");
		assert.equal(oIn.ConfLevel, "1", "Kuruma özel");
		assert.equal(oIn.previewNo, "GLN-2026-……");
		assert.strictEqual(oIn.printLabel, true);
		var oOut = RegistryModel.formDefaults("O", new Date("2026-12-09T10:00:00Z"));
		assert.equal(oOut.Dir, "O");
		assert.equal(oOut.DueRule, "");
		assert.equal(oOut.previewNo, "GDN-2026-……");
	});

	QUnit.test("LIST_PATH: en yeni kayıtlar önce, 1000 sınırı", function (assert) {
		assert.equal(RegistryModel.LIST_PATH, "Registry?$orderby=CreatedAt%20desc&$top=1000");
	});

	QUnit.test("withEntry: listede olmayan bildirim kaydı eklenir, olan yinelenmez", function (assert) {
		var a = [reg({ RegId: "a" }), reg({ RegId: "b" })];
		assert.deepEqual(RegistryModel.withEntry(a, reg({ RegId: "c" })).map(function (r) { return r.RegId; }), ["a", "b", "c"]);
		assert.deepEqual(RegistryModel.withEntry(a, reg({ RegId: "b" })).map(function (r) { return r.RegId; }), ["a", "b"]);
		assert.strictEqual(RegistryModel.withEntry(a, null), a);
	});

	QUnit.test("docPayload: createWithFile gövdesi (düz); gizlilik metin, indeks JSON, boş birim gönderilmez", function (assert) {
		var oFile = { name: "yazi.pdf", type: "" };
		var oIn = RegistryModel.docPayload({ Dir: "I", Party: "ABC A.\u015e.", ExtNo: "", Subject: "Teklif", Rtype: "RY", OrgId: "o1",
			ConfLevel: "2" }, oFile, "QUJD");
		assert.deepEqual(oIn, {
			Doctype: "ZEV_IN", Title: "Teklif", OrgId: "o1", ConfLevel: "2", Status: "", FileName: "yazi.pdf",
			Mime: "application/octet-stream", Content: "QUJD", DupReason: "",
			IndexJson: JSON.stringify([{ field: "SENDER", value: "ABC A.\u015e." }, { field: "SUBJ", value: "Teklif" },
				{ field: "RTYPE", value: "RY" }]),
			BoType: "", BoKey: ""
		}, "iç içe (derin) alan yok: RAP 7.57 derin oluşturmayı desteklemez");
		var oOut = RegistryModel.docPayload({ Dir: "O", Party: "XYZ", Subject: "", RefNo: "A-1", OrgId: "o2", ConfLevel: 3 },
			{ name: "c.docx", type: "application/x" }, "QQ==", "ikinci nüsha");
		assert.strictEqual(oOut.Doctype, "ZEV_OUT");
		assert.strictEqual(oOut.Title, "c.docx", "konu boşsa dosya adı");
		assert.strictEqual(oOut.ConfLevel, "3");
		assert.strictEqual(oOut.DupReason, "ikinci nüsha");
		assert.strictEqual(oOut.IndexJson, JSON.stringify([{ field: "RCPT", value: "XYZ" }, { field: "REFNO", value: "A-1" }]));
		var oEmpty = RegistryModel.docPayload({ Dir: "I", OrgId: "", ConfLevel: "" }, oFile, "");
		assert.strictEqual(oEmpty.ConfLevel, "0");
		assert.notOk("OrgId" in oEmpty, "boş GUID gönderilmez (400 verir)");
		assert.strictEqual(oEmpty.IndexJson, "[]");
	});

	QUnit.test("postWithReason: 033'te gerekçe sorulur ve bir kez daha denenir; vazgeçilirse ilk hata kalır", function (assert) {
		var aCalls = [];
		var oDup = Object.assign(new Error("Mükerrer için gerekçe gerekli"), { code: "ZDH/033" });
		function post(sReason) {
			aCalls.push(sReason);
			return sReason ? Promise.resolve({ DocId: "D1" }) : Promise.reject(oDup);
		}
		return RegistryModel.postWithReason(post, function () { return Promise.resolve("yeniden tarandı"); }).then(function (oDoc) {
			assert.deepEqual(oDoc, { DocId: "D1" });
			assert.deepEqual(aCalls, ["", "yeniden tarandı"]);
			aCalls = [];
			return RegistryModel.postWithReason(post, function () { return Promise.resolve(null); });
		}).then(function () {
			assert.ok(false, "reddedilmeliydi");
		}, function (oError) {
			assert.strictEqual(oError, oDup, "vazgeçilince sunucunun iletisi gösterilir");
			assert.deepEqual(aCalls, [""], "ikinci deneme yok");
			var oOther = Object.assign(new Error("x"), { code: "ZDH/012" });
			var iAsked = 0;
			return RegistryModel.postWithReason(function () { return Promise.reject(oOther); }, function () {
				iAsked++;
				return Promise.resolve("r");
			}).then(function () {
				assert.ok(false, "reddedilmeliydi");
			}, function (oError2) {
				assert.strictEqual(oError2, oOther);
				assert.strictEqual(iAsked, 0, "başka hatada soru yok");
			});
		});
	});
});
