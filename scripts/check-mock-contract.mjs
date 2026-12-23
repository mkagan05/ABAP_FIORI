// Sahte servis sözleşmesi: ui/*/webapp/localService/**/metadata.xml ile gerçek $metadata'yı üretecek ABAP
// kaynaklarını (servis tanımı → CDS → BDEF → soyut varlık → tablo/veri öğesi) durağan olarak karşılaştırır.
// (a) sahtede var, arka uçta yok → çıkış 1;  (b) arka uçta var, sahtede yok;  (c) tip farkı (düşük güven);
// (x) yolda görülen arka uç tutarsızlığı.  Kullanım: node scripts/check-mock-contract.mjs [a] [b] [c] [x]
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = fileURLToPath(new URL("..", import.meta.url));
const files = [];
const walk = (d) => readdirSync(d).forEach((f) => {
  if (f === "node_modules") { return; }
  const p = join(d, f);
  statSync(p).isDirectory() ? walk(p) : files.push(p);
});
walk(join(ROOT, "abap/src"));
walk(join(ROOT, "ui"));
const read = (p) => readFileSync(p, "utf8");
const lc = (s) => s.toLowerCase();

// ---------- ortak ayrıştırma yardımcıları ----------
const strip = (s) => s.replace(/'(?:[^'\n]|'')*'|\/\*[\s\S]*?\*\/|\/\/[^\n]*|--[^\n]*/g, (m) => (m[0] === "'" ? m : " "));
function closing(s, open) { // s[open] bir açılış ayracı → eşleşen kapanışın konumu
  let d = 0, q = false;
  for (let i = open; i < s.length; i++) {
    const c = s[i];
    if (q) { q = c !== "'"; continue; }
    if (c === "'") { q = true; } else if ("([{".includes(c)) { d++; } else if (")]}".includes(c) && --d === 0) { return i; }
  }
  return s.length;
}
function split(s, sep) { // ayraç derinliği 0 iken ve dize dışında böl
  const out = [];
  let d = 0, q = false, cur = "";
  for (const c of s) {
    if (q) { q = c !== "'"; } else if (c === "'") { q = true; } else if ("([{".includes(c)) { d++; } else if (")]}".includes(c)) { d--; }
    if (!q && d === 0 && c === sep) { out.push(cur); cur = ""; } else { cur += c; }
  }
  out.push(cur);
  return out.map((x) => x.trim()).filter(Boolean);
}

