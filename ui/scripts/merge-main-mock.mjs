// zdh.main sahte servisi: belge gezgini + yönetim sahte $metadata'larının birleşimi (aynı ad alanı,
// ayrık varlık kümeleri) ve AdminCheck. Üretilir; elle düzenlemeyin. Çalıştır: node scripts/merge-main-mock.mjs
import { readFileSync, writeFileSync, mkdirSync, readdirSync, copyFileSync, rmSync } from "node:fs";
import { join } from "node:path";
const SRC = ["zdh.admin", "zdh.explorer"];
const OUT = "zdh.main/webapp/localService";
const part = (xml, re, name) => {
	const m = re.exec(xml);
	if (!m) { throw new Error(`${name} bulunamadı`); }
	return m[1];
};
const refs = new Map();
let types = "";
let sets = "";
let annos = "";
for (const app of SRC) {
	const xml = readFileSync(join(app, "webapp/localService/metadata.xml"), "utf8");
	for (const r of xml.matchAll(/<edmx:Reference[\s\S]*?<\/edmx:Reference>/g)) {
		const ns = /Namespace="([^"]+)"/.exec(r[0])[1];
		refs.set(ns, r[0].replace(/\s+/g, " "));
	}
	const schema = part(xml, /<Schema[^>]*>([\s\S]*)<\/Schema>/, `${app} Schema`);
	const container = part(schema, /<EntityContainer Name="Container">([\s\S]*?)<\/EntityContainer>/, `${app} Container`);
	const rest = schema.replace(/<EntityContainer Name="Container">[\s\S]*?<\/EntityContainer>/, "");
	const annoStart = rest.indexOf("<Annotations");
	types += annoStart < 0 ? rest : rest.slice(0, annoStart);
	annos += annoStart < 0 ? "" : rest.slice(annoStart);
	sets += container;
}
// Ana uygulamanın kendi kümesi (AdminCheck) ve dolap/yükleme ekranlarının okuduğu kümeler
// (bu uygulamalar sahte sunucu kullanmaz; kabukta açılınca boş kalmasınlar diye).
const G = "Edm.Guid";
const S = (n) => `Edm.String" MaxLength="${n}`;
const EXTRA = {
	AdminCheck: [["Uname", S(12)]],
	UserLang: [["Uname", S(12)], ["Lang", S(2), true]],
	Folder: [["FolderId", G], ["ParentId", G, true], ["TplId", G, true], ["OrgId", G, true], ["Code", S(20), true]],
	FolderName: [["FolderId", G], ["Text", S(80), true]],
	FolderUsage: [["FolderId", G], ["Uname", S(12)], ["DocCount", "Edm.Int32", true], ["TotalSize", "Edm.Int64", true]],
	DocTypeName: [["Doctype", S(20)], ["Text", S(80), true]],
	OrgName: [["OrgId", G], ["Text", S(80), true]],
	FieldName: [["Doctype", S(20)], ["Fieldname", S(30)], ["Text", S(80), true]],
	// M7d: kabinet ağacı ve klasör yetkileri (ZC_DH_CabFolder, -Acl, ZC_DH_CabRolePerm), belge SAP nesneleri, değer adları.
	CabFolder: [["FolderId", G], ["ParentId", G, true], ["RootId", G, true], ["TplId", G, true], ["TplName", S(80), true],
		["LvlSeq", "Edm.Int32", true], ["LvlName", S(40), true], ["Name", S(80), true], ["Meta", S(1333), true],
		["NoInherit", "Edm.Boolean", true], ["OrgId", G, true], ["SapMatch", "Edm.Boolean", true], ["DynAuth", "Edm.Boolean", true],
		["DocCount", "Edm.Int32", true], ["Perms", "Edm.Int32", true]],
	CabFolderAcl: [["FolderId", G], ["PrincipalKind", S(1)], ["Principal", S(40)], ["Effect", S(1)],
		["PrincipalText", S(80), true], ["Inherit", "Edm.Boolean", true]],
	CabRolePerm: [["RootId", G], ["RoleId", G], ["RoleText", S(80), true], ["Bits", "Edm.Int32", true]],
	DocObject: [["DocId", G], ["BoType", S(10)], ["BoKey", S(70)]],
	ValueName: [["Vlist", S(20)], ["ValCode", S(10)], ["Text", S(80), true]]
};
for (const [name, props] of Object.entries(EXTRA)) {
	if (sets.includes(`EntitySet Name="${name}"`)) { continue; }
	const keys = props.filter((p) => !p[2]).map((p) => `<PropertyRef Name="${p[0]}"/>`).join("");
	const body = props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"${p[2] ? "" : ' Nullable="false"'}/>`).join("");
	types += `<EntityType Name="${name}Type"><Key>${keys}</Key>${body}</EntityType>\n`;
	sets += `<EntitySet Name="${name}" EntityType="SAP__self.${name}Type"/>\n`;
}
// M8: E-posta kutusu (ZC_DH_MailInbox + _Attachments, markImported / discard eylemleri); Belge yükle ekranı okur.
if (!sets.includes('EntitySet Name="MailInbox"')) {
	const NS = "com.sap.gateway.srvd.zui_dh_main.v0001";
	types += '<EntityType Name="MailInboxType"><Key><PropertyRef Name="MailId"/></Key>' +
		'<Property Name="MailId" Type="Edm.Guid" Nullable="false"/><Property Name="RuleId" Type="Edm.Guid"/>' +
		'<Property Name="FromAddr" Type="Edm.String" MaxLength="241"/><Property Name="Subject" Type="Edm.String" MaxLength="255"/>' +
		'<Property Name="ReceivedAt" Type="Edm.DateTimeOffset" Precision="7"/><Property Name="Status" Type="Edm.String" MaxLength="1"/>' +
		'<Property Name="DoneBy" Type="Edm.String" MaxLength="12"/><Property Name="DoneAt" Type="Edm.DateTimeOffset" Precision="7"/>' +
		'<Property Name="DocIds" Type="Edm.String"/><Property Name="Doctype" Type="Edm.String" MaxLength="20"/>' +
		'<Property Name="OrgId" Type="Edm.Guid"/><Property Name="FolderId" Type="Edm.Guid"/><Property Name="AttCount" Type="Edm.Int32"/>' +
		`<NavigationProperty Name="_Attachments" Type="Collection(${NS}.MailAttachmentType)"/></EntityType>\n` +
		'<EntityType Name="MailAttachmentType"><Key><PropertyRef Name="MailId"/><PropertyRef Name="AttNo"/></Key>' +
		'<Property Name="MailId" Type="Edm.Guid" Nullable="false"/><Property Name="AttNo" Type="Edm.Int32" Nullable="false"/>' +
		'<Property Name="FileName" Type="Edm.String" MaxLength="255"/><Property Name="Mime" Type="Edm.String" MaxLength="128"/>' +
		'<Property Name="FileSize" Type="Edm.Int64"/><Property Name="Content" Type="Edm.Binary"/></EntityType>\n' +
		`<Action Name="markImported" IsBound="true"><Parameter Name="_it" Type="${NS}.MailInboxType" Nullable="false"/>` +
		`<Parameter Name="DocIds" Type="Edm.String"/><ReturnType Type="${NS}.MailInboxType" Nullable="false"/></Action>\n` +
		`<Action Name="discard" IsBound="true"><Parameter Name="_it" Type="${NS}.MailInboxType" Nullable="false"/>` +
		`<ReturnType Type="${NS}.MailInboxType" Nullable="false"/></Action>\n`;
	sets += '<EntitySet Name="MailInbox" EntityType="SAP__self.MailInboxType">' +
		'<NavigationPropertyBinding Path="_Attachments" Target="MailAttachment"/></EntitySet>\n' +
		'<EntitySet Name="MailAttachment" EntityType="SAP__self.MailAttachmentType"/>\n';
}
const out = '<?xml version="1.0" encoding="utf-8"?>\n' +
	"<!-- Üretildi: ui/scripts/merge-main-mock.mjs (zdh.admin + zdh.explorer). Yalnız yerel test. -->\n" +
	'<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx">\n' +
	[...refs.values()].join("\n") + "\n" +
	'<edmx:DataServices><Schema Namespace="com.sap.gateway.srvd.zui_dh_main.v0001" Alias="SAP__self" xmlns="http://docs.oasis-open.org/odata/ns/edm">\n' +
	types + '<EntityContainer Name="Container">\n' + sets + "</EntityContainer>\n" + annos +
	"</Schema></edmx:DataServices></edmx:Edmx>\n";
