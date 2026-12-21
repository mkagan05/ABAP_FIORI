// zdh.main sahte akış servisi (ZUI_DH_WF): $metadata + veri + eylemler. Değerler prototip data.js'ten
// (docs/prototip-envanteri.md: tasks, flows, designer; D.flows, D.nodes, D.edges, D.instances, D.tasks).
// Üretilir; elle düzenlemeyin. Çalıştır (ui/): node scripts/wf-mock.mjs
//
// Zaman: veriler 2026-12-08 10:00 UTC'ye göre yazılır; kümeler okunurken tüm zaman alanları "şimdi"ye
// kaydırılır (görev yaşı, son tarih, SLA durumu her gün aynı görünür).
import { writeFileSync, mkdirSync, rmSync } from "node:fs";
import { join } from "node:path";
const OUT = "zdh.main/webapp/localService/wf";
const NS = "com.sap.gateway.srvd.zui_dh_wf.v0001";
const G = "Edm.Guid", I = "Edm.Int32", BOOL = "Edm.Boolean", T = "Edm.DateTimeOffset\" Precision=\"7", DT = "Edm.Date", STR = "Edm.String";
const S = (n) => `Edm.String" MaxLength="${n}`;
const D = (p, s) => `Edm.Decimal" Precision="${p}" Scale="${s}`;
const BASE = "2026-12-08T10:00:00Z";
const B = Date.parse(BASE);
const ME = "TESTUSER";

// ---------------------------------------------------------------- $metadata
// [küme, alanlar([ad, tür, anahtar?])]
const SETS = [
	["Flow", [["FlowId", S(10), 1], ["Ver", I, 1], ["Status", S(1)], ["Name", S(80)], ["Doctypes", S(120)], ["Owner", S(12)],
		["ChangedBy", S(12)], ["ChangedAt", T], ["Running", I], ["AvgHours", D(11, 1)], ["SlaPct", D(7, 1)], ["NeedsAdmin", BOOL]]],
	["Task", [["TaskId", G, 1], ["InstId", G], ["StepId", S(10)], ["StepName", S(80)], ["StepKind", S(8)], ["Decisions", S(30)],
		["FlowId", S(10)], ["FlowName", S(80)], ["FlowVer", I], ["DocId", G], ["DocTitle", S(120)], ["Doctype", S(20)],
		["Assignee", S(12)], ["OrigAssignee", S(12)], ["FromUser", S(12)], ["FromName", S(80)], ["Status", S(1)], ["Prio", S(1)],
		["OpenedAt", T], ["DueAt", T], ["Decision", S(1)], ["Note", STR], ["DecidedAt", T], ["SlaState", S(1)]]],
	["FlowInstance", [["InstId", G, 1], ["FlowId", S(10)], ["FlowName", S(80)], ["Ver", I], ["DocId", G], ["DocTitle", S(120)],
		["Doctype", S(20)], ["Status", S(1)], ["StepId", S(10)], ["StepName", S(80)], ["Assignee", S(12)], ["AssigneeName", S(80)],
		["OpenTasks", I], ["StartedBy", S(12)], ["StartedAt", T], ["EndedAt", T], ["Round", I], ["AgeHours", D(11, 1)],
		["SlaState", S(1)]]],
	["WfLog", [["InstId", G, 1], ["LogNo", I, 1], ["DocId", G], ["FlowId", S(10)], ["LoggedAt", T], ["StepId", S(10)], ["StepName", S(80)],
		["Event", S(10)], ["Uname", S(12)], ["UserName", S(80)], ["Detail", STR]]],
	["Subst", [["Uname", S(12), 1], ["DateFrom", DT, 1], ["Subst", S(12)], ["DateTo", DT]]],
	["FlowKpi", [["Id", S(1), 1], ["OpenCount", I], ["StartedToday", I], ["AvgHours", D(11, 1)], ["SlaPct", D(7, 1)], ["LateSteps", I],
		["TopLateStep", S(80)]]],
	["FlowBottleneck", [["StepName", S(80), 1], ["OnTime", I], ["Risk", I], ["Late", I]]],
	["FlowDaily", [["StatDate", DT, 1], ["Started", I], ["Completed", I]]],
	["DocTypeName", [["Doctype", S(20), 1], ["Text", S(80)]]],
	["RoleName", [["RoleId", G, 1], ["Text", S(80)]]],
	["UserName", [["Uname", S(12), 1], ["Name", S(80)]]],
	// İzin listeleri ve parametre listesi (ZC_DH_WfFunc, ZC_DH_WfAction, özel varlık ZC_DH_WfFuncParam).
	["WfFunc", [["FuncName", S(30), 1], ["Active", BOOL], ["Descr", S(80)], ["ChangedBy", S(12)], ["ChangedAt", T]]],
	["WfAction", [["ClassName", S(30), 1], ["Active", BOOL], ["Descr", S(80)], ["ChangedBy", S(12)], ["ChangedAt", T]]],
	["WfFuncParam", [["FuncName", S(30), 1], ["ClassName", S(30), 1], ["Param", S(30), 1], ["Kind", S(1)], ["Type", S(132)],
		["Optional", BOOL], ["Fields", STR]]],
	// İzleme: sistem adımı kuyruğu (ZC_DH_WfQueue) ve örnek değişkenleri (ZC_DH_WfVar; yalnız yönetici ve akış sahibi).
	["WfQueue", [["QueueId", G, 1], ["InstId", G], ["DocId", G], ["StepId", S(10)], ["StepName", S(80)], ["Kind", S(8)], ["Round", I],
		["Status", S(1)], ["Attempts", "Edm.Byte"], ["NextAt", T], ["LastError", S(220)], ["CreatedAt", T], ["FinishedAt", T]]],
	["WfVar", [["InstId", G, 1], ["Name", S(30), 1], ["Value", STR], ["FlowOwner", S(12)]]],
	// Tasarımcıda SAP/kod adımını deneme (özel varlık ZC_DH_WfTry; Flow, Ver, Step, isteğe bağlı Vars süzgeci).
	["WfTry", [["Flow", S(10), 1], ["Ver", I, 1], ["Step", S(10), 1], ["Seq", I, 1], ["Kind", S(1)], ["Name", S(255)], ["Value", STR],
		["MsgType", S(1)], ["Vars", S(1333)]]]
];
const COMPLEX = {
	WfIssue: [["Severity", S(1)], ["Msgno", S(3)], ["StepId", S(10)], ["Message", S(220)]],
	WfGraph: [["Graph", STR]]
};
const P = (name, type) => `<Parameter Name="${name}" Type="${type}"/>`;
const it = (set, coll) => `<Parameter Name="_it" Type="${coll ? "Collection(" : ""}${NS}.${set}Type${coll ? ")" : ""}" Nullable="false"/>`;
const self = (set) => `<ReturnType Type="${NS}.${set}Type" Nullable="false"/>`;
const OPS = [
	`<Action Name="saveGraph" IsBound="true" EntitySetPath="_it">${it("Flow")}${P("Graph", STR)}${self("Flow")}</Action>`,
	`<Action Name="publish" IsBound="true" EntitySetPath="_it">${it("Flow")}${self("Flow")}</Action>`,
	`<Action Name="copy" IsBound="true" EntitySetPath="_it">${it("Flow")}${P("NewId", S(10))}${P("Name", S(80))}${self("Flow")}</Action>`,
	`<Function Name="validate" IsBound="true">${it("Flow")}<ReturnType Type="Collection(${NS}.WfIssue)" Nullable="false"/></Function>`,
	`<Function Name="getGraph" IsBound="true">${it("Flow")}<ReturnType Type="${NS}.WfGraph" Nullable="false"/></Function>`,
	`<Action Name="decide" IsBound="true" EntitySetPath="_it">${it("Task")}${P("Decision", S(1))}${P("Note", STR)}${self("Task")}</Action>`,
	`<Action Name="forward" IsBound="true" EntitySetPath="_it">${it("Task")}${P("ToUser", S(12))}${self("Task")}</Action>`,
	`<Action Name="remind" IsBound="true" EntitySetPath="_it">${it("FlowInstance")}${self("FlowInstance")}</Action>`,
	`<Action Name="reassign" IsBound="true" EntitySetPath="_it">${it("FlowInstance")}${P("ToUser", S(12))}${self("FlowInstance")}</Action>`,
	`<Action Name="retrySystemStep" IsBound="true" EntitySetPath="_it">${it("FlowInstance")}${self("FlowInstance")}</Action>`,
	`<Action Name="skipSystemStep" IsBound="true" EntitySetPath="_it">${it("FlowInstance")}${P("Reason", S(120))}${self("FlowInstance")}</Action>`,
	`<Action Name="startFlow" IsBound="true">${it("FlowInstance", true)}${P("DocId", G)}${P("FlowId", S(10))}</Action>`
];
let types = "", sets = "";
for (const [name, props] of SETS) {
	const keys = props.filter((p) => p[2]).map((p) => `<PropertyRef Name="${p[0]}"/>`).join("");
	const body = props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"${p[2] ? ' Nullable="false"' : ""}/>`).join("");
	types += `<EntityType Name="${name}Type"><Key>${keys}</Key>${body}</EntityType>\n`;
	sets += `<EntitySet Name="${name}" EntityType="${NS}.${name}Type"/>\n`;
}
for (const [name, props] of Object.entries(COMPLEX)) {
	types += `<ComplexType Name="${name}">${props.map((p) => `<Property Name="${p[0]}" Type="${p[1]}"/>`).join("")}</ComplexType>\n`;
}
const metadata = '<?xml version="1.0" encoding="utf-8"?>\n' +
	"<!-- Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test. -->\n" +
	'<edmx:Edmx Version="4.0" xmlns:edmx="http://docs.oasis-open.org/odata/ns/edmx">\n' +
	`<edmx:DataServices><Schema Namespace="${NS}" Alias="SAP__self" xmlns="http://docs.oasis-open.org/odata/ns/edm">\n` +
	types + OPS.join("\n") + '\n<EntityContainer Name="Container">\n' + sets + "</EntityContainer>\n" +
	"</Schema></edmx:DataServices></edmx:Edmx>\n";

