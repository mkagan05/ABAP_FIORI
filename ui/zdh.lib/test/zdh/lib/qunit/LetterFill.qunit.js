/* global QUnit */
sap.ui.define(["zdh/lib/LetterFill", "sap/ui/thirdparty/jszip"], function (LetterFill, JSZip) {
	"use strict";

	var W = "xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\"";
	function doc(sBody) {
		return "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?><w:document " + W + "><w:body>" + sBody +
			"</w:body></w:document>";
	}
	function para(aRuns) {
		return "<w:p><w:pPr><w:jc w:val=\"left\"/></w:pPr>" + aRuns.map(function (s) {
			return "<w:r><w:rPr><w:b/></w:rPr><w:t>" + s + "</w:t></w:r>";
		}).join("") + "</w:p>";
	}
	/** Paragraflardaki görünen metin (w:t birleşimi), paragraf başına bir satır. */
	function text(sXml) {
		var oDoc = new DOMParser().parseFromString(sXml, "application/xml");
		if (oDoc.getElementsByTagName("parsererror").length) {
			return "XML GEÇERSİZ";
		}
		var aP = oDoc.getElementsByTagNameNS("http://schemas.openxmlformats.org/wordprocessingml/2006/main", "p");
		return Array.prototype.map.call(aP, function (p) {
			return Array.prototype.map.call(p.getElementsByTagNameNS("http://schemas.openxmlformats.org/wordprocessingml/2006/main", "t"),
				function (t) { return t.textContent; }).join("");
		}).join("\n");
	}

	QUnit.module("LetterFill");

	QUnit.test("tek parça yer tutucu", function (assert) {
		var s = LetterFill.fillXml(doc(para(["Sayı: {{EvrakNo}}"])), { EvrakNo: "GDN-2026-000001" });
		assert.equal(text(s), "Sayı: GDN-2026-000001");
	});

	QUnit.test("bölünmüş yer tutucu", function (assert) {
		var s = LetterFill.fillXml(doc(para(["Sayı: {{Evrak", "No}}", " tarih"])), { EvrakNo: "GDN-2026-000001" });
		assert.equal(text(s), "Sayı: GDN-2026-000001 tarih");
		assert.ok(s.indexOf("<w:pPr><w:jc w:val=\"left\"/></w:pPr>") >= 0, "paragraf biçimi kalır");
		assert.ok(s.indexOf("<w:rPr><w:b/></w:rPr>") >= 0, "ilk parçanın biçimi kalır");
	});

	QUnit.test("iki yer tutucu bir paragrafta", function (assert) {
		var s = LetterFill.fillXml(doc(para(["{{Alici}} / {{Konu}}"]) + para(["Değişmez satır"])),
			{ Alici: "Navoi Metall", Konu: "Sözleşme" });
		assert.equal(text(s), "Navoi Metall / Sözleşme\nDeğişmez satır");
	});

	QUnit.test("kaçış", function (assert) {
		var s = LetterFill.fillXml(doc(para(["{{Alici}}"])), { Alici: "A & B <C>" });
		assert.ok(s.indexOf("A &amp; B &lt;C&gt;") >= 0, "XML kaçışlı");
		assert.equal(text(s), "A & B <C>");
	});

	QUnit.test("bilinmeyen yer tutucu kalır", function (assert) {
		var s = LetterFill.fillXml(doc(para(["{{Bilinmez}} {{Konu}}"])), { Konu: "X" });
		assert.equal(text(s), "{{Bilinmez}} X");
		var sSame = doc(para(["yer tutucu yok"]));
		assert.strictEqual(LetterFill.fillXml(sSame, { Konu: "X" }), sSame, "değişmeyen belge aynen döner");
	});

	QUnit.test("sekme ve satır sonu yerinde kalır", function (assert) {
		var NS = "http://schemas.openxmlformats.org/wordprocessingml/2006/main";
		var sIn = doc("<w:p><w:r><w:t>Sayı:</w:t></w:r><w:r><w:tab/><w:t>{{Evrak</w:t></w:r><w:r><w:t>No}}</w:t></w:r>" +
			"<w:r><w:tab/><w:t>Tarih: {{Tarih}}</w:t></w:r></w:p>" +
			"<w:p><w:r><w:t>Sayın {{Alici}}</w:t><w:br/><w:t>Konu x</w:t></w:r></w:p>");
		var sOut = LetterFill.fillXml(sIn, { EvrakNo: "GDN-1", Tarih: "14.12.2026", Alici: "A & <B>" });
		var oDoc = new DOMParser().parseFromString(sOut, "application/xml");
		// Belge sırasıyla metin, sekme ve satır sonları
		var aSeq = [];
		Array.prototype.forEach.call(oDoc.getElementsByTagNameNS(NS, "r"), function (r) {
			Array.prototype.forEach.call(r.childNodes, function (n) {
				if (n.localName === "t" && n.textContent) { aSeq.push(n.textContent); }
				if (n.localName === "tab") { aSeq.push("<TAB>"); }
				if (n.localName === "br") { aSeq.push("<BR>"); }
			});
		});
		assert.deepEqual(aSeq, ["Sayı:", "<TAB>", "GDN-1", "<TAB>", "Tarih: 14.12.2026", "Sayın A & <B>", "<BR>", "Konu x"]);
	});

	QUnit.test("values: kayıttan yer tutucu değerleri", function (assert) {
		assert.deepEqual(LetterFill.values({ RegNo: "GDN-2026-000014", RegDate: "2026-12-14", Party: "Navoi Metall", Subject: "Fiyat teklifi",
			RefNo: "GLN-2026-000003", OrgPath: "Merkez / Satın alma", CreatedByName: "Kağan Demir" }, "", ""), {
			EvrakNo: "GDN-2026-000014", Tarih: "14.12.2026", Alici: "Navoi Metall", Konu: "Fiyat teklifi", Ilgi: "GLN-2026-000003",
			Birim: "Merkez / Satın alma", Hazirlayan: "Kağan Demir"
		});
		assert.deepEqual(LetterFill.values({ RegNo: "GDN-1", RegDate: null }, "Aziza Rakhimova", "Satın alma"), {
			EvrakNo: "GDN-1", Tarih: "", Alici: "", Konu: "", Ilgi: "", Birim: "Satın alma", Hazirlayan: "Aziza Rakhimova"
		});
	});

	QUnit.test("fill docx üretir ve başlık/altbilgi de dolar", function (assert) {
		var oZip = new JSZip();
		oZip.file("[Content_Types].xml", "<Types/>");
		oZip.file("word/document.xml", doc(para(["Konu: {{Konu}}"])));
		oZip.file("word/header1.xml", "<w:hdr " + W + ">" + para(["{{EvrakNo}}"]) + "</w:hdr>");
		oZip.file("word/footer2.xml", "<w:ftr " + W + ">" + para(["{{Birim}}"]) + "</w:ftr>");
		oZip.file("word/styles.xml", "<w:styles " + W + "/>");
		var oBuf = oZip.generate({ type: "arraybuffer" });
		return LetterFill.fill(oBuf, { Konu: "Teklif", EvrakNo: "GDN-2026-000002", Birim: "Satış" }).then(function (oBlob) {
			assert.equal(oBlob.type, "application/vnd.openxmlformats-officedocument.wordprocessingml.document");
			return oBlob.arrayBuffer();
		}).then(function (oOut) {
			var oRes = new JSZip(oOut);
			assert.equal(text(oRes.file("word/document.xml").asText()), "Konu: Teklif");
			assert.equal(text(oRes.file("word/header1.xml").asText()), "GDN-2026-000002");
			assert.equal(text(oRes.file("word/footer2.xml").asText()), "Satış");
			assert.equal(oRes.file("word/styles.xml").asText(), "<w:styles " + W + "/>", "öbür parçalar aynen");
		});
	});

	QUnit.test("fill: docx olmayan içerik reddedilir", function (assert) {
		return LetterFill.fill(new Uint8Array([1, 2, 3]), {}).then(function () {
			assert.ok(false, "reddedilmeliydi");
		}, function (oError) {
			assert.ok(oError instanceof Error, "hata");
		});
	});
});