// ---------- DDIC: tablo, veri öğesi, alan ----------
const tag = (x, t) => new RegExp(`<${t}>([^<]*)</${t}>`).exec(x)?.[1];
const ddic = (x) => ({ roll: tag(x, "ROLLNAME"), dom: tag(x, "DOMNAME"), dt: tag(x, "DATATYPE"), len: +(tag(x, "LENG") || 0) });
const TABL = new Map(), DTEL = new Map(), DOMA = new Map();
for (const p of files) {
  if (p.endsWith(".tabl.xml")) {
    const x = read(p);
    TABL.set(tag(x, "TABNAME"), new Map([...x.matchAll(/<DD03P>([\s\S]*?)<\/DD03P>/g)].map((m) => [tag(m[1], "FIELDNAME"), ddic(m[1])])));
  } else if (p.endsWith(".dtel.xml")) {
    const x = read(p);
    DTEL.set(tag(x, "ROLLNAME"), ddic(x.replace(/<ROLLNAME>[^<]*<\/ROLLNAME>/, "")));
  } else if (p.endsWith(".doma.xml")) {
    const x = /<DD01V>([\s\S]*?)<\/DD01V>/.exec(read(p))[1];
    DOMA.set(tag(x, "DOMNAME"), ddic(x));
  }
}
const std = (dt, len, dom) => ({ dt, len, dom });
const STD = { // depoda olmayan SAP standart veri öğeleri
  MANDT: std("CLNT", 3), SYUNAME: std("CHAR", 12), UNAME: std("CHAR", 12), XUBNAME: std("CHAR", 12), USNAM: std("CHAR", 12),
  TIMESTAMPL: std("DEC", 21, "TZNTSTMPL"), TIMESTAMP: std("DEC", 15, "TZNTSTMPS"), TZNTSTMPL: std("DEC", 21, "TZNTSTMPL"),
  TZNTSTMPS: std("DEC", 15, "TZNTSTMPS"), ABP_CREATION_TSTMPL: std("DEC", 21, "TZNTSTMPL"),
  ABP_LASTCHANGE_TSTMPL: std("DEC", 21, "TZNTSTMPL"), ABP_LOCINST_LASTCHANGE_TSTMPL: std("DEC", 21, "TZNTSTMPL"),
  ABAP_BOOLEAN: std("CHAR", 1, "ABAP_BOOLEAN"), ABAP_BOOL: std("CHAR", 1, "ABAP_BOOL"), XFELD: std("CHAR", 1, "XFELD"),
  BOOLE_D: std("CHAR", 1, "BOOLE"), FLAG: std("CHAR", 1, "FLAG"), SYSUUID_X16: std("RAW", 16), SYSUUID_C32: std("CHAR", 32),
  SYSUUID_C36: std("CHAR", 36), SYSUUID_C22: std("CHAR", 22), SYMSGNO: std("NUMC", 3), SPRAS: std("LANG", 1),
  LANGU: std("LANG", 1), SYLANGU: std("LANG", 1), SYDATUM: std("DATS", 8), DATUM: std("DATS", 8), DATS: std("DATS", 8),
  SYUZEIT: std("TIMS", 6), UZEIT: std("TIMS", 6), INT1: std("INT1"), INT2: std("INT2"), INT4: std("INT4"), INT8: std("INT8"),
  AD_NAMTEXT: std("CHAR", 80), AD_SMTPADR: std("CHAR", 241), BAPI_MSG: std("CHAR", 220), STRING: std("STRG"), XSTRING: std("RSTR"),
};
function dtel(n) {
  const d = DTEL.get(n.toUpperCase());
  if (!d) { return STD[n.toUpperCase()] || null; }
  return d.dom ? { ...(DOMA.get(d.dom) || STD[d.dom] || {}), dom: d.dom } : d;
}
function typeOfName(t) { // "abap.char( 10 )" | veri öğesi adı
  const m = /^abap\.(\w+)(?:\((\d+)(?:,\d+)?\))?/i.exec(t.replace(/\s+/g, ""));
  return m ? { dt: m[1].toUpperCase(), len: +(m[2] || 0) } : dtel(/^\w+/.exec(t)?.[0] || "");
}
const BOOL = new Set(["ABAP_BOOLEAN", "ABAP_BOOL", "XFELD", "BOOLE", "BOOLEAN", "FLAG", "XSDBOOLEAN"]);
const EDM = {
  CHAR: "String", SSTR: "String", SSTRING: "String", STRG: "String", STRING: "String", CLNT: "String", LANG: "String", CUKY: "String",
  UNIT: "String", NUMC: "String", ACCP: "String", INT1: "Byte", INT2: "Int16", INT4: "Int32", INT8: "Int64", DEC: "Decimal",
  CURR: "Decimal", QUAN: "Decimal", FLTP: "Double", DATS: "Date", DATN: "Date", TIMS: "TimeOfDay", TIMN: "TimeOfDay",
  UTCL: "DateTimeOffset", UTCLONG: "DateTimeOffset", RSTR: "Binary", RAWSTRING: "Binary", LRAW: "Binary",
};
function edm(t) {
  if (!t || !t.dt) { return null; }
  if (BOOL.has(t.dom)) { return "Edm.Boolean"; }
  if (/^TZNTSTMP/.test(t.dom || "")) { return "Edm.DateTimeOffset"; }
  if (t.dt === "RAW") { return t.len === 16 ? "Edm.Guid" : "Edm.Binary"; }
  return EDM[t.dt] ? `Edm.${EDM[t.dt]}` : null;
}
const abapName = (t) => (t.dom ? `${t.dt} (domain ${t.dom})` : `${t.dt}${t.len ? `(${t.len})` : ""}`);