// ---------------------------------------------------------------- veri (prototip)
const guid = (n) => `00000000-0000-0000-0000-${n.toString(16).padStart(12, "0")}`;
const at = (minutes) => new Date(B + minutes * 60000).toISOString().replace(".000Z", ".0000000Z");
const USERS = { DKARIMOV: "Dilshod Karimov", ARAKHIMOVA: "Aziza Rakhimova", MAYDIN: "Murat Aydın", EPETROVA: "Elena Petrova",
	BTURSUNOV: "Bekzod Tursunov", NSAIDOVA: "Nilufar Saidova", SIVANOV: "Sergey Ivanov", ZKOC: "Zeynep Koç",
	JERGASHEV: "Jasur Ergashev", OSMIRNOVA: "Olga Smirnova", SALIYEV: "Sardor Aliyev", MYUSUPOVA: "Malika Yusupova",
	[ME]: "Test Kullanıcısı" };
const UNAMES = Object.keys(USERS).filter((u) => u !== ME);
const TYPES = [["ZFI_INV", "Gelen fatura"], ["ZFI_PAY", "Ödeme belgesi"], ["ZSD_CTR", "Satış sözleşmesi"],
	["ZMM_PO", "Satınalma siparişi eki"], ["ZHR_PER", "Personel özlük belgesi"], ["ZLG_CTR", "Hukuki sözleşme"], ["ZDM_DRW", "Teknik çizim"],
	["ZEV_IN", "Gelen evrak"], ["ZEV_OUT", "Giden evrak"]];
const ROLES = [["Sistem yöneticisi"], ["Arşiv yöneticisi"], ["Birim yöneticisi"], ["Belge sorumlusu"], ["Finans onaycısı"],
	["Okuyucu"], ["Denetçi"], ["İK belge sorumlusu"], ["Akış tasarımcısı"]].map(([t], i) => ({ RoleId: guid(0xc1 + i), Text: t }));
const ROLE = { mgr: guid(0xc3), clerk: guid(0xc4), fin: guid(0xc5), hr: guid(0xc8) };

// Akış grafikleri (Task 2 JSON biçimi). WF01: tasarımcıda açık akış (D.nodes, D.edges).
const step = (id, kind, name, sub, x, y, o = {}) => ({ id, kind, name, sub, x, y, assign: "", role: "", user: "", rule: "",
	sla: 0, slaAct: "", decisions: "", form: "", settings: "", ...o });
const edge = (src, tgt, label = "", ret = false, cond = { field: "", op: "", low: "", high: "" }) => ({ src, tgt, label, ret, cond });
const WF01 = {
	steps: [
		step("n1", "start", "Belge yüklendi", "ZFI_INV · otomatik", 380, 44),
		step("n2", "task", "İndeks kontrolü", "Belge sorumlusu · belgenin birimi", 380, 130,
			{ assign: "role", role: ROLE.clerk, sla: 8, slaAct: "n", decisions: "AB", form: "edit" }),
		step("n3", "gateway", "Tutar > 50 mn UZS?", "Koşul: Tutar (WRBTR)", 380, 232),
		step("n4", "task", "Birim müdürü onayı", "Birim yöneticisi · belgenin birimi", 170, 336,
			{ assign: "unitmgr", sla: 16, slaAct: "n", decisions: "ARB", form: "ro" }),
		step("n5", "parallel", "Müdür + finans direktörü", "Paralel · ikisi de onaylamalı", 590, 336,
			{ assign: "role", role: ROLE.fin, rule: "all", sla: 24, slaAct: "d", decisions: "AR", form: "ro" }),
		step("n6", "esign", "E-imza", "Planlandı · sağlayıcı seçilecek", 380, 440, { sla: 8 }),
		step("n7", "sap", "SAP: faturayı kaydet", "BAPI_INCOMINGINVOICE_CREATE", 380, 530),
		step("n8", "end", "Arşivlendi", "Belge durumu: Arşivlendi", 380, 616)
	],
	edges: [edge("n1", "n2"), edge("n2", "n3"), edge("n3", "n4", "Hayır"),
		edge("n3", "n5", "Evet", false, { field: "WRBTR", op: "GT", low: "50000000", high: "" }),
		edge("n4", "n6"), edge("n5", "n6"), edge("n6", "n7"), edge("n7", "n8"), edge("n4", "n2", "İade", true)]
};
const WF01v2 = { steps: WF01.steps.filter((s) => s.id !== "n7"),
	edges: WF01.edges.filter((e) => e.src !== "n7" && e.tgt !== "n7").concat([edge("n6", "n8")]) };