// localService/rpt (rpt-mock.mjs) korunur.
rmSync(join(OUT, "metadata.xml"), { force: true });
rmSync(join(OUT, "data"), { recursive: true, force: true });
mkdirSync(join(OUT, "data"), { recursive: true });
writeFileSync(join(OUT, "metadata.xml"), out);
for (const app of SRC) {
	const dir = join(app, "webapp/localService/data");
	for (const f of readdirSync(dir)) { copyFileSync(join(dir, f), join(OUT, "data", f)); }
}
const F1 = "00000000-0000-0000-0000-0000000000f1";
const F2 = "00000000-0000-0000-0000-0000000000f2";
const ORG = "00000000-0000-0000-0000-0000000000a1";
const DATA = {
	AdminCheck: [{ Uname: "KAGAN" }],
	UserLang: [{ Uname: "TESTUSER", Lang: "en" }],
	Folder: [{ FolderId: F1, ParentId: null, TplId: null, OrgId: ORG, Code: "MUH" },
		{ FolderId: F2, ParentId: F1, TplId: null, OrgId: ORG, Code: "FAT" }],
	FolderName: [{ FolderId: F1, Text: "Muhasebe" }, { FolderId: F2, Text: "Faturalar" }],
	FolderUsage: [{ FolderId: F2, Uname: "TESTUSER", DocCount: 2, TotalSize: 245760 }],
	DocTypeName: [{ Doctype: "INVOICE", Text: "Gelen fatura" }, { Doctype: "CONTRACT", Text: "Satış sözleşmesi" }],
	OrgName: [{ OrgId: ORG, Text: "Muhasebe" }],
	FieldName: [{ Doctype: "INVOICE", Fieldname: "VENDOR", Text: "Vendor" }]
};
for (const [name, rows] of Object.entries(DATA)) {
	writeFileSync(join(OUT, "data", `${name}.json`), JSON.stringify(rows, null, 2) + "\n");
}
console.log(`${OUT}/metadata.xml yazıldı`);
// E-posta kutusu verisi (M8).
await import("./mail-mock.mjs");
// Yetki verisi (M7a): organizasyon, kişi, rol ve izin satırları ile EffAuth/AuthStep hesapları.
await import("./auth-mock.mjs");
// Sistem verisi (M7b): sunucular, depolar, entegrasyonlar, denetim, çöp kutusu, ayarlar.
await import("./sys-mock.mjs");
// Belge türü ve kabinet şablonu verisi (M7c).
await import("./types-mock.mjs");
// Belge ve kabinet verisi (M7d): prototipin 56 belgesi, kabinet ağacı, sahte arama ve kabinet eylemleri.
const { writeContent } = await import("./content-mock.mjs");
writeContent();