// ---------- CDS ----------
const CDS = new Map();
function parseCds(src) {
  const s = strip(src);
  const m = /\bdefine\s+(?:root\s+)?(view|custom|abstract)(?:\s+entity)?\s+(\w+)/i.exec(s);
  if (!m) { return null; }
  const kind = lc(m[1]), open = s.indexOf("{", m.index), head = s.slice(m.index + m[0].length, open);
  const sources = new Map(), order = [], assocs = new Map();
  for (const x of head.matchAll(/\b(?:from|join|projection\s+on)\s+(\w+)(?:\s+as\s+(\w+))?/gi)) {
    sources.set(lc(x[2] || x[1]), x[1]);
    order.push(x[1]);
  }
  const addAssoc = (name, card, target) => assocs.set(lc(name), { target, many: /\*/.test(card || "") });
  for (const x of head.matchAll(/\b(?:association|composition)\s*(\[[^\]]*\])?\s*(?:to|of)\s+(?:parent\s+)?(\w+)\s+as\s+(\w+)/gi)) {
    addAssoc(x[3], x[1], x[2]);
  }
  const elements = [];
  for (let e of split(s.slice(open + 1, closing(s, open)), kind === "view" ? "," : ";")) {
    const annos = {};
    for (let a; (a = /^@<?\s*([\w.]+)\s*(:\s*)?/.exec(e));) { // baştaki ek açıklamalar
      let i = a[0].length;
      if (a[2]) { i = "{[".includes(e[i]) ? closing(e, i) + 1 : e[i] === "'" ? e.indexOf("'", i + 1) + 1 : i + /^\S*/.exec(e.slice(i))[0].length; }
      annos[a[1]] = e.slice(a[0].length, i);
      e = e.slice(i).trim();
    }
    const el = { key: false, virtual: false, annos };
    e = e.replace(/^key\s+/i, () => { el.key = true; return ""; }).replace(/^virtual\s+/i, () => { el.virtual = true; return ""; });
    let x;
    if ((x = /^(_\w+)\s*:\s*(?:association|composition)\s*(\[[^\]]*\])?\s*(?:to|of)\s+(?:parent\s+)?(\w+)/i.exec(e))) {
      addAssoc(x[1], x[2], x[3]); // özel varlıkta ilişki
      el.name = x[1]; el.assoc = true;
    } else if ((x = /^(\w+)\s*:\s*redirected\s+to\s+(?:composition\s+child\s+|parent\s+)?(\w+)/i.exec(e))) {
      el.name = x[1]; el.assoc = true; el.redirect = x[2];
    } else if (kind !== "view" || el.virtual) {
      x = /^(\w+)\s*:\s*([\s\S]+)$/.exec(e);
      if (!x) { continue; }
      el.name = x[1]; el.type = x[2];
    } else if ((x = /^(?:\w+\.)*(_\w+)$/.exec(e))) {
      el.name = x[1]; el.assoc = true;
    } else {
      x = /^([\s\S]*?)\s+as\s+(\w+)$/i.exec(e);
      el.expr = x ? x[1].trim() : e;
      el.name = x ? x[2] : /(\w+)$/.exec(e)?.[1];
      if (!el.name) { continue; }
    }
    elements.push(el);
  }
  return { name: m[2], kind, projection: /\bprojection\s+on\b/i.test(head), base: order[0], sources, order, assocs, elements };
}
for (const p of files.filter((f) => f.endsWith(".ddls.asddls"))) {
  const e = parseCds(read(p));
  if (e) { e.file = relative(ROOT, p); CDS.set(lc(e.name), e); }
}
const cds = (n) => (n ? CDS.get(lc(n)) : undefined);
function assocOf(ent, name, depth = 0) { // ilişki tanımı: kendi başlığı, sonra kaynak görünümler
  if (!ent || depth > 6) { return null; }
  const el = ent.elements.find((e) => e.assoc && lc(e.name) === lc(name));
  const own = ent.assocs.get(lc(name));
  if (own) { return el?.redirect ? { ...own, target: el.redirect } : own; }
  for (const src of new Set(ent.order)) {
    const a = assocOf(cds(src), name, depth + 1);
    if (a) { return el?.redirect ? { ...a, target: el.redirect } : a; }
  }
  return el?.redirect ? { target: el.redirect, many: null } : null;
}
function fieldType(srcName, field, depth) {
  const ent = cds(srcName);
  if (ent) {
    const el = ent.elements.find((e) => !e.assoc && lc(e.name) === lc(field));
    return el ? elType(ent, el, depth + 1) : null;
  }
  const f = TABL.get(srcName.toUpperCase())?.get(field.toUpperCase());
  return f ? (f.roll ? dtel(f.roll) : f) : null;
}
function elType(ent, el, depth = 0) { // öğenin ABAP tipi (çıkarılabiliyorsa)
  if (depth > 8) { return null; }
  if (el.type) { return typeOfName(el.type); }
  const c = /^cast\s*\([\s\S]*\bas\s+([\w.]+(?:\s*\([^)]*\))?)\s*(?:preserving\s+type\s*)?\)$/i.exec(el.expr || "");
  if (c) { return typeOfName(c[1]); }
  if (!/^[\w.]+$/.test(el.expr || "")) { return null; }
  const path = el.expr.split("."), field = path.pop();
  if (!path.length) {
    for (const src of new Set(ent.order)) {
      const t = fieldType(src, field, depth);
      if (t) { return t; }
    }
    return null;
  }
  let src = ent.sources.get(lc(path[0])) || assocOf(ent, path[0])?.target;
  for (const seg of path.slice(1)) { src = assocOf(cds(src), seg)?.target; }
  return src ? fieldType(src, field, depth) : null;
}