// WF02: prototip D.flowGraphs.WF02 (screens4).
const WF02 = {
	steps: [step("s1", "start", "Sözleşme taslağı yüklendi", "ZLG_CTR · kabinetten veya SAP'den", 380, 44),
		step("s2", "review", "Hukuk incelemesi", "Online düzenleme · değişiklik izleme", 380, 132,
			{ assign: "sector", sla: 24, slaAct: "n", decisions: "AB", form: "ro",
				settings: JSON.stringify({ mode: "track", who: "Hukuk müşaviri (belgenin sektörü)" }) }),
		step("s3", "review", "Karşı taraf görüşü", "Süreli bağlantı · yorum ve öneri", 380, 226,
			{ assign: "prev", sla: 72, slaAct: "n", decisions: "AB", form: "ro",
				settings: JSON.stringify({ mode: "suggest", who: "Dış taraf (e-posta doğrulamalı)", ext: true }) }),
		step("s4", "gateway", "Açık değişiklik var mı?", "Kabul bekleyen değişiklik sayısı > 0", 380, 326),
		step("s5", "parallel", "Hukuk müdürü + finans onayı", "Paralel · ikisi de onaylamalı", 380, 428,
			{ assign: "role", role: ROLE.mgr, rule: "all", sla: 24, slaAct: "d", decisions: "AR", form: "ro" }),
		step("s6", "esign", "E-imza", "Planlandı · iki taraf imzalar", 380, 518, { sla: 48 }),
		step("s7", "final", "Nihai sürüm", "v1.0 · kilitli · PDF/A", 380, 608),
		step("s8", "end", "Kabinete dosyalandı", "Sözleşmeler / … / Ana sözleşme", 380, 690)],
	edges: [edge("s1", "s2"), edge("s2", "s3"), edge("s3", "s4"), edge("s4", "s5", "Hayır"), edge("s6", "s7"), edge("s5", "s6"),
		edge("s7", "s8"), edge("s4", "s2", "Evet: yeni tur", true, { field: "OPENCHG", op: "GT", low: "0", high: "" }),
		edge("s5", "s2", "Reddet: revizyon", true, { field: "DECISION", op: "EQ", low: "R", high: "" })]
};
const WF03 = {
	steps: [step("n1", "start", "Belge yüklendi", "ZHR_PER · otomatik", 380, 44),
		step("n2", "task", "İK doğrulaması", "İK belge sorumlusu · belgenin birimi", 380, 140,
			{ assign: "role", role: ROLE.hr, sla: 8, slaAct: "n", decisions: "ARB", form: "edit" }),
		step("n3", "end", "Doğrulandı", "Belge durumu: Arşivlendi", 380, 240)],
	edges: [edge("n1", "n2"), edge("n2", "n3")]
};
const WF05 = {
	steps: [step("n1", "start", "Evrak kaydedildi", "ZEV_IN · otomatik", 380, 44),
		step("n2", "task", "Birime havale", "Evrak birimi", 380, 140,
			{ assign: "role", role: ROLE.clerk, sla: 4, slaAct: "n", decisions: "AB", form: "edit" }),
		step("n3", "task", "Cevap yazısı", "Birim yöneticisi", 380, 240,
			{ assign: "unitmgr", sla: 48, slaAct: "n", decisions: "A", form: "ro" }),
		step("n4", "end", "Dosyalandı", "", 380, 340)],
	edges: [edge("n1", "n2"), edge("n2", "n3"), edge("n3", "n4")]
};
const WF06 = {
	steps: [step("n1", "start", "Giden evrak taslağı", "ZEV_OUT · otomatik", 380, 44),
		step("n2", "task", "Birim müdürü onayı", "Birim yöneticisi · belgenin birimi", 380, 140,
			{ assign: "unitmgr", sla: 8, slaAct: "n", decisions: "ARB", form: "ro" }),
		step("n3", "end", "Gönderildi", "", 380, 240)],
	edges: [edge("n1", "n2"), edge("n2", "n3")]
};
const WF04 = {
	steps: [step("n1", "start", "Ödeme belgesi yüklendi", "ZFI_PAY · elle", 380, 44),
		step("n2", "task", "Finans onayı", "Finans onaycısı", 380, 140,
			{ assign: "role", role: ROLE.fin, sla: 16, slaAct: "n", decisions: "AR", form: "ro" }),
		step("n3", "end", "Ödendi", "", 380, 240)],
	edges: [edge("n1", "n2"), edge("n2", "n3")]
};
// [id, sürüm, durum, ad, türler, açık, ort. sa, SLA %, değişiklik, grafik]
const FLOWS = [
	["WF01", 2, "O", "Gelen fatura onayı", "ZFI_INV", 0, 0, 0, "2026-06-02", WF01v2],
	["WF01", 3, "P", "Gelen fatura onayı", "ZFI_INV", 84, 19.6, 92.4, "2026-11-21", WF01],
	["WF02", 1, "O", "Sözleşme onayı", "ZSD_CTR,ZLG_CTR", 0, 0, 0, "2026-03-14", WF02],
	["WF02", 2, "P", "Sözleşme onayı", "ZSD_CTR,ZLG_CTR", 31, 41.2, 86.1, "2026-10-04", WF02],
	["WF03", 1, "P", "Personel belgesi doğrulama", "ZHR_PER", 22, 9.8, 97.3, "2026-09-12", WF03],
	["WF04", 1, "D", "Ödeme talimatı onayı", "ZFI_PAY", 0, 0, 0, "2026-12-02", WF04],
	["WF05", 2, "P", "Gelen evrak havale", "ZEV_IN", 42, 6.4, 94.0, "2026-11-18", WF05],
	["WF06", 1, "P", "Giden evrak onayı", "ZEV_OUT", 9, 4.1, 98.2, "2026-11-18", WF06]
];
// SAP (func dolu) ya da kod adımı: yalnız yönetici yayınlar (ZCL_DH_WF_DESIGN=>needs_admin).
const NEEDS_ADMIN = `function needsAdmin(g) {
	return (g.steps || []).some((s) => {
		if (s.kind === "code") { return true; }
		if (s.kind !== "sap") { return false; }
		try { return !!(JSON.parse(s.settings || "{}").func || "").trim(); } catch (e) { return false; }
	});
}`;
const needsAdmin = new Function(`${NEEDS_ADMIN}; return needsAdmin;`)();
const Flow = FLOWS.map(([id, ver, st, name, types, run, avg, sla, changed, g]) => ({
	FlowId: id, Ver: ver, Status: st, Name: name, Doctypes: types, Owner: "MYUSUPOVA", ChangedBy: "MYUSUPOVA",
	ChangedAt: `${changed}T09:00:00.0000000Z`, Running: run, AvgHours: avg, SlaPct: sla, NeedsAdmin: needsAdmin(g)
}));
const GRAPHS = Object.fromEntries(FLOWS.map((f) => [`${f[0]}-${f[1]}`, f[9]]));
const flowName = (id) => FLOWS.find((f) => f[0] === id)[3];
const pubVer = (id) => FLOWS.filter((f) => f[0] === id && f[2] === "P")[0][1];
const stepOf = (flow, sid) => GRAPHS[`${flow}-${pubVer(flow)}`].steps.find((s) => s.id === sid);

