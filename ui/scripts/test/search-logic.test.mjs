// Sahte arama mantığı (plan M7d Task 4): ZCL_DH_SEARCH'ün süzgeçleri, indeks koşulları, alt klasör
// özyinelemesi ve otomatik bağlantı kuralı, prototip verisi (ui/prototype/data.js, screens3.js) üzerinde.
// Çalıştır (ui/): node --test scripts/test/search-logic.test.mjs
import { test } from "node:test";
import assert from "node:assert/strict";
import { filterDocs } from "../search-logic.mjs";
import { buildContent } from "../content-mock.mjs";

const C = buildContent();
const ctx = { folders: C.folders, folderDocs: C.folderDocs, levels: C.levels };
const run = (q, c) => filterDocs(C.docs, q, c || ctx);
const folder = (name) => C.folders.find((f) => f.Name === name);
const cond = (field, op, low, high) => JSON.stringify([{ field, op, low, high: high || "" }]);

test("prototipin 56 belgesi gelir", () => {
	assert.equal(run({}).length, 56);
});

test("serbest metin indeks değerinde de arar (Navoi → 2 belge, prototip süzgeci)", () => {
	assert.equal(run({ q: "Navoi" }).length, 2);
	// Yalnız indekste geçen değer: sözleşme numarası faturaların başlığında yok.
	const a = run({ q: "szl-2026-0141" });
	assert.equal(a.length, 4);
	assert.ok(a.every((d) => d.Title.toLowerCase().indexOf("szl") < 0));
});

test("GT Tutar 100000000 (WRBTR, sayısal)", () => {
	assert.equal(run({ IndexFilter: cond("WRBTR", "GT", "100000000") }).length, 15);
	assert.equal(run({ IndexFilter: cond("WRBTR", "GT", "abc") }).length, 0, "geçersiz sayı eşleşmez");
});

test("BT tarih (BLDAT 01.11–15.11.2026)", () => {
	assert.equal(run({ IndexFilter: cond("BLDAT", "BT", "20261101", "20261115") }).length, 9);
	assert.equal(run({ IndexFilter: cond("BLDAT", "BT", "2026-11-01", "2026-11-15") }).length, 9);
});

test("NE ve CP işleçleri, koşullar VE ile birleşir", () => {
	const all = run({ DocType: "ZFI_INV" }).length;
	const eq = run({ DocType: "ZFI_INV", IndexFilter: cond("WAERS", "EQ", "UZS") }).length;
	assert.equal(eq, all);
	assert.equal(run({ DocType: "ZFI_INV", IndexFilter: cond("WAERS", "NE", "UZS") }).length, 0);
	assert.equal(run({ IndexFilter: cond("NAME1", "CP", "*navoi*") }).length,
		run({ DocType: "ZFI_INV", q: "Navoi Metall" }).length);
	const two = JSON.stringify([{ field: "WRBTR", op: "GT", low: "100000000" }, { field: "BUKRS", op: "EQ", low: "2000" }]);
	assert.ok(run({ IndexFilter: two }).length < 15);
});

test("tür, depo, sektör ve görüntü durumu süzgeçleri", () => {
	assert.equal(run({ DocType: "ZFI_INV", DispStatus: "F" }).length, 5);
	assert.equal(run({ DispStatus: "D" }).length, 10);
	assert.equal(run({ RepoId: "Z1" }).length, run({ DocType: "ZFI_INV" }).length + run({ DocType: "ZFI_PAY" }).length);
	const en = C.docs.filter((d) => d.OrgPath.startsWith("Enerji /")).length;
	assert.equal(run({ SectorId: C.docs.find((d) => d.OrgPath.startsWith("Enerji /")).SectorId }).length, en);
});

test("alt klasör özyinelemesi: Sözleşmeler kökü 35 belge (prototip ağaç sayacı)", () => {
	const root = folder("Sözleşmeler");
	const tree = [root.FolderId];
	for (let i = 0; i < tree.length; i++) { C.folders.filter((f) => f.ParentId === tree[i]).forEach((f) => tree.push(f.FolderId)); }
	// Ağaç sayacı klasörlerin doğrudan belge sayılarının toplamıdır (prototipte 35).
	assert.equal(C.folders.filter((f) => tree.indexOf(f.FolderId) >= 0).reduce((n, f) => n + f.DocCount, 0), 35);
	// Arama tek kopya verir: aynı belge birden çok sözleşme klasöründe olsa da bir satırdır.
	const distinct = new Set(C.folderDocs.filter((r) => tree.indexOf(r.FolderId) >= 0).map((r) => r.DocId));
	assert.equal(run({ FolderId: root.FolderId }).length, distinct.size);
	assert.ok(distinct.size > 0 && distinct.size < 35);
});

test("otomatik bağlantı: SZL-2026-0141 klasörü Faturalar'daki 4 SAP faturasını da verir", () => {
	const ctr = folder("SZL-2026-0141 · Toshkent Energo Servis");
	const fat = C.folders.find((f) => f.ParentId === ctr.FolderId && f.Name === "Faturalar");
	const linked = C.folderDocs.filter((r) => r.FolderId === fat.FolderId).map((r) => r.DocId);
	assert.equal(linked.length, 4);
	// Doğrudan bağlantılar olmasa da sözleşme no indeksiyle gelirler; FolderText sözleşme klasörüdür.
	const bare = Object.assign({}, ctx, { folderDocs: C.folderDocs.filter((r) => r.FolderId !== fat.FolderId) });
	const a = run({ FolderId: ctr.FolderId }, bare);
	linked.forEach((id) => {
		const d = a.find((x) => x.DocId === id);
		assert.ok(d, "otomatik bağlı fatura listede");
		assert.equal(d.FolderText, ctr.Name);
		assert.equal(d.Source, "S");
	});
	assert.equal(run({ FolderId: ctr.FolderId }).length, 7, "tek kopya: iki yoldan gelen belge bir kez");
});