// ---------- BDEF ----------
const BDEF = new Map(); // varlık adı → { projection, draft, ops, uses }
for (const p of files.filter((f) => f.endsWith(".bdef.asbdef"))) {
  const s = strip(read(p)), head = s.slice(0, s.search(/\bdefine\s+behavior\b/i));
  const projection = /^\s*projection\b/i.test(head), draft = /\b(?:with|use)\s+draft\s*;/i.test(head);
  for (const m of s.matchAll(/\bdefine\s+behavior\s+for\s+(\w+)[^{]*\{/gi)) {
    const open = m.index + m[0].length - 1, body = s.slice(open + 1, closing(s, open));
    const ops = new Map(), uses = [];
    for (const x of body.matchAll(/(?:^|[;{}])\s*((?:(?:static|internal|factory|draft|determine|repeatable|default)\s+)*)(action|function)\b\s*(?:\([^)]*\)\s*)?(\w+)([^;{]*)/gi)) {
      const mods = lc(x[1]), tail = x[4], r = /\bresult\s+(?:selective\s+)?\[([^\]]*)\]\s*(?:entity\s+)?(\$self|\w+)/i.exec(tail);
      const factory = mods.includes("factory");
      ops.set(lc(x[3]), {
        name: /\bexternal\s+'([^']+)'/i.exec(tail)?.[1] || x[3], kind: lc(x[2]), static: mods.includes("static"),
        internal: mods.includes("internal"), draft: mods.includes("draft"), param: /\bparameter\s+(\w+)/i.exec(tail)?.[1],
        result: r ? { many: /\*/.test(r[1]), type: r[2] } : factory ? { many: false, type: "$self" } : null,
      });
    }
    for (const x of body.matchAll(/\buse\s+(action|function)\s+(\w+)(?:\s+result\s+entity\s+\w+)?(?:\s+as\s+(\w+))?(?:\s+external\s+'([^']+)')?/gi)) {
      uses.push({ kind: lc(x[1]), name: x[2], as: x[4] || x[3] });
    }
    BDEF.set(lc(m[1]), { projection, draft, ops, uses, file: relative(ROOT, p) });
  }
}

