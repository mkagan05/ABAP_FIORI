sap.ui.define(["zdh/upload/model/UploadFlow"], function (UploadFlow) {
	"use strict";

	function deps(aHits, oDecision) {
		var o = {
			created: [],
			asked: 0,
			service: {
				checkDuplicate: function (sType, sSha, sJson) {
					o.dupArgs = [sType, sSha, sJson];
					return Promise.resolve(aHits);
				},
				createDocument: function (oPayload) {
					o.created.push(oPayload);
					return Promise.resolve({ DocId: "D1" });
				}
			},
			askDuplicate: function (aH, sName) {
				o.asked++;
				o.askedWith = [aH, sName];
				return Promise.resolve(oDecision);
			}
		};
		return o;
	}

	var oForm = {
		docType: "INVOICE",
		title: "",
		orgId: "00000000-0000-0000-0000-0000000000a1",
		folderId: "00000000-0000-0000-0000-0000000000f1",
		index: [{ Fieldname: "VENDOR", ValueC: "V100" }],
		dupJson: '[{"field":"VENDOR","value":"V100"}]'
	};
	var oFile = { name: "fatura-001.pdf", type: "application/pdf", file: new Blob(["abc"]) };

	QUnit.module("UploadFlow");

	QUnit.test("mükerrer yoksa createWithFile eyleminin düz gövdesi kurulur (derin oluşturma yok)", function (assert) {
		var d = deps([], null);
		return UploadFlow.uploadOne(oFile, oForm, d).then(function (oOut) {
			assert.deepEqual(oOut, { docId: "D1" });
			assert.strictEqual(d.asked, 0, "soru yok");
			assert.deepEqual(d.dupArgs, ["INVOICE", "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", oForm.dupJson]);
			assert.deepEqual(d.created[0], {
				Doctype: "INVOICE",
				Title: "fatura-001",
				OrgId: oForm.orgId,
				ConfLevel: "0",
				Status: "",
				FileName: "fatura-001.pdf",
				Mime: "application/pdf",
				Content: "YWJj",
				DupReason: "",
				IndexJson: '[{"field":"VENDOR","value":"V100"}]',
				FolderId: oForm.folderId,
				BoType: "",
				BoKey: ""
			});
			assert.notOk(Object.keys(d.created[0]).some(function (k) { return k.charAt(0) === "_"; }),
				"iç içe (derin) alan yok: RAP 7.57 derin oluşturmayı desteklemez");
		});
	});

	QUnit.test("dosya adından gelen başlık 120 karakterde kesilir (Title char 120)", function (assert) {
		var d = deps([], null), sLong = new Array(131).join("x");
		return UploadFlow.uploadOne({ name: sLong + ".pdf", type: "application/pdf", file: new Blob(["abc"]) }, oForm, d).then(function () {
			assert.strictEqual(d.created[0].Title.length, 120);
			assert.strictEqual(d.created[0].FileName, sLong + ".pdf", "dosya adı kesilmez");
		});
	});

	QUnit.test("duplicate with reason uploads and stores the reason", function (assert) {
		var aHits = [{ Kind: "H", Visible: true, DocId: "X", Title: "T" }];
		var d = deps(aHits, { proceed: true, reason: "ikinci nüsha" });
		var oNoFolder = Object.assign({}, oForm, { folderId: "", orgId: "", title: "Özel başlık" });
		return UploadFlow.uploadOne(oFile, oNoFolder, d).then(function () {
			assert.deepEqual(d.askedWith, [aHits, "fatura-001.pdf"]);
			assert.strictEqual(d.created[0].DupReason, "ikinci nüsha");
			assert.strictEqual(d.created[0].Title, "Özel başlık");
			assert.notOk("FolderId" in d.created[0], "klasör boşsa gönderilmez (boş GUID 400 verir)");
			assert.notOk("OrgId" in d.created[0], "birim boşsa gönderilmez");
		});
	});

	QUnit.test("indeks değeri yoksa IndexJson boş dizi metnidir", function (assert) {
		var d = deps([], null);
		return UploadFlow.uploadOne(oFile, Object.assign({}, oForm, { index: [] }), d).then(function () {
			assert.strictEqual(d.created[0].IndexJson, "[]");
		});
	});

	QUnit.test("duplicate cancelled skips the file", function (assert) {
		var d = deps([{ Kind: "K", Visible: false, DocId: "", Title: "" }], { proceed: false, reason: "" });
		return UploadFlow.uploadOne(oFile, oForm, d).then(function (oOut) {
			assert.deepEqual(oOut, { skipped: true });
			assert.strictEqual(d.created.length, 0, "oluşturma yok");
		});
	});

	QUnit.test("missing mime falls back to octet-stream", function (assert) {
		var d = deps([], null);
		return UploadFlow.uploadOne({ name: "plan.dwg", type: "", file: new Blob(["abc"]) }, oForm, d).then(function () {
			assert.strictEqual(d.created[0].Mime, "application/octet-stream");
			assert.strictEqual(d.created[0].Title, "plan");
		});
	});

	QUnit.test("taslak Status D gönderir, gizlilik gönderilir", function (assert) {
		var d = deps([], null);
		return UploadFlow.uploadOne(oFile, Object.assign({}, oForm, { draft: true, confLevel: 3 }), d).then(function () {
			assert.strictEqual(d.created[0].Status, "D");
			assert.strictEqual(d.created[0].ConfLevel, "3", "NUMC alan OData'da Edm.String: sayı değil metin gider");
		});
	});

	QUnit.test("arşivle: Status boş gider (sunucu varsayılanı A; Gateway V4 tüm parametreleri ister)", function (assert) {
		var d = deps([], null);
		return UploadFlow.uploadOne(oFile, Object.assign({}, oForm, { draft: false, confLevel: 1 }), d).then(function () {
			assert.strictEqual(d.created[0].Status, "");
			assert.strictEqual(d.created[0].ConfLevel, "1");
		});
	});

	QUnit.test("nesne anahtarı BoType/BoKey olur", function (assert) {
		var d = deps([], null);
		return UploadFlow.uploadOne(oFile, Object.assign({}, oForm, { sapObj: "BKPF", objKey: " 2000 5100014756 2026 " }), d)
			.then(function () {
				assert.strictEqual(d.created[0].BoType, "BKPF");
				assert.strictEqual(d.created[0].BoKey, "2000 5100014756 2026");
				return UploadFlow.uploadOne(oFile, Object.assign({}, oForm, { sapObj: "BKPF", objKey: " " }), d);
			}).then(function () {
				assert.strictEqual(d.created[1].BoType, "", "boş anahtar boş metin gider (zorunlu parametre)");
				assert.strictEqual(d.created[1].BoKey, "");
			});
	});
	QUnit.test("cleared: başarılı yüklemeden sonra belgeye özgü alanlar boşalır, tür ve yer kalır", function (assert) {
		var o = UploadFlow.cleared({ docType: "ZEV_IN", orgId: "O1", folderId: "F1", conf: "2", title: "SOZLESME23",
			values: { EVRAKNO: "974" }, objKey: "4711", files: 1, results: [{ status: "ok" }] });
		assert.deepEqual(o, { title: "", values: {}, objKey: "", files: 0 }, "yalnız belgeye özgü alanlar");
	});
	QUnit.test("flowToStart: türün güncel akışı; otomatik başlatmada, taslakta ya da kutu kapalıyken boş", function (assert) {
		assert.equal(UploadFlow.flowToStart({ WfId: "TEST02", WfStart: "M" }, true, false), "TEST02");
		assert.equal(UploadFlow.flowToStart({ WfId: "TEST02", WfStart: "A" }, true, false), "", "sunucu kendisi başlatır");
		assert.equal(UploadFlow.flowToStart({ WfId: "TEST02", WfStart: "M" }, true, true), "", "taslak");
		assert.equal(UploadFlow.flowToStart({ WfId: "TEST02", WfStart: "M" }, false, false), "", "kutu kapalı");
		assert.equal(UploadFlow.flowToStart({}, true, false), "", "akış yok");
	});
});
