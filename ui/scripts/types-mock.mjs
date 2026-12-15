// zdh.main sahte belge türü ve kabinet şablonu verisi (ZUI_DH_MAIN, plan M7c Task 4). Değerler prototipten
// (ui/prototype/data.js D.doctypes, screens3.js ZEV_IN/ZEV_OUT ve D.cabTemplates; docs/prototip-envanteri.md
// doctypes, cabtpl). Üretilir; elle düzenlemeyin. merge-main-mock.mjs sonunda (sys-mock'tan sonra) çalışır.
import { readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
const OUT = "zdh.main/webapp/localService/data";
const RPT = "zdh.main/webapp/localService/rpt/data";
const ACTIVE = { IsActiveEntity: true, HasActiveEntity: false, HasDraftEntity: false };
const read = (dir, name) => JSON.parse(readFileSync(join(dir, `${name}.json`), "utf8"));
const write = (dir, name, rows) => writeFileSync(join(dir, `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
const FTYPE = { CHAR: "C", CUKY: "C", DATS: "D", CURR: "N", NUMC: "N" };
const HEAD = "// Üretildi: ui/scripts/types-mock.mjs. Yalnız yerel test.\n\"use strict\";\n";

// [kod, ad, depo, SAP nesnesi, nesne adı, saklama yıl, akış, belge, eksik, alanlar [ad, teknik, tip, uzunluk, zorunlu, aranabilir, SAP kaynağı, değer listesi]]
const TYPES = [
	["ZFI_INV","Gelen fatura","Z1","BKPF","Muhasebe belgesi",10,"WF01",402100,512,[["Şirket kodu","BUKRS","CHAR",4,1,1,"BKPF-BUKRS",""],["Satıcı","LIFNR","CHAR",10,1,1,"BSEG-LIFNR",""],["Satıcı adı","NAME1","CHAR",40,0,1,"LFA1-NAME1",""],["Fatura no","XBLNR","CHAR",16,1,1,"BKPF-XBLNR",""],["Fatura tarihi","BLDAT","DATS",8,1,1,"BKPF-BLDAT",""],["Tutar","WRBTR","CURR",15,1,1,"BSEG-WRBTR",""],["Para birimi","WAERS","CUKY",5,1,0,"BKPF-WAERS",""],["Masraf yeri","KOSTL","CHAR",10,0,1,"BSEG-KOSTL",""],["Vade tarihi","ZFBDT","DATS",8,0,0,"BSEG-ZFBDT",""]]],
	["ZFI_PAY","Ödeme belgesi","Z1","BKPF","Muhasebe belgesi",10,"WF04",80200,96,[["Şirket kodu","BUKRS","CHAR",4,1,1,"BKPF-BUKRS",""],["Ödeme tarihi","BUDAT","DATS",8,1,1,"BKPF-BUDAT",""],["Banka hesabı","HKTID","CHAR",5,1,0,"T012K-HKTID",""],["Tutar","WRBTR","CURR",15,1,1,"BSEG-WRBTR",""],["Para birimi","WAERS","CUKY",5,1,0,"BKPF-WAERS",""]]],
	["ZSD_CTR","Satış sözleşmesi","Z2","VBAK","Satış belgesi",10,"WF02",126900,214,[["Müşteri","KUNNR","CHAR",10,1,1,"VBAK-KUNNR",""],["Sözleşme no","VBELN","CHAR",10,1,1,"VBAK-VBELN",""],["Başlangıç","GUEBG","DATS",8,1,1,"VBAK-GUEBG",""],["Bitiş","GUEEN","DATS",8,1,1,"VBAK-GUEEN",""],["Tutar","NETWR","CURR",15,0,1,"VBAK-NETWR",""],["Para birimi","WAERK","CUKY",5,0,0,"VBAK-WAERK",""]]],
	["ZMM_PO","Satınalma siparişi eki","Z3","BUS2012","Satınalma siparişi",7,"",211400,288,[["Satınalma siparişi","EBELN","CHAR",10,1,1,"EKKO-EBELN",""],["Satıcı","LIFNR","CHAR",10,1,1,"EKKO-LIFNR",""],["Malzeme grubu","MATKL","CHAR",9,0,1,"EKPO-MATKL",""],["Ek türü","ZZ_ATT","CHAR",2,1,1,"","Teklif, Teknik şartname, İrsaliye, Kalite belgesi"]]],
	["ZHR_PER","Personel özlük belgesi","Z4","PREL","Personel",50,"WF03",98200,77,[["Personel no","PERNR","NUMC",8,1,1,"PA0001-PERNR",""],["Ad soyad","ENAME","CHAR",40,1,1,"PA0001-ENAME",""],["Belge alt türü","ZZ_SUB","CHAR",2,1,1,"","Kimlik, Diploma, Sağlık raporu, İş sözleşmesi"],["Geçerlilik bitişi","ZZ_VALID","DATS",8,0,1,"",""],["Brüt ücret","ZZ_SAL","CURR",15,0,0,"PA0008-BET01",""]]],
	["ZLG_CTR","Hukuki sözleşme","Z5","ZDH_CTR","Sözleşme kaydı",15,"WF02",18730,16,[["Karşı taraf","ZZ_PARTY","CHAR",60,1,1,"",""],["Sözleşme türü","ZZ_CTYPE","CHAR",2,1,1,"","Kira, Hizmet, Gizlilik, Tedarik"],["İmza tarihi","ZZ_SIGN","DATS",8,1,1,"",""],["Bitiş","ZZ_END","DATS",8,0,1,"",""],["Otomatik yenileme","ZZ_RENEW","CHAR",1,0,0,"",""]]],
	["ZDM_DRW","Teknik çizim","DM","DRAW","DMS belge bilgi kaydı",30,"",347000,0,[["Çizim no","DOKNR","CHAR",25,1,1,"DRAW-DOKNR",""],["Revizyon","DOKVR","CHAR",2,1,1,"DRAW-DOKVR",""],["Proje","PSPID","CHAR",24,0,1,"PROJ-PSPID",""],["Disiplin","ZZ_DISC","CHAR",2,0,1,"","İnşaat, Elektrik, Mekanik"]]],
	["ZEV_IN","Gelen evrak","ZE","ZDH_REG","Evrak kaydı (DocHub)",10,"WF05",27400,0,[["Evrak no","REGNO","CHAR",16,1,1,"",""],["Gönderen","SENDER","CHAR",80,1,1,"",""],["Gönderen sayısı","EXTNO","CHAR",40,0,1,"",""],["Konu","SUBJ","CHAR",120,1,1,"",""],["Evrak türü","RTYPE","CHAR",2,1,1,"","Resmî yazı, Dilekçe, Tebligat, Teklif, Fatura"],["Cevap son tarihi","DUE","DATS",8,0,1,"",""]]],
	["ZEV_OUT","Giden evrak","ZE","ZDH_REG","Evrak kaydı (DocHub)",10,"WF06",13800,0,[["Evrak no","REGNO","CHAR",16,1,1,"",""],["Alıcı","RCPT","CHAR",80,1,1,"",""],["Konu","SUBJ","CHAR",120,1,1,"",""],["İlgi evrak","REFNO","CHAR",16,0,1,"",""]]]
];
// [kod, ad, açıklama, klasör, düzeyler [ad, kalıp, üst veri, kaynak, devralma, otomatik alt klasörler], alt klasör türleri]
const TEMPLATES = [
	["K1","Sözleşme dosyası","Şirket › İl › Sözleşme; her sözleşmenin altında sabit alt klasörler",1284,[["Şirket","{Şirket adı} ({Şirket kodu})",["Şirket kodu","Şirket adı"],"SAP T001 · otomatik",1,[]],["İl","{İl}",["İl","Bölge"],"Elle",1,[]],["Sözleşme","{Sözleşme no} · {Karşı taraf}",["Sözleşme no","Karşı taraf","Başlangıç","Bitiş","Tutar","Sorumlu birim"],"SAP VBAK/EKKO veya elle",0,["Ana sözleşme","Ekler ve protokoller","Yazışmalar","Faturalar","Teminatlar"]]],{"Ana sözleşme":["ZLG_CTR","ZSD_CTR"],"Ekler ve protokoller":["ZLG_CTR"],"Yazışmalar":["ZEV_IN","ZEV_OUT"],"Faturalar":["ZFI_INV"],"Teminatlar":["ZLG_CTR"]}],
	["K2","Personel dosyası","Sektör › Birim › Personel; bordro klasörü gizli",3412,[["Sektör","{Sektör}",["Sektör"],"Organizasyon",1,[]],["Birim","{Birim}",["Birim","Masraf yeri"],"Organizasyon",1,[]],["Personel","{Personel no} · {Ad soyad}",["Personel no","Ad soyad","İşe giriş"],"SAP PA0001 · otomatik",0,["Kimlik ve özlük","Eğitim ve sertifika","Sağlık","İzinler","Bordro (gizli)"]]],{}],
	["K3","Proje dosyası","Proje › Faz; çizim, hakediş ve tutanaklar",216,[["Proje","{Proje kodu} · {Proje adı}",["Proje kodu","Proje adı","Proje müdürü"],"SAP PS · otomatik",1,[]],["Faz","{Faz}",["Faz","Planlanan bitiş"],"Elle",1,["Çizimler","Hakedişler","Tutanaklar","Yazışmalar"]]],{}],
	["K4","Müşteri dosyası","Müşteri › yıl; teklif, sözleşme, yazışma",540,[["Müşteri","{Müşteri no} · {Müşteri adı}",["Müşteri no","Müşteri adı","Vergi no"],"SAP KNA1 · otomatik",1,[]],["Yıl","{Yıl}",["Yıl"],"Otomatik",1,["Teklifler","Sözleşmeler","Yazışmalar"]]],{}]
];

// ---------------------------------------------------------------- belge türleri
const ids = new Set(TYPES.map((t) => t[0]));
const LEGAL = { ZFI_INV: "Vergi Kodeksi md. 33 · muhasebe belgeleri", ZFI_PAY: "Vergi Kodeksi md. 33 · muhasebe belgeleri" };
const oldTypes = read(OUT, "DocType");
const typeRow = ([id, , repo, obj, objName, ret, flow]) => Object.assign(
	{ Kvkk: id === "ZHR_PER", ConfDefault: "1", VersionMode: "A", Active: true },
	oldTypes.find((r) => r.Doctype === id) || {},
	{ Doctype: id, RepoId: repo, RetentionMonths: ret * 12, RetAction: "R", WfId: flow, WfStart: flow ? "A" : "M",
		SapObj: obj, SapObjText: objName, RetStart: "D", LegalBasis: LEGAL[id] || "", HoldAllowed: true,
		Formats: "pdf,tif,jpg", MaxMb: 50, MaxVersions: 10, MuteAssign: false, MuteSla: false, NotifRet90: false }, ACTIVE);
write(OUT, "DocType", oldTypes.filter((r) => !ids.has(r.Doctype)).concat(TYPES.map(typeRow)));
const keepType = (r) => !ids.has(r.Doctype);
write(OUT, "DocTypeText", read(OUT, "DocTypeText").filter(keepType)
	.concat(TYPES.map(([id, name]) => ({ Doctype: id, Lang: "en", Text: name, ...ACTIVE }))));
write(OUT, "DocTypeName", read(OUT, "DocTypeName").filter(keepType).concat(TYPES.map(([id, name]) => ({ Doctype: id, Text: name }))));
// Değer listesi olan alanlar için seçim listesi ZV_<teknik ad>; kodlar 01, 02, … metin prototipteki değer.
const vlists = [];
const fields = [];
for (const [id, , , , , , , , , aFields] of TYPES) {
	aFields.forEach(([name, tech, type, len, req, srch, src, list], i) => {
		const vlist = list ? ("ZV_" + tech).slice(0, 20) : "";
		if (list && !vlists.some((v) => v.Vlist === vlist)) { vlists.push({ Vlist: vlist, values: list.split(",").map((s) => s.trim()) }); }
		fields.push({ Doctype: id, Fieldname: tech, Ftype: FTYPE[type] || "C", Flen: len, Required: !!req, Searchable: !!srch,
			Facet: false, Vlist: vlist, Seq: (i + 1) * 10, SapSrc: src, name });
	});
}
write(OUT, "DocTypeField", read(OUT, "DocTypeField").filter(keepType)
	.concat(fields.map(({ name, ...f }) => ({ ...f, ...ACTIVE }))));
write(OUT, "DocTypeFieldText", read(OUT, "DocTypeFieldText").filter(keepType)
	.concat(fields.map((f) => ({ Doctype: f.Doctype, Fieldname: f.Fieldname, Lang: "en", Text: f.name, ...ACTIVE }))));
write(OUT, "FieldName", read(OUT, "FieldName").filter(keepType)
	.concat(fields.map((f) => ({ Doctype: f.Doctype, Fieldname: f.Fieldname, Text: f.name }))));
const vnames = new Set(vlists.map((v) => v.Vlist));
const keepV = (r) => !vnames.has(r.Vlist);
write(OUT, "ValueList", read(OUT, "ValueList").filter(keepV).concat(vlists.map((v) => ({ Vlist: v.Vlist, ...ACTIVE }))));
write(OUT, "ValueListValue", read(OUT, "ValueListValue").filter(keepV).concat(vlists.flatMap((v) => v.values.map((s, i) => ({
	Vlist: v.Vlist, ValCode: String(i + 1).padStart(2, "0"), Seq: i + 1, ...ACTIVE })))));
write(OUT, "ValueListText", read(OUT, "ValueListText").filter(keepV).concat(vlists.flatMap((v) => v.values.map((s, i) => ({
	Vlist: v.Vlist, ValCode: String(i + 1).padStart(2, "0"), Lang: "en", Text: s, ...ACTIVE })))));
// KPI: RptQuality (ZUI_DH_RPT) belge ve eksik indeks sayıları.
const quality = read(RPT, "RptQuality").filter((r) => !ids.has(r.Doctype));
write(RPT, "RptQuality", quality.concat(TYPES.map(([id, , , , , , , count, missing]) => ({ Doctype: id, DocCount: count, Missing: missing,
	Ratio: Number((count ? missing / count * 100 : 0).toFixed(2)) }))));

// "SAP'den alan öner": DD03L yerine tablo başına sabit alan listesi [alan, tip, uzunluk] (anahtar alanlar önce).
const DD = {
	BKPF: [["BUKRS", "C", 4], ["BELNR", "C", 10], ["GJAHR", "N", 4], ["BLART", "C", 2], ["BLDAT", "D", 8], ["BUDAT", "D", 8],
		["XBLNR", "C", 16], ["WAERS", "C", 5], ["BKTXT", "C", 25]],
	VBAK: [["VBELN", "C", 10], ["AUART", "C", 4], ["VKORG", "C", 4], ["KUNNR", "C", 10], ["GUEBG", "D", 8], ["GUEEN", "D", 8],
		["NETWR", "N", 15], ["WAERK", "C", 5]],
	PREL: [["PERNR", "N", 8], ["ENAME", "C", 40], ["BUKRS", "C", 4], ["ORGEH", "N", 8], ["PLANS", "N", 8]]
};
writeFileSync(join(OUT, "DocType.js"), HEAD + `// suggestFields: ZCL_DH_DTYPE_SUGGEST gibi; tanımlı olmayan en çok 3 alan. Yasal dayanak "HATA" kaydı reddedilir
// (OPA: kaydetme hatasında eski değer kalır).
const DD = ${JSON.stringify(DD)};
// fillFromSap (M7d, ZCL_DH_SAP_FILL gibi): SAP kaynağı (SapSrc) olan alanlar; değerler aynı nesne anahtarlı ya da
// türün ilk örnek belgesinden (prototip "SAP'den doldur" ilk örneği doldurur). Yalnız BKPF, VBAK, PREL.
async function fillFromSap(base, data) {
	const all = async (n) => (await (await base.getEntityInterface(n)).getAllEntries()) || [];
	const t = (await all("DocType")).find((r) => r.Doctype === data.Doctype && r.IsActiveEntity !== false);
	if (!t || ["BKPF", "VBAK", "PREL"].indexOf(String(t.SapObj || "").toUpperCase()) < 0) { return []; }
	const [docs, idx, fields] = await Promise.all(["SearchResult", "DocIndex", "DocTypeField"].map(all));
	const same = docs.filter((d) => d.DocType === data.Doctype);
	const doc = same.find((d) => d.ObjKey === String(data.ObjKey || "").trim()) || same[0];
	if (!doc) { return []; }
	const src = {};
	fields.filter((f) => f.Doctype === data.Doctype && f.SapSrc && f.IsActiveEntity !== false).forEach((f) => { src[f.Fieldname] = f.Ftype; });
	// Sunucu biçimi (ZCL_DH_INDEX_VALIDATOR): tarih yyyy-MM-dd, sayı noktalı ondalık; örnek veri prototip biçiminde.
	const fmt = (t, v) => {
		const s = String(v || "");
		const d = /^(\\d{2})\\.(\\d{2})\\.(\\d{4})$/.exec(s);
		if (t === "D" && d) { return d[3] + "-" + d[2] + "-" + d[1]; }
		if (t === "N") { return s.replace(/\\s/g, "").replace(/\\.(?=\\d{3}(\\D|$))/g, "").replace(",", "."); }
		return s;
	};
	return idx.filter((x) => x.DocId === doc.DocId && src[x.Fieldname] !== undefined)
		.map((x) => ({ Fieldname: x.Fieldname, ValueC: fmt(src[x.Fieldname], x.ValueC) }));
}
module.exports = {
	getInitialDataSet: () => require("./DocType.json"),
	async onBeforeUpdateEntry(keys, data) {
		if (data && data.LegalBasis === "HATA") {
			this.throwError("Yasal dayanak kaydedilemedi", 400, { error: { code: "ZDH_MSG/999", message: "Yasal dayanak kaydedilemedi" } });
		}
	},
	async executeAction(action, data) {
		if (action.name === "fillFromSap") { return fillFromSap(this.base, data); }
		if (action.name !== "suggestFields") { return undefined; }
		const sObj = String(data.SapObj || "").toUpperCase();
		const oFields = await this.base.getEntityInterface("DocTypeField");
		const aHave = ((await oFields.fetchEntries({ Doctype: data.Doctype, IsActiveEntity: true })) || []).map((f) => f.Fieldname);
		return (DD[sObj] || []).filter((f) => aHave.indexOf(f[0]) < 0).slice(0, 3)
			.map((f) => ({ Fieldname: f[0], Ftype: f[1], Flen: f[2], SapSrc: sObj + "-" + f[0] }));
	}
};
`);

// ---------------------------------------------------------------- kabinet şablonları
const tid = (n) => `00000000-0000-0000-0007-${String(n).padStart(12, "0")}`;
const tpls = [];
const levels = [];
const texts = [];
TEMPLATES.forEach(([code, name, desc, folders, aLevels, subTypes], n) => {
	const id = tid(n + 1);
	tpls.push({ TplId: id, Code: code, PublishedAt: "2026-11-18T09:00:00.0000000Z", PublishedBy: "MYUSUPOVA",
		FolderCount: folders, ...ACTIVE });
	texts.push({ TplId: id, Lang: "tr", Text: name, Descr: desc, ...ACTIVE });
	aLevels.forEach(([lname, pattern, meta, src, inherit, auto], i) => {
		levels.push({ TplId: id, Seq: i + 1, LvlName: lname, NamePattern: pattern, Meta: meta.join(";"), Src: src,
			OpenMode: /SAP/.test(src) ? "S" : "M", Inherit: !!inherit, DynAuth: lname === "Sözleşme", SapMatch: lname === "Sözleşme",
			AutoSub: auto.length ? JSON.stringify(auto.map((s) => ({ name: s, types: subTypes[s] || [] }))) : "", Doctypes: "",
			...ACTIVE });
	});
});
write(OUT, "CabinetTpl", tpls);
write(OUT, "CabinetLevel", levels);
write(OUT, "CabinetTplText", texts);
writeFileSync(join(OUT, "CabinetTpl.js"), HEAD + `// validate / publish / copy: ZCL_DH_CAB_TPL ve ZBP_R_DH_CABINETTPL gibi (iletiler Türkçe).
let seq = 0;
const newId = () => "00000000-0000-0000-0008-" + (Date.now() % 1e8).toString(16).padStart(8, "0") + (++seq).toString(16).padStart(4, "0");
const flags = (bActive) => ({ IsActiveEntity: bActive, HasActiveEntity: false, HasDraftEntity: false });
const ph = (s) => (String(s || "").match(/\\{([^{}]+)\\}/g) || []).map((x) => x.slice(1, -1).trim());
function subs(s) {
	try { const a = JSON.parse(s || "[]"); return Array.isArray(a) ? a : []; } catch (e) { return []; }
}
async function issues(base, keys) {
	const oLvl = await base.getEntityInterface("CabinetLevel");
	const aLvl = ((await oLvl.fetchEntries({ TplId: keys.TplId, IsActiveEntity: keys.IsActiveEntity !== false })) || [])
		.sort((a, b) => a.Seq - b.Seq);
	const aTypes = ((await (await base.getEntityInterface("DocType")).fetchEntries({ IsActiveEntity: true })) || [])
		.map((t) => t.Doctype);
	if (!aLvl.length) { return [{ IssueLevel: 0, Message: "Şablonda düzey yok" }]; }
	const out = [];
	const meta = [];
	for (const l of aLvl) {
		if (!String(l.LvlName || "").trim()) { out.push({ IssueLevel: l.Seq, Message: "Düzey " + l.Seq + ": düzey adı boş" }); }
		String(l.Meta || "").split(";").map((x) => x.trim()).filter(Boolean).forEach((x) => meta.push(x));
		ph(l.NamePattern).filter((x) => meta.indexOf(x) < 0).forEach((x) => out.push({ IssueLevel: l.Seq,
			Message: "Düzey " + l.Seq + ": {" + x + "} bu ya da üst düzeyin üst veri alanı değil" }));
		const seen = [];
		for (const s of subs(l.AutoSub)) {
			if (seen.indexOf(s.name) >= 0) { out.push({ IssueLevel: l.Seq, Message: "Düzey " + l.Seq + ": " + s.name + " alt klasörü iki kez tanımlı" }); }
			seen.push(s.name);
			(s.types || []).filter((t) => aTypes.indexOf(t) < 0).forEach((t) => out.push({ IssueLevel: l.Seq,
				Message: "Düzey " + l.Seq + ": alt klasörde bilinmeyen belge türü " + t }));
		}
	}
	return out;
}
module.exports = {
	getInitialDataSet: () => require("./CabinetTpl.json"),
	async executeAction(action, data, keys) {
		if (action.name === "validate") { return issues(this.base, keys); }
		if (action.name === "publish") {
			const a = await issues(this.base, keys);
			if (a.length) { this.throwError(a[0].Message, 400, { error: { code: "ZDH_MSG/16x", message: a[0].Message } }); }
			await this.base.updateEntry(keys, { PublishedAt: new Date().toISOString().replace("Z", "0000Z"), PublishedBy: "TESTUSER" });
			const [row] = await this.base.fetchEntries(keys);
			return row;
		}
		if (action.name !== "copy") { return undefined; }
		// Taslaklı BO'da factory action: ResultIsActiveEntity verilmezse sonuç taslaktır (RAP %param-%is_draft).
		const ACT = flags(data && data.ResultIsActiveEntity === true);
		const [src] = await this.base.fetchEntries(keys);
		const id = newId();
		const row = Object.assign({}, src, ACT, { TplId: id, Code: String(src.Code).slice(0, 18) + "_K", PublishedAt: null,
			PublishedBy: "", FolderCount: 0 });
		await this.base.addEntry(row);
		const oLvl = await this.base.getEntityInterface("CabinetLevel");
		for (const r of (await oLvl.fetchEntries({ TplId: src.TplId, IsActiveEntity: true })) || []) {
			await oLvl.addEntry(Object.assign({}, r, ACT, { TplId: id }));
		}
		const oTx = await this.base.getEntityInterface("CabinetTplText");
		for (const r of (await oTx.fetchEntries({ TplId: src.TplId, IsActiveEntity: true })) || []) {
			await oTx.addEntry(Object.assign({}, r, ACT, { TplId: id, Text: r.Text + " (kopya)" }));
		}
		return row;
	}
};
`);
console.log(`types-mock: ${TYPES.length} belge türü, ${fields.length} alan, ${TEMPLATES.length} şablon`);