// ---------- sahte $metadata ----------
function parseXml(s) {
  const root = { tag: "#", at: {}, kids: [] }, stack = [root];
  for (const m of s.matchAll(/<!--[\s\S]*?-->|<\?[\s\S]*?\?>|<(\/?)([\w:.]+)((?:\s+[\w:.]+\s*=\s*"[^"]*")*)\s*(\/?)>/g)) {
    if (!m[2]) { continue; }
    if (m[1]) { stack.pop(); continue; }
    const n = { tag: m[2].replace(/^.*:/, ""), at: Object.fromEntries([...m[3].matchAll(/([\w:.]+)\s*=\s*"([^"]*)"/g)].map((a) => [a[1], a[2]])), kids: [] };
    stack[stack.length - 1].kids.push(n);
    if (!m[4]) { stack.push(n); }
  }
  return root;
}
const find = (n, t, out = []) => { n.kids.forEach((k) => { if (k.tag === t) { out.push(k); } find(k, t, out); }); return out; };
const kids = (n, t) => n.kids.filter((k) => k.tag === t);
const short = (t) => t.replace(/^Collection\((.*)\)$/, "$1").replace(/^.*\.(?!.*\.)/, (x) => (x === "Edm." ? x : ""));
const isColl = (t) => /^Collection\(/.test(t || "");

// ---------- karşılaştırma ----------
const out = { a: new Map(), b: new Map(), c: new Map(), x: new Map() };
const say = (grp, where, text, app) => {
  const k = `${where}: ${text}`;
  out[grp].set(k, (out[grp].get(k) || new Set()).add(app));
};
const FRAMEWORK_PROPS = new Set(["IsActiveEntity", "HasActiveEntity", "HasDraftEntity"]);
const FRAMEWORK_NAVS = new Set(["DraftAdministrativeData", "SiblingEntity"]);
const DRAFT_ACTIONS = new Set(["Edit", "Activate", "Discard", "Resume", "Prepare"]);

function diffNames(grpWhere, what, mock, real, app, side = "CDS") { // mock/real: ad → herhangi bir değer
  const [where, sayA, sayB] = grpWhere;
  const realLc = new Map([...real.keys()].map((k) => [lc(k), k]));
  const mockLc = new Set([...mock.keys()].map(lc));
  for (const k of mock.keys()) {
    if (real.has(k)) { continue; }
    if (realLc.has(lc(k))) { sayA(where, `${what} ${k} differs only in case from ${side} ${realLc.get(lc(k))}`, app); } else { sayA(where, `${what} ${k} in mock, not in ${side}`, app); }
  }
  for (const k of real.keys()) {
    if (!mockLc.has(lc(k))) { sayB(where, `${what} ${k} in ${side}, not in mock`, app); }
  }
}
const A = (w, t, app) => say("a", w, t, app), B = (w, t, app) => say("b", w, t, app);
function diffTypes(where, what, mock, real, ent, app) { // mock: ad → Edm tipi, real: ad → CDS öğesi
  for (const [k, type] of mock) {
    const el = real.get(k);
    if (!el || !type || !type.startsWith("Edm.")) { continue; }
    const t = elType(ent, el), want = el.annos["Semantics.largeObject"] ? "Edm.Stream" : edm(t);
    if (want && want !== type) { say("c", where, `${what} ${k} is ${type} in mock, backend ${want} (${abapName(t)})`, app); }
  }
}
const fields = (ent) => new Map(ent.elements.filter((e) => !e.assoc).map((e) => [e.name, e]));

function effectiveOps(ent, where, app) { // izdüşüm BDEF'inin açtığı eylem ve işlevler
  const blk = BDEF.get(lc(ent.name)), ops = new Map();
  if (!blk) { return { ops, draft: false }; }
  if (!blk.projection) {
    for (const o of blk.ops.values()) { if (!o.internal) { ops.set(o.name, o); } }
    return { ops, draft: blk.draft };
  }
  const base = BDEF.get(lc(ent.base || ""));
  for (const u of blk.uses) {
    const o = base?.ops.get(lc(u.name));
    if (!o) { say("x", where, `${blk.file} uses ${u.kind} ${u.name}, not declared in base behavior ${ent.base}`, app); continue; }
    if (o.kind !== u.kind) { say("x", where, `${blk.file} uses ${u.name} as ${u.kind}, base declares ${o.kind}`, app); }
    if (o.internal) { say("x", where, `${blk.file} uses internal ${o.kind} ${u.name}`, app); }
    ops.set(u.as || o.name, o);
  }
  return { ops, draft: blk.draft };
}

function checkSchema(schema, srvName, exposed, app) {
  const ns = schema.at.Namespace, types = new Map(), setOfType = new Map();
  for (const t of [...kids(schema, "EntityType"), ...kids(schema, "ComplexType")]) {
    types.set(t.at.Name, {
      keys: find(t, "PropertyRef").map((k) => k.at.Name),
      props: new Map(kids(t, "Property").map((p) => [p.at.Name, p.at.Type])),
      navs: new Map(kids(t, "NavigationProperty").map((p) => [p.at.Name, p.at.Type])),
    });
  }
  const sets = new Map(find(schema, "EntitySet").map((s) => [s.at.Name, short(s.at.EntityType)]));
  for (const [set, type] of sets) { setOfType.set(type, set); }
  for (const s of sets.keys()) { if (!exposed.has(s)) { A(srvName, `entity set ${s} in mock, not exposed by the service definition`, app); } }
  const missing = [...exposed.keys()].filter((s) => !sets.has(s));
  if (missing.length) { B(srvName, `${missing.length} exposed entity sets not in mock (${missing.join(", ")})`, app); }
  for (const i of [...find(schema, "ActionImport"), ...find(schema, "FunctionImport")]) {
    A(srvName, `unbound ${i.tag} ${i.at.Name} in mock; RAP exposes only bound operations`, app);
  }
  const mockOps = new Map(); // tür adı → işlemler
  for (const o of [...kids(schema, "Action"), ...kids(schema, "Function")]) {
    const ps = kids(o, "Parameter"), bound = o.at.IsBound === "true" ? ps[0] : null;
    if (!bound) { A(srvName, `unbound ${lc(o.tag)} ${o.at.Name} in mock; RAP exposes only bound operations`, app); continue; }
    const type = short(bound.at.Type);
    mockOps.set(type, [...(mockOps.get(type) || []), {
      name: o.at.Name, kind: lc(o.tag), static: isColl(bound.at.Type), ret: kids(o, "ReturnType")[0]?.at.Type,
      params: new Map(ps.slice(1).map((p) => [p.at.Name, p.at.Type])),
    }]);
  }
  for (const [set, type] of sets) {
    const ent = cds(exposed.get(set)), mock = types.get(type), where = `${srvName} ${set}`;
    if (!exposed.has(set)) { continue; }
    if (!ent || !mock) { say("x", where, `CDS entity ${exposed.get(set)} or mock type ${type} not found`, app); continue; }
    if (type !== `${set}Type`) { B(where, `mock entity type is ${type}, backend generates ${set}Type`, app); }
    const { ops, draft } = effectiveOps(ent, where, app);
    // özellikler ve anahtarlar
    const real = fields(ent), mprops = new Map([...mock.props].filter(([k]) => !/^(SAP__|__)/.test(k) && !(draft && FRAMEWORK_PROPS.has(k))));
    diffNames([where, A, B], "property", mprops, real, app);
    diffTypes(where, "property", mprops, real, ent, app);
    const realKeys = new Map(ent.elements.filter((e) => e.key).map((e) => [e.name, 1]));
    if (draft) { realKeys.set("IsActiveEntity", 1); }
    diffNames([where, A, A], "key", new Map(mock.keys.map((k) => [k, 1])), realKeys, app); // eksik anahtar da ciddi
    // gezinme özellikleri: yalnız hedefi aynı serviste açılmış ilişkiler $metadata'ya girer
    const aliasOf = new Map([...exposed].map(([al, e]) => [lc(e), al])), realNavs = new Map(), hidden = new Map();
    for (const e of ent.elements.filter((x) => x.assoc)) {
      const a = assocOf(ent, e.name);
      if (a && aliasOf.has(lc(a.target))) { realNavs.set(e.name, { ...a, alias: aliasOf.get(lc(a.target)) }); } else { hidden.set(e.name, a?.target || "?"); }
    }
    for (const [k, t] of mock.navs) {
      if (draft && FRAMEWORK_NAVS.has(k)) { continue; }
      const r = realNavs.get(k);
      if (!r) {
        if (hidden.has(k)) { A(where, `navigation ${k} in mock; CDS target ${hidden.get(k)} is not exposed in ${srvName}, so it is not in $metadata`, app); }
        else if ([...realNavs.keys()].some((n) => lc(n) === lc(k))) { A(where, `navigation ${k} differs only in case from CDS`, app); }
        else { A(where, `navigation ${k} in mock, not in CDS`, app); }
        continue;
      }
      if (setOfType.get(short(t)) !== r.alias) { A(where, `navigation ${k} targets ${short(t)} in mock, backend ${r.alias}Type`, app); }
      if (r.many !== null && r.many !== isColl(t)) { A(where, `navigation ${k} is ${isColl(t) ? "a collection" : "single-valued"} in mock, backend ${r.many ? "to-many" : "to-one"}`, app); }
    }
    for (const k of realNavs.keys()) { if (!mock.navs.has(k)) { B(where, `navigation ${k} in CDS, not in mock`, app); } }
    // eylemler ve işlevler
    const mine = mockOps.get(type) || [];
    for (const o of mine) {
      const r = ops.get(o.name), w = `${where}.${o.name}`;
      if (!r) {
        if (draft && DRAFT_ACTIONS.has(o.name)) { continue; } // alt varlıklarda çerçeve eylemleri
        const near = [...ops.keys()].find((n) => lc(n) === lc(o.name));
        const base = BDEF.get(lc(ent.base || ""))?.ops.get(lc(o.name));
        A(where, near ? `${o.kind} ${o.name} differs only in case from BDEF ${near}`
          : base ? `${o.kind} ${o.name} in mock; declared in base behavior but not exposed with "use" in the projection`
            : `${o.kind} ${o.name} in mock, not in BDEF`, app);
        continue;
      }
      if (r.draft) { continue; }
      if (r.kind !== o.kind) { A(w, `mock declares ${o.kind}, BDEF ${r.kind}`, app); }
      if (r.static !== o.static) { A(w, `mock binds to ${o.static ? "collection (static)" : "entity (instance)"}, BDEF is ${r.static ? "static" : "instance"}`, app); }
      const pent = cds(r.param), pfields = pent ? fields(pent) : new Map();
      if (r.param && !pent) { say("x", w, `parameter entity ${r.param} not found in abap/src`, app); }
      if (!r.param || pent) {
        diffNames([w, A, B], "parameter", o.params, pfields, app, r.param || "BDEF (no parameter)");
        diffTypes(w, "parameter", o.params, pfields, pent, app);
      }
      if (!r.result) {
        if (o.ret) { A(w, `mock returns ${short(o.ret)}, BDEF declares no result`, app); }
      } else if (!o.ret) {
        B(w, `BDEF returns ${r.result.type}, mock returns nothing`, app);
      } else {
        if (r.result.many !== isColl(o.ret)) { A(w, `mock returns ${isColl(o.ret) ? "a collection" : "a single value"}, BDEF result [${r.result.many ? "0..*" : "1"}]`, app); }
        if (r.result.type === "$self") {
          if (short(o.ret) !== type) { A(w, `mock returns ${short(o.ret)}, BDEF result is $self (${type})`, app); }
        } else {
          const rent = cds(r.result.type), mret = types.get(short(o.ret));
          if (!rent) { say("x", w, `result entity ${r.result.type} not found in abap/src`, app); }
          else if (!mret) { A(w, `mock returns ${short(o.ret)}, BDEF result is structure ${r.result.type}`, app); }
          else {
            diffNames([w, A, B], "result field", mret.props, fields(rent), app, r.result.type);
            diffTypes(w, "result field", mret.props, fields(rent), rent, app);
          }
        }
      }
    }
    for (const [name, r] of ops) {
      if (!mine.some((o) => o.name === name) && !mine.some((o) => lc(o.name) === lc(name))) { B(where, `${r.draft ? "draft " : ""}${r.kind} ${name} in BDEF, not in mock`, app); }
    }
  }
}

const SRVD = new Map(files.filter((p) => p.endsWith(".srvd.srvdsrv")).map((p) => {
  const s = strip(read(p));
  return [lc(/define\s+service\s+(\w+)/i.exec(s)[1]), new Map([...s.matchAll(/expose\s+(\w+)(?:\s+as\s+(\w+))?/gi)].map((m) => [m[2] || m[1], m[1]]))];
}));
for (const p of files.filter((f) => /\/localService\/.*metadata\.xml$/.test(f)).sort()) {
  const app = relative(ROOT, p).split("/")[1];
  for (const schema of find(parseXml(read(p)), "Schema")) {
    const m = /^com\.sap\.gateway\.srvd\.(\w+)\.v\d+$/.exec(schema.at.Namespace || "");
    if (!m || !SRVD.has(m[1])) { continue; }
    checkSchema(schema, m[1].toUpperCase(), SRVD.get(m[1]), app);
    // sahte veri (data/<Küme>.json): $metadata'da olmayan alanı sahte sunucu yine de döndürür
    for (const [set, name] of SRVD.get(m[1])) {
      const ent = cds(name), file = p.replace(/metadata\.xml$/, `data/${set}.json`);
      if (!ent || !files.includes(file)) { continue; }
      const real = fields(ent), navs = new Set(ent.elements.filter((e) => e.assoc).map((e) => e.name));
      const rows = JSON.parse(read(file)), seen = new Set((Array.isArray(rows) ? rows : []).flatMap((r) => Object.keys(r)));
      for (const k of seen) {
        if (!real.has(k) && !navs.has(k) && !FRAMEWORK_PROPS.has(k) && !FRAMEWORK_NAVS.has(k) && !/^(@|SAP__|__)|@/.test(k)) {
          A(`${m[1].toUpperCase()} ${set}`, `mock data field ${k} (data/${set}.json), not in CDS`, app);
        }
      }
    }
  }
}

const TITLES = {
  a: "(a) in mock, not in backend - the UI may rely on something that will not exist",
  b: "(b) in backend, not in mock - harmless unless the UI needs it",
  c: "(c) type differences - lower confidence (types derived from table/data element XML)",
  x: "(x) backend inconsistencies seen while resolving",
};
const want = process.argv.slice(2).filter((g) => TITLES[g]);
for (const g of want.length ? want : Object.keys(TITLES)) {
  console.log(`\n== ${TITLES[g]}: ${out[g].size}`);
  for (const [k, apps] of [...out[g]].sort(([x], [y]) => (x < y ? -1 : 1))) { console.log(`${k}  [${[...apps].join(", ")}]`); }
}
if (out.a.size) { process.exit(1); }