// SLA durumu (Ruling 8): son tarih geçti → L; geçen süre ≥ %75 → R; değilse O.
const slaState = (opened, due, now) => (due < now ? "L" : (now - opened) >= 0.75 * (due - opened) ? "R" : "O");
// Görevler (D.tasks): [görev, akış, adım, gönderen, yaş dk, son tarih dk, öncelik, belge, tür]
const DOCS = [["Fatura 2026/11-0815", "ZFI_INV"], ["SZL-2026-0219 · Buxoro Invest", "ZLG_CTR"], ["Fatura 2026/11-0799", "ZFI_INV"],
	["Fatura 2026/12-0012", "ZFI_INV"], ["İş sözleşmesi · N. Saidova", "ZHR_PER"], ["Fatura 2026/12-0031", "ZFI_INV"],
	["Kira sözleşmesi Tashkent City", "ZLG_CTR"]];
const TASKS = [["T1", "WF01", "n4", "ARAKHIMOVA", 120, 420, "H"], ["T2", "WF02", "s2", "BTURSUNOV", 300, 1440, "N"],
	["T3", "WF01", "n4", "SALIYEV", 1440, -120, "H"], ["T4", "WF01", "n2", "ARAKHIMOVA", 180, 300, "N"],
	["T5", "WF03", "n2", "NSAIDOVA", 360, 1440, "N"], ["T6", "WF01", "n5", "MAYDIN", 30, 4320, "N"],
	["T7", "WF02", "s5", "ZKOC", 2880, -1440, "H"]];
// Belge: ilk üçü ana sahte servisteki belgeler (önizleme için), diğerleri yalnız başlıkla. T2 (WF02 "Hukuk
// turu 2" incelemesi) gezginin sözleşme belgesi D5'e (SZL-2026-0219, v0.4 DOCX; M4 Belge inceleme) bağlıdır.
const docId = (i) => guid(i === 1 ? 0xd5 : i < 3 ? 0xd1 + i : 0xd10 + i);
const Task = TASKS.map(([, flow, sid, from, age, due, prio], i) => {
	const s = stepOf(flow, sid);
	return {
		TaskId: guid(0x7a00 + i), InstId: guid(0x1a00 + i), StepId: sid, StepName: s.name, StepKind: s.kind, Decisions: s.decisions,
		FlowId: flow, FlowName: flowName(flow), FlowVer: pubVer(flow), DocId: docId(i), DocTitle: DOCS[i][0], Doctype: DOCS[i][1],
		Assignee: ME, OrigAssignee: ME, FromUser: from, FromName: USERS[from], Status: "O", Prio: prio,
		OpenedAt: at(-age), DueAt: at(due), Decision: "", Note: "", DecidedAt: null, SlaState: slaState(-age, due, 0)
	};
});

// Örnekler (D.instances): görevlerin 7 örneği + 11 örnek daha. Prototip örnekleri gibi yaş > 24 sa gecikmiş.
const STEPNAMES = [["WF01", "n2"], ["WF01", "n4"], ["WF01", "n5"], ["WF02", "s2"], ["WF03", "n2"], ["WF02", "s5"]];
const FlowInstance = [], WfLog = [];
const USER_KINDS = ["task", "parallel", "review"];
/** Başlangıçtan hedef adıma en kısa yol (iade kenarları hariç), adım nesneleri. */
function pathTo(g, target) {
	const start = g.steps.find((s) => s.kind === "start").id;
	const prev = { [start]: null }, queue = [start];
	while (queue.length) {
		const id = queue.shift();
		if (id === target) { break; }
		g.edges.filter((e) => e.src === id && !e.ret && !(e.tgt in prev)).forEach((e) => { prev[e.tgt] = id; queue.push(e.tgt); });
	}
	const ids = [];
	for (let id = target; id; id = prev[id]) { ids.unshift(id); }
	return ids.map((id) => g.steps.find((s) => s.id === id));
}
const log = (inst, no, min, sid, ev, user, detail, flow, doc) => WfLog.push({
	InstId: inst, LogNo: no, DocId: doc, FlowId: flow, LoggedAt: at(min), StepId: sid, StepName: sid ? stepOf(flow, sid).name : "",
	Event: ev, Uname: user, UserName: USERS[user] || user, Detail: detail
});
for (let k = 0; k < 18; k++) {
	const t = Task[k];
	let flow, sid, who, age, title, type;
	if (t) {
		({ FlowId: flow, StepId: sid, DocTitle: title, Doctype: type } = t);
		who = ME;
		age = Math.round((-Date.parse(t.OpenedAt) + B) / 360000) / 10 + (k % 3) * 4.5;
	} else {
		[flow, sid] = STEPNAMES[k % STEPNAMES.length];
		who = UNAMES[(k * 5) % UNAMES.length];
		age = Math.round(((k * 37) % 60 + 1.3) * 10) / 10;
		title = `${["Fatura 2026/11-0", "Satış sözleşmesi SC-2026-", "Özlük belgesi 2026-"][k % 3]}${700 + k * 7}`;
		type = ["ZFI_INV", "ZSD_CTR", "ZHR_PER"][k % 3];
	}
	const done = !t && k % 7 === 6;
	const inst = guid(0x1a00 + k), doc = t ? t.DocId : guid(0xd20 + k);
	const startedMin = -Math.round(age * 60);
	const from = t ? TASKS[k][3] : UNAMES[(k * 3) % UNAMES.length];
	FlowInstance.push({
		InstId: inst, FlowId: flow, FlowName: flowName(flow), Ver: pubVer(flow), DocId: doc, DocTitle: title, Doctype: type,
		Status: done ? "C" : "R", StepId: done ? "" : sid, StepName: done ? "" : stepOf(flow, sid).name,
		Assignee: done ? "" : who, AssigneeName: done ? "" : USERS[who], OpenTasks: done ? 0 : 1, StartedBy: from,
		StartedAt: at(startedMin), EndedAt: done ? at(-30) : null, Round: k === 1 ? 2 : 1, AgeHours: age,
		SlaState: done ? "" : age > 24 ? "L" : age > 18 ? "R" : "O"
	});
	// Geçmiş: başlangıçtan bekleyen adıma giden yol (iade olmayan kenarlar): görev adımları onaylandı,
	// koşul ve otomatik adımlar geçildi; sonra bekleyen adımın ataması.
	const g = GRAPHS[`${flow}-${pubVer(flow)}`];
	const path = pathTo(g, sid);
	log(inst, 1, startedMin, path[0].id, "START", from, "", flow, doc);
	let no = 2;
	path.slice(1, -1).forEach((s, j) => {
		const min = startedMin + 10 + j * 40;
		if (USER_KINDS.includes(s.kind)) {
			log(inst, no++, min, s.id, "ASSIGN", from, from, flow, doc);
			log(inst, no++, min + 30, s.id, "DECIDE", from, "A", flow, doc);
		} else {
			const out = g.edges.find((e) => e.src === s.id && e.tgt === path[j + 2].id);
			log(inst, no++, min, s.id, "SKIP", "", out.label, flow, doc);
		}
	});
	if (done) {
		log(inst, no++, -40, sid, "DECIDE", who, "A", flow, doc);
		log(inst, no++, -30, "", "END", "", "C", flow, doc);
	} else {
		const opened = t ? -TASKS[k][4] : startedMin + 60;
		log(inst, no++, opened, sid, "ASSIGN", who, who, flow, doc);
	}
}
const FlowKpi = [{ Id: "1", OpenCount: 137, StartedToday: 41, AvgHours: 19.6, SlaPct: 92.4, LateSteps: 23, TopLateStep: "Hukuk incelemesi" }];
const BOTTLE = [["İK doğrulaması", 18, 2, 0], ["Hukuk incelemesi", 9, 4, 9], ["Müdür + finans direktörü", 21, 6, 7],
	["Birim müdürü onayı", 38, 5, 6], ["İndeks kontrolü", 22, 1, 1]];
