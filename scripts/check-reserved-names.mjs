// Tablo alanı ve CDS öğe adları SAP'nin ayrılmış kelime listesinde (TRESE) olmamalı.
// SAP etkinleştirmesi "X is a reserved word (choose another field name)" der; CDS'te
// COUNT gibi anahtar sözcükler ayrıştırma hatası verir. Liste: SAP'nin bu kurulumda
// işaretledikleri + yaygın SQL ayrılmış sözcükleri.
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";
const RESERVED = new Set(`
ASSIGN AT COUNT DAY EXTERNAL HOUR LABEL LAST LEVEL MODE MONTH NO OPEN PAGE PROC RESULT RULE YEAR
ADD ALL ALTER AND ANY AS ASC AVG BETWEEN BY CASE CAST CHECK COLUMN CONSTRAINT CREATE CROSS CURRENT
DATE DEFAULT DELETE DESC DISTINCT DROP ELSE END ESCAPE EXISTS FOR FOREIGN FROM FULL GRANT GROUP
HAVING IN INDEX INNER INSERT INTO IS JOIN KEY LEFT LIKE LIMIT MAX MIN MINUTE NOT NULL OF OFFSET ON
OR ORDER OUTER PRIMARY REFERENCES REVOKE RIGHT ROW ROWS SECOND SELECT SESSION SET SUM TABLE THEN
TIME TIMESTAMP TO TOP UNION UPDATE USER USING VALUES VIEW WHEN WHERE WITH ZONE`.trim().split(/\s+/));
let errors = 0;
const bad = (p, n) => { console.error(`${p}: '${n}' ayrılmış kelime; başka ad seçin`); errors++; };
const walk = (d) => readdirSync(d).forEach((f) => {
  const p = join(d, f);
  if (statSync(p).isDirectory()) return walk(p);
  const src = readFileSync(p, "utf8");
  if (p.endsWith(".tabl.xml")) {
    for (const m of src.matchAll(/<FIELDNAME>([A-Z0-9_]+)<\/FIELDNAME>/g)) if (RESERVED.has(m[1])) bad(p, m[1]);
  } else if (p.endsWith(".dcls.asdcls")) {
    // 7.57: projeksiyon görünümünün rolü yalnız "inheriting conditions from entity <temel>" olabilir
    // ("from super" yalnız redefinition rolünde geçerli).
    const ent = (/grant\s+select\s+on\s+(\w+)/i.exec(src) || [])[1];
    const ddls = ent && join(d, ent.toLowerCase() + ".ddls.asddls");
    let isProj = false;
    try { isProj = /as\s+projection\s+on/i.test(readFileSync(ddls, "utf8")); } catch (e) { /* başka klasörde */ }
    if (/inheriting\s+conditions\s+from\s+super/i.test(src) && !/redefinition/i.test(src)) {
      console.error(`${p}: "from super" redefinition ister; "from entity <temel>" kullanın`); errors++;
    }
    if (isProj && !/inheriting\s+conditions\s+from\s+entity\s+\w+/i.test(src)) {
      console.error(`${p}: projeksiyon rolü koşul içeremez; koşulu temel görünümün rolüne taşıyın`); errors++;
    }
  } else if (p.endsWith(".abap")) {
    // Her sistemde bulunmayan genel DDIC tipleri (N6, CHAR5, NUMC4 …): "Type X is unknown".
    // Yerel TYPES (TYPE c/n LENGTH n) kullanın; CHAR1 ve CHAR10 standarttır.
    const code = src.replace(/^\*.*$/gm, "").replace(/".*$/gm, "");
    for (const m of code.matchAll(/\b(?:TYPE|LIKE|CONV)\s+(n\d+|char\d+|numc\d+)\b/gi)) {
      if (!/^char(1|10)$/i.test(m[1])) { console.error(`${p}: '${m[1]}' her sistemde yok; yerel TYPES kullanın`); errors++; }
    }
    // 7.57'de olmayan RAP sözdizimi (SAP ATC, aktivasyon turları).
    for (const [re, msg] of [
      [/\bREQUEST\s+FOR\s+CHANGE\b/i, "REQUEST FOR CHANGE yok; save_modified içinde doğrudan create-/update- kullanın"],
      [/\bMAPPING\s+FROM\s+ENTITY\b/i, "MAPPING FROM ENTITY yok; alanları açıkça eşleyin"],
      [/\bMETHODS\s+cleanup\s+REDEFINITION\b/i, "with additional/unmanaged save'de CLEANUP yeniden tanımlanamaz"],
      [/\babp_behv_(auth|op_ctrl)\b/i, "ABP_BEHV_* tipi yok; zif_dh_types=>ty_behv_* kullanın"],
      [/\bMETHODS\s+lock\s+FOR\s+MODIFY\b/i, "LOCK yöntem adı kilit işleyicisine ayrılmış"],
      [/DATA\(\w+\)\s*=\s*[\w>=~-]+\([^\n]*\bIMPORTING\b[^\n]*=\s*DATA\(/i, "fonksiyonel çağrıda IMPORTING için satır içi DATA( ) yazılamaz; önce tanımlayın"],
    ]) if (re.test(code)) { console.error(`${p}: ${msg}`); errors++; }
  } else if (p.endsWith(".bdef.asbdef")) {
    // 7.57 BDEF: "Activate optimized" ve işlev seçenekleri yok; taslak eylem adları ayrılmış.
    const code = src.replace(/\/\/.*$/gm, "");
    if (/\boptimized\b/i.test(code)) { console.error(`${p}: 'optimized' 7.57'de yok`); errors++; }
    if (/\bfunction\s*\(/i.test(code)) { console.error(`${p}: işlevde seçenek listesi 7.57'de yok`); errors++; }
    for (const m of code.matchAll(/^\s*(?:static\s+)?(?:internal\s+)?action\s+(?:\([^)]*\)\s*)?(\w+)/gim)) {
      if (/^(discard|edit|activate|prepare|resume)$/i.test(m[1])) { console.error(`${p}: eylem adı '${m[1]}' taslak için ayrılmış`); errors++; }
    }
  } else if (p.endsWith(".ddls.asddls") || p.endsWith(".ddlx.asddlxs")) {
    // SAP: @EndUserText.label/quickInfo en çok 40 karakter.
    for (const m of src.matchAll(/@EndUserText\.(?:label|quickInfo)\s*:\s*'([^']*)'/g)) {
      if (m[1].length > 40) { console.error(`${p}: etiket ${m[1].length} karakter (en çok 40): '${m[1]}'`); errors++; }
    }
    // Oturum değişkeni karşılaştırmanın sol yanında olamaz ("Unexpected word $SESSION...").
    for (const m of src.matchAll(/\$session\.\w+\s*(?:=|<>|<|>)/gi)) { console.error(`${p}: '${m[0]}' sol yanda oturum değişkeni`); errors++; }
    // Projeksiyonda (7.57) coalesce ve yol üzerinde IS NULL desteklenmez: hesabı alt görünüme taşıyın.
    if (/as\s+projection\s+on/i.test(src)) {
      const body = src.replace(/\/\/.*$/gm, "");
      for (const m of body.matchAll(/\bcoalesce\s*\(|\b_\w+\.\w+\s+is\s+(?:not\s+)?null/gi)) {
        console.error(`${p}: projeksiyonda desteklenmeyen ifade '${m[0]}'`); errors++;
      }
    }
    if (!p.endsWith(".ddls.asddls")) return;
    const code = src.replace(/\/\/.*$/gm, "").replace(/\/\*[\s\S]*?\*\//g, "");
    for (const raw of code.split("\n")) {
      const l = raw.replace(/@[\w.]+\s*(:\s*(\[[^\]]*\]|\{[^}]*\}|'[^']*'|[^\s,;]+))?/g, "").trim();
      if (/\b(select|join|define)\b/i.test(l)) continue;
      const m = /^(?:key\s+)?([A-Za-z_]\w*)\s*:\s*[A-Za-z_]/i.exec(l) || /\bas\s+([A-Za-z_]\w*)\s*,?\s*$/i.exec(l);
      if (m && RESERVED.has(m[1].toUpperCase())) bad(p, m[1]);
    }
  }
});
walk("abap/src");
process.exit(errors ? 1 : 0);
