/* global QUnit */
sap.ui.define(["zdh/main/screens/review/ReviewModel"], function (ReviewModel) {
	"use strict";

	var WF02 = { steps: [
		{ id: "s1", kind: "start", name: "Sözleşme taslağı yüklendi" },
		{ id: "s2", kind: "review", name: "Hukuk incelemesi" },
		{ id: "s3", kind: "review", name: "Karşı taraf görüşü" },
		{ id: "s4", kind: "gateway", name: "Açık değişiklik var mı?" },
		{ id: "s5", kind: "parallel", name: "Hukuk müdürü + finans onayı" },
		{ id: "s6", kind: "esign", name: "E-imza" },
		{ id: "s7", kind: "final", name: "Nihai sürüm" },
		{ id: "s8", kind: "end", name: "Kabinete dosyalandı" }
	], edges: [] };
	var CH = [
		{ ChangeId: "c1", Kind: "D", Author: "Zeynep Koç", ChangedAt: "2026-12-03T09:00:00Z", Text: "30 (otuz)", Para: 2 },
		{ ChangeId: "c2", Kind: "I", Author: "Zeynep Koç", ChangedAt: "2026-12-03T09:01:00Z", Text: "45 (kırk beş)", Para: 2 },
		{ ChangeId: "c3", Kind: "I", Author: "Buxoro Invest (dış)", ChangedAt: "2026-12-02T14:00:00Z", Text: " Gecikme cezası aşamaz.", Para: 3 },
		{ ChangeId: "c6", Kind: "I", Author: "Murat Aydın", ChangedAt: "2026-12-03T10:30:00Z", Text: " Kişisel veriler.", Para: 5, State: "A" },
		{ ChangeId: "c7", Kind: "D", Author: "Bekzod Tursunov", ChangedAt: "2026-12-03T11:00:00Z", Text: "eski", Para: 5, State: "R" }
	];
	function text(sKey, aArgs) {
		return sKey + (aArgs ? "(" + aArgs.join(",") + ")" : "");
	}
	function date(s) {
		return s.slice(0, 10);
	}

	QUnit.module("ReviewModel");

	QUnit.test("steps: WF02 için başlangıç/bitiş hariç 6 adım; güncel ve geçmiş", function (assert) {
		var a = ReviewModel.steps(WF02, [], "s2");
		assert.deepEqual(a.map(function (o) { return o.label; }), ["Hukuk incelemesi", "Karşı taraf görüşü", "Açık değişiklik var mı?",
			"Hukuk müdürü + finans onayı", "E-imza", "Nihai sürüm"]);
		assert.deepEqual(a.map(function (o) { return o.state; }), ["current", "todo", "todo", "todo", "todo", "todo"]);
		assert.deepEqual(a.map(function (o) { return o.no; }), [1, 2, 3, 4, 5, 6]);
		assert.deepEqual(ReviewModel.steps(WF02, [], "s5").map(function (o) { return o.state; }),
			["done", "done", "done", "current", "todo", "todo"]);
		assert.deepEqual(ReviewModel.steps(WF02, [{ StepId: "s1" }, { StepId: "s3" }], "").map(function (o) { return o.state; }),
			["done", "current", "todo", "todo", "todo", "todo"], "güncel adım verilmezse günlükteki son adım");
		assert.deepEqual(ReviewModel.steps(null, [], "s2"), []);
	});

	QUnit.test("changes: tür, yazar rengi sırası (döngü), bekleyen ve karar durumu", function (assert) {
		var a = ReviewModel.changes(CH, text, date);
		assert.deepEqual(a[0], { id: "c1", kind: "del", kindText: "rvDel", author: "Zeynep Koç", color: "#5D36FF", colorIdx: 0,
			text: "30 (otuz)", meta: "2026-12-03", para: 2, pending: true, stateText: "", state: "None" });
		assert.strictEqual(a[1].kindText, "rvIns");
		assert.deepEqual(a.map(function (o) { return o.color; }), ["#5D36FF", "#5D36FF", "#00A3A3", "#E9730C", "#5D36FF"]);
		assert.deepEqual([a[3].pending, a[3].stateText, a[3].state], [false, "rvAccepted", "Success"]);
		assert.deepEqual([a[4].pending, a[4].stateText, a[4].state], [false, "rvRejected", "Error"]);
		assert.strictEqual(ReviewModel.pending(a), 3);
	});

	QUnit.test("versions: Taslak, Ara sürüm, Düzenleniyor; bekleyen nihai satırı", function (assert) {
		var aRows = [
			{ VerNo: 2, VerLabel: "v0.2", IsInterim: true, IsLocked: false, IsCurrent: false, Note: "Tur 1", UploadedByName: "Zeynep Koç",
				UploadedAt: "2026-12-01T16:40:00Z" },
			{ VerNo: 1, VerLabel: "v0.1", IsInterim: true, IsLocked: false, IsCurrent: false, Note: "İlk taslak", UploadedByName: "Bekzod",
				UploadedAt: "2026-12-01T10:12:00Z" },
			{ VerNo: 3, VerLabel: "v0.3", IsInterim: true, IsLocked: false, IsCurrent: true, Note: "Çalışma", UploadedByName: "Zeynep Koç",
				UploadedAt: "2026-12-03T09:20:00Z" }
		];
		var a = ReviewModel.versions(aRows, true, text, date);
		assert.deepEqual(a.map(function (o) { return o.label; }), ["v0.1", "v0.2", "v0.3", "v1.0"]);
		assert.deepEqual(a.map(function (o) { return o.stateText; }), ["rvVerDraft", "rvVerInterim", "rvVerEditing", "rvVerFinalPending"]);
		assert.deepEqual([a[3].author, a[3].note, a[3].at], ["—", "rvVerFinalNote", "—"]);
		assert.strictEqual(ReviewModel.versions(aRows, false, text, date)[2].stateText, "rvVerInterim");
		var aFinal = ReviewModel.versions([{ VerNo: 4, VerLabel: "v1.0", IsInterim: false, IsLocked: true, IsCurrent: true }], false, text, date);
		assert.deepEqual(aFinal.map(function (o) { return o.stateText; }), ["rvVerFinal"], "nihai varsa bekleyen satır yok");
		assert.strictEqual(ReviewModel.versions([{ VerNo: 3, VerLabel: "", IsInterim: false }], false, text, date)[0].label, "v3");
	});

	QUnit.test("docHtml: bekleyen ekleme yazar renginde altı çizili, silme üstü çizili eklemenin önünde; kapalıyken düz", function (assert) {
		var aParas = [{ ParaNo: 2, Text: "Madde 4 · Ödeme\nAlıcı 45 (kırk beş) gün içinde <öder>." }];
		var aChg = ReviewModel.changes(CH, text, date);
		var a = ReviewModel.docHtml(aParas, aChg, true);
		assert.strictEqual(a[0].title, "Madde 4 · Ödeme");
		assert.strictEqual(a[0].html, "Alıcı <span class=\"zdhRvDel\">30 (otuz)</span><span class=\"zdhRvIns zdhRvA0\">45 (kırk beş)</span>" +
			" gün içinde &lt;öder&gt;.");
		assert.strictEqual(ReviewModel.docHtml(aParas, aChg, false)[0].html, "Alıcı 45 (kırk beş) gün içinde &lt;öder&gt;.");
		var aOnlyDel = ReviewModel.docHtml([{ ParaNo: 9, Text: "Başlık\nMetin" }],
			[{ id: "x", kind: "del", text: "eski", para: 9, pending: true, colorIdx: 1 }], true);
		assert.strictEqual(aOnlyDel[0].html, "Metin<span class=\"zdhRvDel\">eski</span>", "yalnız silme sona eklenir");
	});

	QUnit.test("diffHtml: eklenen yeşil, silinen kırmızı", function (assert) {
		assert.strictEqual(ReviewModel.diffHtml([{ t: "=", s: "Ödeme" }, { t: "-", s: "30 (otuz)" }, { t: "+", s: "45 (kırk beş)" },
			{ t: "=", s: "gün <b>" }]),
		"Ödeme <span class=\"zdhDiffDel\">30 (otuz)</span> <span class=\"zdhDiffIns\">45 (kırk beş)</span> gün &lt;b&gt;");
	});

	QUnit.test("missingTexts: karşılaştırma için henüz okunmamış sürümler (yinelenmeden, sayı olarak)", function (assert) {
		// Sunucu DocText'te tek sürüm döndürür: açılışta yalnız geçerli sürüm okunmuştur.
		assert.deepEqual(ReviewModel.missingTexts({ 4: [{ ParaNo: 1 }] }, ["3", "4"]), [3]);
		assert.deepEqual(ReviewModel.missingTexts({}, ["3", "3"]), [3], "aynı sürüm bir kez");
		assert.deepEqual(ReviewModel.missingTexts({ 3: [], 4: [{ ParaNo: 1 }] }, ["3", "4", ""]), [], "boş okunan sürüm yeniden okunmaz");
		assert.deepEqual(ReviewModel.missingTexts(null, ["2"]), [2]);
	});

	QUnit.test("finalRules: beş kural", function (assert) {
		assert.deepEqual(ReviewModel.finalRules(text), ["rvRule1", "rvRule2", "rvRule3", "rvRule4", "rvRule5"]);
	});
});