const FlowBottleneck = BOTTLE.map(([n, o, r, l]) => ({ StepName: n, OnTime: o, Risk: r, Late: l }));
const FlowDaily = [];
for (let i = 0; i < 30; i++) {
	FlowDaily.push({ StatDate: new Date(B - (29 - i) * 86400000).toISOString().slice(0, 10),
		Started: i % 7 > 4 ? 6 + i % 3 : 38 + (i * 7) % 15, Completed: i % 7 > 4 ? 4 + i % 2 : 35 + (i * 5) % 14 });
}
const DocTypeName = TYPES.map(([d, t]) => ({ Doctype: d, Text: t }));
// İzin listeleri ve parametreleri (ZCL_DH_WF_IFACE çıktısının örneği). Fields: yapı/tablo alanları (JSON dizi).
const WfFunc = [["BAPI_ACC_DOCUMENT_POST", "Muhasebe belgesi kaydet"], ["BAPI_INCOMINGINVOICE_CREATE", "Gelen fatura kaydet"]]
	.map(([f, d]) => ({ FuncName: f, Active: true, Descr: d, ChangedBy: "ARAKHIMOVA", ChangedAt: at(-7 * 1440) }));
const WfAction = [{ ClassName: "ZCL_DH_WF_ACT_SAMPLE", Active: true, Descr: "Örnek: iki sayıyı toplar", ChangedBy: "ARAKHIMOVA",
	ChangedAt: at(-7 * 1440) }];
const fp = (func, param, kind, type, optional, fields = []) => ({ FuncName: func, ClassName: "", Param: param, Kind: kind,
	Type: type, Optional: optional, Fields: JSON.stringify(fields) });
const RET = ["TYPE", "ID", "NUMBER", "MESSAGE", "LOG_NO", "LOG_MSG_NO", "MESSAGE_V1", "MESSAGE_V2", "MESSAGE_V3", "MESSAGE_V4",
	"PARAMETER", "ROW", "FIELD", "SYSTEM"];
const WfFuncParam = [
	fp("BAPI_ACC_DOCUMENT_POST", "DOCUMENTHEADER", "I", "BAPIACHE09", false,
		["OBJ_TYPE", "OBJ_KEY", "OBJ_SYS", "BUS_ACT", "USERNAME", "HEADER_TXT", "COMP_CODE", "DOC_DATE", "PSTNG_DATE", "FISC_YEAR",
			"FIS_PERIOD", "DOC_TYPE", "REF_DOC_NO"]),
	fp("BAPI_ACC_DOCUMENT_POST", "OBJ_TYPE", "E", "BAPIACHE09-OBJ_TYPE", true),
	fp("BAPI_ACC_DOCUMENT_POST", "OBJ_KEY", "E", "BAPIACHE09-OBJ_KEY", true),
	fp("BAPI_ACC_DOCUMENT_POST", "ACCOUNTGL", "T", "BAPIACGL09", true,
		["ITEMNO_ACC", "GL_ACCOUNT", "ITEM_TEXT", "COMP_CODE", "COSTCENTER", "PROFIT_CTR", "TAX_CODE"]),
	fp("BAPI_ACC_DOCUMENT_POST", "CURRENCYAMOUNT", "T", "BAPIACCR09", false,
		["ITEMNO_ACC", "CURR_TYPE", "CURRENCY", "AMT_DOCCUR", "EXCH_RATE"]),
	fp("BAPI_ACC_DOCUMENT_POST", "RETURN", "T", "BAPIRET2", false, RET),
	fp("BAPI_INCOMINGINVOICE_CREATE", "HEADERDATA", "I", "BAPI_INCINV_CREATE_HEADER", false,
		["INVOICE_IND", "DOC_TYPE", "DOC_DATE", "PSTNG_DATE", "REF_DOC_NO", "COMP_CODE", "DIFF_INV", "CURRENCY", "GROSS_AMOUNT"]),
	fp("BAPI_INCOMINGINVOICE_CREATE", "INVOICEDOCNUMBER", "E", "BAPI_INCINV_FLD-INV_DOC_NO", true),
	fp("BAPI_INCOMINGINVOICE_CREATE", "FISCALYEAR", "E", "BAPI_INCINV_FLD-FISC_YEAR", true),
	fp("BAPI_INCOMINGINVOICE_CREATE", "ITEMDATA", "T", "BAPI_INCINV_CREATE_ITEM", false,
		["INVOICE_DOC_ITEM", "PO_NUMBER", "PO_ITEM", "TAX_CODE", "ITEM_AMOUNT", "QUANTITY", "PO_UNIT"]),
	fp("BAPI_INCOMINGINVOICE_CREATE", "RETURN", "T", "BAPIRET2", false, RET),
	// Kod sınıfı: Kind I/O, Type S/N/D/B.
	...[["A", "I", false], ["B", "I", false], ["SUM", "O", true]].map(([p, k, o]) => ({ FuncName: "", ClassName: "ZCL_DH_WF_ACT_SAMPLE",
		Param: p, Kind: k, Type: "N", Optional: o, Fields: "[]" }))
];
// İzleme örneği (ilk açık örnek, 1. tur): kod adımı bitti, SAP adımı 3 denemede hata verdi (onError "wait").
const QI = FlowInstance[0];
const WfQueue = [
	{ QueueId: guid(0x9a01), InstId: QI.InstId, DocId: QI.DocId, StepId: "c1", StepName: "Tutarı hesapla", Kind: "code", Round: 1,
		Status: "D", Attempts: 1, NextAt: null, LastError: "", CreatedAt: at(-90), FinishedAt: at(-89) },
	{ QueueId: guid(0x9a02), InstId: QI.InstId, DocId: QI.DocId, StepId: "s1", StepName: "Muhasebe kaydı", Kind: "sap", Round: 1,
		Status: "E", Attempts: 3, NextAt: null, LastError: "BAPI_ACC_DOCUMENT_POST: RW 609 Belge dengesiz", CreatedAt: at(-60),
		FinishedAt: at(-20) }
];
const WfVar = [["ONAY", "TRUE"], ["TUTAR", "1250.5"], ["VADE", "20261231"]].map(([n, v]) => ({ InstId: QI.InstId, Name: n, Value: v,
	FlowOwner: "ARAKHIMOVA" }));
const DATA = { Flow, Task, FlowInstance, WfLog, Subst: [], FlowKpi, FlowBottleneck, FlowDaily, DocTypeName, RoleName: ROLES,
	UserName: Object.entries(USERS).map(([u, n]) => ({ Uname: u, Name: n })), WfFunc, WfAction, WfFuncParam, WfQueue, WfVar, WfTry: [] };

// ---------------------------------------------------------------- yazım
rmSync(OUT, { recursive: true, force: true });
mkdirSync(join(OUT, "data"), { recursive: true });
writeFileSync(join(OUT, "metadata.xml"), metadata);
for (const [name, rows] of Object.entries(DATA)) {
	writeFileSync(join(OUT, "data", `${name}.json`), JSON.stringify(rows, null, 1) + "\n");
}
writeFileSync(join(OUT, "data", "graphs.json"), JSON.stringify(GRAPHS, null, 1) + "\n");

const HEAD = "// Üretildi: ui/scripts/wf-mock.mjs. Yalnız yerel test.\n\"use strict\";\n";
// Ortak: zaman kaydırma, hata, geçmiş kaydı.
const COMMON = HEAD + `const BASE = Date.parse("${BASE}");
const USERS = ${JSON.stringify(USERS)};
const ME = "${ME}";
// Kaydedilen grafikler (Flow.js yazar, WfTry.js okur): modül önbelleğinde ortak.
const GRAPHS = JSON.parse(JSON.stringify(require("./graphs.json")));
const shift = () => Date.now() - BASE;
const iso = (ms) => new Date(ms).toISOString().replace(/\\.(\\d{3})Z$/, ".$10000Z");
function shiftRows(rows, fields, days) {
	const d = shift();
	return rows.map((r) => {
		const o = Object.assign({}, r);
		for (const f of fields) {
			if (!o[f]) { continue; }
			o[f] = days ? new Date(Date.parse(o[f]) + Math.round(d / 86400000) * 86400000).toISOString().slice(0, 10)
				: iso(Date.parse(o[f]) + d);
		}
		return o;
	});
}
function fail(base, code, message) {
	base.throwError(message, 400, { error: { code: "ZDH_MSG/" + code, message: message } });
}
async function addLog(base, row, stepId, event, user, detail) {
	const oLog = await base.base.getEntityInterface("WfLog");
	const all = await oLog.getAllEntries();
	const no = all.filter((l) => l.InstId === row.InstId).reduce((m, l) => Math.max(m, l.LogNo), 0) + 1;
	await oLog.addEntry({ InstId: row.InstId, LogNo: no, DocId: row.DocId, FlowId: row.FlowId, LoggedAt: iso(Date.now()),
		StepId: stepId, StepName: row.StepName || "", Event: event, Uname: user, UserName: USERS[user] || user, Detail: detail });
}
module.exports = { shiftRows, fail, addLog, iso, USERS, ME, GRAPHS };
`;
writeFileSync(join(OUT, "data", "_common.js"), COMMON);

const files = {
	"Task.js": `const { shiftRows, fail, addLog, iso } = require("./_common");
const rows = require("./Task.json");
module.exports = {
	getInitialDataSet: () => shiftRows(rows, ["OpenedAt", "DueAt", "DecidedAt"]),
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		if (row.Status !== "O") { fail(this, "073", "Görev zaten kapandı"); }
		if (action.name === "decide") {
			if (["R", "B"].indexOf(data.Decision) >= 0 && !(data.Note || "").trim()) {
				fail(this, "072", "Reddet ve iade için açıklama yazın");
			}
			const patch = { Status: "D", Decision: data.Decision, Note: data.Note || "", DecidedAt: iso(Date.now()) };
			await this.base.updateEntry(keys, patch);
			await addLog(this, row, row.StepId, "DECIDE", row.Assignee, (data.Decision + " " + (data.Note || "")).trim());
			return Object.assign({}, row, patch);
		}
		if (action.name === "forward") {
			if (!data.ToUser || data.ToUser === row.Assignee) { fail(this, "011", "Devredilecek kişi geçersiz: " + (data.ToUser || "")); }
			const patch = { Status: "D", Decision: "F", DecidedAt: iso(Date.now()) };
			await this.base.updateEntry(keys, patch);
			await addLog(this, row, row.StepId, "FORWARD", row.Assignee, row.Assignee + ">" + data.ToUser);
			return Object.assign({}, row, patch);
		}
		return data;
	}
};
`,
	"FlowInstance.js": `const { shiftRows, fail, addLog, iso, USERS, ME } = require("./_common");
const rows = require("./FlowInstance.json");
const GRAPHS = require("./graphs.json");
module.exports = {
	getInitialDataSet: () => shiftRows(rows, ["StartedAt", "EndedAt"]),
	async executeAction(action, data, keys) {
		if (action.name === "startFlow") {
			const all = await this.base.getAllEntries();
			if (all.some((r) => r.DocId === data.DocId && r.Status === "R")) { fail(this, "089", "Belgenin açık akışı var"); }
			const oFlow = await this.base.getEntityInterface("Flow");
			const flows = (await oFlow.getAllEntries()).filter((f) => f.FlowId === data.FlowId && f.Status === "P");
			if (!flows.length) { fail(this, "075", "Akış " + data.FlowId + " yayında değil"); }
			const inst = "00000000-0000-0000-0001-" + String(all.length + 1).padStart(12, "0");
			const g = GRAPHS[flows[0].FlowId + "-" + flows[0].Ver];
			const start = g.steps.find((s) => s.kind === "start");
			const first = g.steps.find((s) => s.id === g.edges.find((e) => e.src === start.id).tgt);
			const row = { InstId: inst, FlowId: data.FlowId, FlowName: flows[0].Name, Ver: flows[0].Ver, DocId: data.DocId, DocTitle: "",
				Doctype: "", Status: "R", StepId: first.id, StepName: first.name, Assignee: ME, AssigneeName: USERS[ME], OpenTasks: 1,
				StartedBy: ME, StartedAt: iso(Date.now()), EndedAt: null, Round: 1, AgeHours: 0, SlaState: "O" };
			await this.base.addEntry(row);
			await addLog(this, Object.assign({}, row, { StepName: start.name }), start.id, "START", ME, "");
			return null;
		}
		const [row] = await this.base.fetchEntries(keys);
		if (action.name === "remind") {
			await addLog(this, row, row.StepId, "REMIND", ME, row.Assignee);
			return row;
		}
		if (action.name === "reassign") {
			if (!data.ToUser) { fail(this, "011", "Devredilecek kişi geçersiz"); }
			const patch = { Assignee: data.ToUser, AssigneeName: USERS[data.ToUser] || data.ToUser };
			await this.base.updateEntry(keys, patch);
			await addLog(this, row, row.StepId, "FORWARD", ME, row.Assignee + ">" + data.ToUser);
			return Object.assign({}, row, patch);
		}
		if (action.name === "retrySystemStep" || action.name === "skipSystemStep") {
			// Arka uç kuralının özeti: örneğin güncel turundaki son kuyruk satırı E olmalı (190); atlama gerekçe ister (191).
			if (action.name === "skipSystemStep" && !(data.Reason || "").trim()) { fail(this, "191", "Adımı atlamak için gerekçe zorunlu"); }
			const oQueue = await this.base.getEntityInterface("WfQueue");
			const last = (await oQueue.getAllEntries()).filter((q) => q.InstId === row.InstId && q.Round === row.Round)
				.sort((a, b) => (a.CreatedAt < b.CreatedAt ? 1 : -1))[0];
			if (row.Status !== "R" || !last || last.Status !== "E") { fail(this, "190", "Sistem adımı hata ya da bekleme durumunda değil"); }
			if (action.name === "retrySystemStep") {
				// Başka kümenin arayüzü satırı verilenle değiştirir (birleştirmez): tüm satır gönderilir.
				await oQueue.updateEntry({ QueueId: last.QueueId }, Object.assign({}, last, { Status: "W", Attempts: 0, NextAt: iso(Date.now()), FinishedAt: null }));
				await addLog(this, row, last.StepId, "SYSRETRY", ME, "");
			} else {
				await oQueue.updateEntry({ QueueId: last.QueueId }, Object.assign({}, last, { Status: "S", FinishedAt: iso(Date.now()) }));
				await addLog(this, row, last.StepId, "SYSSKIP", ME, data.Reason.trim());
			}
			return row;
		}
		return data;
	}
};
`,
	"WfLog.js": `const { shiftRows } = require("./_common");
const rows = require("./WfLog.json");
module.exports = { getInitialDataSet: () => shiftRows(rows, ["LoggedAt"]) };
`,
	"FlowDaily.js": `const { shiftRows } = require("./_common");
const rows = require("./FlowDaily.json");
module.exports = { getInitialDataSet: () => shiftRows(rows, ["StatDate"], true) };
`,
	// Doğrulama: arka uç ZCL_DH_WF_VALIDATE kurallarının özeti (079–086).
	"Flow.js": `const { fail, iso, ME, GRAPHS } = require("./_common");
const rows = require("./Flow.json");
${NEEDS_ADMIN}
const empty = () => ({ steps: [
	{ id: "n1", kind: "start", name: "Başlangıç", sub: "", x: 380, y: 44, assign: "", role: "", user: "", rule: "", sla: 0, slaAct: "", decisions: "", form: "", settings: "" },
	{ id: "n2", kind: "end", name: "Bitiş", sub: "", x: 380, y: 200, assign: "", role: "", user: "", rule: "", sla: 0, slaAct: "", decisions: "", form: "", settings: "" }],
	edges: [{ src: "n1", tgt: "n2", label: "", ret: false, cond: { field: "", op: "", low: "", high: "" } }] });
function issues(g) {
	const out = [];
	const add = (sev, no, id, msg) => out.push({ Severity: sev, Msgno: no, StepId: id, Message: msg });
	const starts = g.steps.filter((s) => s.kind === "start");
	if (starts.length !== 1) { add("E", "079", "", "Akışta tek bir başlangıç adımı olmalı"); }
	if (!g.steps.some((s) => s.kind === "end")) { add("E", "080", "", "Akışta bitiş adımı yok"); }
	for (const s of g.steps) {
		if (s.kind !== "end" && !g.edges.some((e) => e.src === s.id)) { add("E", "081", s.id, s.name + " adımının çıkışı yok"); }
		if (["task", "parallel", "review"].indexOf(s.kind) >= 0 && !s.assign) { add("E", "084", s.id, s.name + " adımının ataması yok"); }
		if (["sap", "timer", "sub"].indexOf(s.kind) >= 0) { add("W", "086", s.id, s.name + " adımı henüz çalıştırılamaz, atlanır"); }
	}
	const seen = new Set(starts.map((s) => s.id)), todo = [...seen];
	while (todo.length) { const id = todo.pop(); g.edges.filter((e) => e.src === id).forEach((e) => { if (!seen.has(e.tgt)) { seen.add(e.tgt); todo.push(e.tgt); } }); }
	g.steps.filter((s) => !seen.has(s.id)).forEach((s) => add("E", "082", s.id, s.name + " adımına başlangıçtan ulaşılamıyor"));
	return out;
}
module.exports = {
	getInitialDataSet: () => JSON.parse(JSON.stringify(rows)),
	async addEntry(entry) {
		const all = await this.base.getAllEntries();
		if (all.some((r) => r.FlowId === entry.FlowId)) { fail(this, "094", "Akış " + entry.FlowId + " zaten var"); }
		GRAPHS[entry.FlowId + "-1"] = empty();
		return this.base.addEntry(Object.assign(entry, { Ver: 1, Status: "D", Owner: ME, ChangedBy: ME, ChangedAt: iso(Date.now()),
			Running: 0, AvgHours: 0, SlaPct: 0, NeedsAdmin: false }));
	},
	async executeAction(action, data, keys) {
		const [row] = await this.base.fetchEntries(keys);
		const all = await this.base.getAllEntries();
		const versions = all.filter((r) => r.FlowId === row.FlowId).sort((a, b) => a.Ver - b.Ver);
		const latest = versions[versions.length - 1];
		const key = (r) => r.FlowId + "-" + r.Ver;
		switch (action.name) {
			case "getGraph":
				return { Graph: JSON.stringify(GRAPHS[key(row)] || empty()) };
			case "validate":
				return issues(GRAPHS[key(row)] || empty());
			case "saveGraph": {
				const g = JSON.parse(data.Graph);
				if (latest.Status === "D") {
					GRAPHS[key(latest)] = g;
					const patch = { ChangedBy: ME, ChangedAt: iso(Date.now()), NeedsAdmin: needsAdmin(g) };
					await this.base.updateEntry({ FlowId: latest.FlowId, Ver: latest.Ver }, patch);
					return Object.assign({}, latest, patch);
				}
				const draft = Object.assign({}, latest, { Ver: latest.Ver + 1, Status: "D", ChangedBy: ME, ChangedAt: iso(Date.now()),
					Running: 0, AvgHours: 0, SlaPct: 0, NeedsAdmin: needsAdmin(g) });
				GRAPHS[key(draft)] = g;
				await this.base.addEntry(draft);
				return draft;
			}
			case "publish": {
				if (latest.Status !== "D") { fail(this, "095", "Akış " + row.FlowId + " için yayınlanacak taslak yok"); }
				const err = issues(GRAPHS[key(latest)] || empty()).filter((i) => i.Severity === "E");
				if (err.length) { fail(this, err[0].Msgno, err[0].Message); }
				for (const v of versions.filter((r) => r.Status === "P")) {
					await this.base.updateEntry({ FlowId: v.FlowId, Ver: v.Ver }, { Status: "O" });
				}
				await this.base.updateEntry({ FlowId: latest.FlowId, Ver: latest.Ver }, { Status: "P", ChangedBy: ME, ChangedAt: iso(Date.now()) });
				return Object.assign({}, latest, { Status: "P" });
			}
			case "copy": {
				if (all.some((r) => r.FlowId === data.NewId)) { fail(this, "094", "Akış " + data.NewId + " zaten var"); }
				const copy = Object.assign({}, row, { FlowId: data.NewId, Ver: 1, Status: "D", Name: data.Name || row.Name, Owner: ME,
					ChangedBy: ME, ChangedAt: iso(Date.now()), Running: 0, AvgHours: 0, SlaPct: 0 });
				GRAPHS[key(copy)] = JSON.parse(JSON.stringify(GRAPHS[key(row)] || empty()));
				await this.base.addEntry(copy);
				return copy;
			}
			default:
				return data;
		}
	}
};
`,
	// Deneme: arka uç ZCL_DH_WF_TRY_Q'nun örneği. Kod adımı ZCL_DH_WF_ACT_SAMPLE (SUM = A + B; girdi ifadesi
	// sayı, 'metin' ya da değişken adı); SAP adımı BAPI_ACC_DOCUMENT_POST RETURN E (RW 609), diğerleri belge numarası.
	"WfTry.js": `const { GRAPHS } = require("./_common");
function filterOf(url) {
	const u = decodeURIComponent(String(url || "").replace(/\\+/g, " "));
	const f = {};
	for (const k of ["Flow", "Step", "Vars"]) {
		const m = new RegExp(k + " eq '((?:[^']|'')*)'").exec(u);
		if (m) { f[k] = m[1].replace(/''/g, "'"); }
	}
	const v = /Ver eq (\\d+)/.exec(u);
	if (v) { f.Ver = Number(v[1]); }
	return f;
}
function lines(f) {
	const E = (t) => ({ Kind: "E", Name: "", Value: t, MsgType: "E" });
	const g = GRAPHS[f.Flow + "-" + f.Ver];
	const s = g && g.steps.find((x) => x.id === f.Step);
	if (!s || (s.kind !== "sap" && s.kind !== "code")) { return [E("Step " + f.Step + " is not a saved SAP or code step")]; }
	let set = {};
	try { set = JSON.parse(s.settings || "{}"); } catch (e) { set = {}; }
	const vars = {};
	(g.vars || []).forEach((v) => { vars[String(v.name).toUpperCase()] = v.init || ""; });
	try {
		// Ara katman (test/middleware/siblingApps.js) süzgeçteki " karakterini ″ yapar.
		const given = JSON.parse((f.Vars || "{}").replace(/\u2033/g, "\\""));
		Object.keys(given).forEach((k) => { if (vars[k.toUpperCase()] !== undefined) { vars[k.toUpperCase()] = String(given[k]); } });
	} catch (e) { return [E("System step failed: Vars")]; }
	const before = Object.assign({}, vars);
	const val = (expr) => {
		const t = String(expr || "").trim();
		if (/^'.*'$/.test(t)) { return t.slice(1, -1); }
		return vars[t.toUpperCase()] !== undefined ? vars[t.toUpperCase()] : t;
	};
	const out = [], msgs = [];
	let ok = true, error = "", target;
	if (s.kind === "code") {
		target = set["class"] || "";
		if (target !== "ZCL_DH_WF_ACT_SAMPLE") {
			ok = false;
			error = "Class " + target + " is not on the allow list or does not implement ZIF_DH_WF_ACTION";
		} else {
			const inp = {};
			(set["in"] || []).forEach((m) => { inp[m.param] = Number(val(m.expr)) || 0; });
			const sum = String((inp.A || 0) + (inp.B || 0));
			out.push({ Kind: "O", Name: "SUM", Value: sum });
			(set.out || []).forEach((m) => { if (m.param === "SUM" && m["var"] && vars[m["var"]] !== undefined) { vars[m["var"]] = sum; } });
		}
	} else {
		target = set.func || "";
		if (target === "BAPI_ACC_DOCUMENT_POST") {
			ok = false;
			error = "RW 609 Belge dengesiz (örnek)";
			msgs.push({ Kind: "R", Name: "E", Value: error, MsgType: "E" });
		} else {
			msgs.push({ Kind: "R", Name: "S", Value: "Belge 5105600123 kaydedildi (örnek)", MsgType: "S" });
			(set.out || []).forEach((m) => {
				const n = m.param + (m.field ? "-" + m.field : "");
				out.push({ Kind: "O", Name: n, Value: "5105600123" });
				if (m["var"] && vars[m["var"]] !== undefined) { vars[m["var"]] = "5105600123"; }
			});
		}
	}
	const after = ok ? vars : Object.assign({}, before);
	if (!ok && set.returnVar && after[set.returnVar] !== undefined) { after[set.returnVar] = error; }
	return [{ Kind: "S", Name: target, Value: ok ? "" : error, MsgType: ok ? "S" : "E" }].concat(ok ? [] : [E(error)], out, msgs,
		Object.keys(after).map((k) => ({ Kind: "V", Name: k, Value: after[k], MsgType: "" })));
}
module.exports = {
	getInitialDataSet: () => [],
	async getAllEntries(odataRequest) {
		const f = filterOf(odataRequest && odataRequest.url);
		if (!f.Flow || !f.Ver || !f.Step) { return []; }
		return lines(f).map((l, i) => Object.assign({ Flow: f.Flow, Ver: f.Ver, Step: f.Step, Seq: i + 1, Vars: f.Vars || "" }, l));
	}
};
`,
	"Subst.js": `const { fail } = require("./_common");
module.exports = {
	getInitialDataSet: () => [],
	async addEntry(entry) {
		if (!entry.Subst || entry.Subst === entry.Uname) { fail(this, "090", "Vekil kendisi olamaz"); }
		if (entry.DateTo && entry.DateTo < entry.DateFrom) { fail(this, "011", "Bitiş tarihi başlangıçtan önce olamaz"); }
		return this.base.addEntry(entry);
	}
};
`
};
for (const [name, body] of Object.entries(files)) {
	writeFileSync(join(OUT, "data", name), HEAD + body);
}
console.log(`${OUT} yazıldı (${Object.keys(DATA).length} küme)`);
