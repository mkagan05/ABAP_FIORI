# M8 — E-posta içe aktarma, CSV toplu içe aktarma, giden yazı şablonları, hukuki kilit — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prototip özellik haritasındaki dört özelliği mevcut ekranlara yerleştirip çalışır yapmak:
- hukuki kilit;
- giden yazı şablonları;
- CSV ile toplu içe aktarma;
- e-posta kutusundan içe aktarma.

**Architecture:**
- Arka uç M1–M7 kalıbıyla yazılır: üretici `tools/spec/*.py` → `python3 tools/abapgit_gen.py`; elle yazılan sınıflar `abap/src/<paket>/`.
- Hukuki kilit `ZDH_DOC` alanları, `ZCL_DH_HOLD` ve Document eylemleri olarak gelir. Silme, çöp ve imha yollarında uygulanır.
- Giden yazı şablonu `ZUI_DH_REG`'de `LetterTemplate` iş nesnesidir. Doldurma istemcide `zdh.lib/LetterFill.js` (JSZip 2.x) ile yapılır; sonuç evrakın mevcut ek yükleme yoluyla belge olur.
- CSV içe aktarma tamamen istemcidedir (`zdh.upload/model/CsvImport.js`) ve mevcut `UploadFlow.uploadOne`'u kullanır.
- E-posta: SO50 çıkışı `ZCL_DH_MAIL_INBOUND`, postayı kuyruğa yazar (`ZCL_DH_MAIL_STORE`). Kullanıcı kuyruktan Belge yükle ekranında belge oluşturur.

**Tech Stack:** ABAP 7.57 RAP + CDS, `IF_INBOUND_EXIT_BCS`; SAPUI5 1.108 OData V4; `sap/ui/thirdparty/jszip`; sap-fe-mockserver; karma QUnit + OPA.

**Spec:** `docs/superpowers/specs/2026-12-14-m8-yakalama-giden-yazi-hukuki-kilit-design.md`

## Global Constraints

- Önekler `ZDH_` / `ZCL_DH_` / `ZC_DH_` / `ZR_DH_`.
- Üretilen nesneler üreticiden (`python3 tools/abapgit_gen.py`); abaplint 0 (`npm run -s lint:abap`, mock ve sayfalama denetimleri dahil).
- Dört dil tr/en/ru/uz:
  - zdh.main: `ui/scripts/main-i18n-keys.mjs` + `node ui/scripts/main-i18n.mjs`;
  - zdh.upload ve zdh.explorer: kendi `i18n*.properties` dosyaları, Türkçe dışı karakterler `\uXXXX`.
- Doğrulama: `cd ui && npm run -s lint`; zdh.lib, zdh.main, zdh.upload, zdh.explorer karma.
- Parola, anahtar, sunucu adresi istenmez, depoya yazılmaz. E-posta alımı SO50 ile; POP/IMAP hesabı yok.
- Görünürlük ve izin arka uçta; istemci süzmesi güvenlik sayılmaz.
- Commit iletisi eki (oturum kuralı).

## Review Focus

1. **Word'ün böldüğü yer tutucu:** `{{Evrak` ve `No}}` ayrı `w:t`'lerde, ya da aynı paragrafta iki yer tutucu. İkisi de dolar, XML geçerli kalır, `&` `<` içeren değer kaçışlanır. Test: `LetterFill.qunit.js` "bölünmüş yer tutucu", "kaçış".
2. **CSV'de tırnak içinde ayırıcı ve satır sonu, BOM, `;`/`,` sezimi, boş satır.** Doğru ayrışır, boş satır yok sayılır. Test: `CsvImport.qunit.js` "tırnaklı alan", "BOM ve ayırıcı".
3. **Kilitli belgenin çöp kutusu işiyle kendiliğinden silinmesi ve saklama sonu imhası:** kilitli belge atlanır. Test: `ltcl_hold` `trash_job_skips_held`, `retention_skips_held`.
4. **Postanın alıcısı birden çok adres (kural adresi CC'de) ya da büyük/küçük harf farkı:** kural yine eşleşir. Test: `ltcl_mail_store` `match_cc_case_insensitive`.
5. **Kuyruktaki postayı ikinci kez içe aktarma ya da yok sayılmış postayı alma:** ileti 175, belge oluşmaz. Test: `ltcl_mail_store` `mark_twice_fails`.

---

### Task 1: Hukuki kilit (arka uç)

**Files:**
- Modify (spec):
  - `tools/spec/t10_doc.py` / `t13_document.py`: `ZDH_DOC` alanları `HOLD`, `HOLD_REASON`, `HOLD_BY`, `HOLD_AT`; Document `placeHold` / `releaseHold` (`ZA_DH_HoldReason { Reason : abap.char(120) }`), Document ve SearchResult projeksiyonunda `Hold`, `HoldReason`, `HoldBy`, `HoldAt`;
  - `t02_common.py`: iletiler 172–175.
- Create:
  - `abap/src/doc/zcl_dh_hold.clas.abap` + testclasses;
  - `ZCL_DH_HOLD=>check_place( iv_doc, iv_reason )`, `check_release( iv_doc, iv_reason )`, `assert_not_held( iv_doc )` (172).
- Modify:
  - `zbp_r_dh_document` locals: `move_to_trash`, `place_hold`, `release_hold`;
  - `zcl_dh_trash.clas.abap`: `request_purge`, `purge`, otomatik silme;
  - `zcl_dh_retention.clas.abap`: imha adayları;
  - `zcl_dh_auth.clas.abap`: adım 2.

**Interfaces:**
- Produces:
  - OData `Document.Hold` (Edm.Boolean), `HoldReason`, `HoldBy`, `HoldAt`;
  - bound actions `placeHold(Reason)`, `releaseHold(Reason)`;
  - `SearchResult.Hold`;
  - iletiler 172, 173, 174 (Task 2 ve 3 bunları sahte sunucuda da verir).

- [ ] **Step 1: Testler** (`zcl_dh_hold.clas.testclasses.abap`, OSQL double `ZDH_DOC`, `ZDH_DTYPE`, `ZDH_ROLE_APP` + `zcl_dh_auth=>set_admin_double`):
  - `place_needs_permission` (yönetici değil, HOLD yok → 040);
  - `place_type_not_allowed` (173);
  - `place_needs_reason` (168);
  - `place_twice` (174);
  - `release_not_held` (174);
  - `assert_not_held_raises` (172);
  - `trash_job_skips_held` (`zcl_dh_trash` purge adayları);
  - `retention_skips_held`.

  `zcl_dh_auth` testine `explain_hold_blocks_delete` (DL + kilitli → adım 2 `F`, ayrıntı `HOLD`; RD → `P`).
- [ ] **Step 2: RED** — abaplint: sınıf yok.
- [ ] **Step 3: Uygula.**
  - Denetim kaydı `HOLD` / `UNHOLD`, gerekçe ayrıntıda.
  - Eylemler `features : instance`:
    - `placeHold` yalnız `Hold = false` iken etkin;
    - `releaseHold` yalnız `Hold = true` iken etkin.
- [ ] **Step 4: GREEN** — `npm run -s lint:abap` 0.
- [ ] **Step 5: Commit** — `M8: hukuki kilit (arka uç)`.

### Task 2: Hukuki kilit (arayüz ve sahte veri)

**Files:**
- zdh.explorer:
  - `manifest.json` başlık eylemleri `placeHold` (`visible` `!%{Hold}`) ve `releaseHold` (`visible` `%{Hold} === true`);
  - `ext/controller/DocActions.js` `onPlaceHold`, `onReleaseHold` (gerekçe penceresi);
  - `ext/fragment/DocChips` "Hukuki kilit" çipi;
  - `localService` metadata + `Document.js` sahte eylemleri;
  - i18n.
- zdh.main:
  - `screens/content/Explorer.view.xml` satır çipi;
  - `screens/system` çöp kutusu satır çipi (varsa çöp ekranı);
  - `ui/scripts/content-mock.mjs` `Hold` alanı ve sahte `moveToTrash` 172;
  - `main-i18n-keys.mjs`.
- Tests:
  - explorer OPA "hukuki kilit koy, çip görünür, çöpe at 172, kilidi kaldır";
  - zdh.main OPA "gezginde kilitli belge çipi".

**Interfaces:**
- Consumes: Task 1 OData adları.
- Produces: `DocActions.holdDialog(oView, sTitleKey) → Promise<string|null>` (gerekçe; iptal null).

- [ ] **Step 1:** Testleri yaz.
- [ ] **Step 2:** RED: karma.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** GREEN: zdh.explorer + zdh.main tam paket, UI lint.
- [ ] **Step 5:** Commit — `M8: hukuki kilit (arayüz)`.

### Task 3: Giden yazı şablonu (arka uç + LetterFill)

**Files:**
- Spec `tools/spec/t20_reg.py`:
  - tablo `ZDH_LTR_TPL`;
  - `ZR_DH_LetterTpl` / `ZC_DH_LetterTpl` (`LetterTemplate`), yönetilen;
  - `create; update; delete;` genel yetki yönetici (`ZDH_APP 02`), okuma DCL'siz;
  - doğrulama `validateFile` (002, 003, 168);
  - belirleyici `setChanged`;
  - `ZUI_DH_REG` servisine `LetterTemplate`.
- Create:
  - `ui/zdh.lib/src/zdh/lib/LetterFill.js`;
  - test `ui/zdh.lib/test/zdh/lib/qunit/LetterFill.qunit.js` (testsuite'e kayıt).

**Interfaces:**
- Produces:
  - OData `LetterTemplate { TplId, Name, Descr, FileName, Content (Edm.Binary), Active, ChangedBy, ChangedAt }` (`ZUI_DH_REG`);
  - `LetterFill.fillXml(sXml, mValues) → string`;
  - `LetterFill.fill(vDocx: ArrayBuffer|Uint8Array, mValues) → Promise<Blob>` (DOCX MIME);
  - `LetterFill.values(oReg, sUserName, sOrgName) → {EvrakNo, Tarih, Alici, Konu, Ilgi, Birim, Hazirlayan}`.

- [ ] **Step 1: Testler.**
  - `LetterFill.qunit.js`:
    - "tek parça yer tutucu";
    - "bölünmüş yer tutucu" (`<w:t>{{Evrak</w:t></w:r><w:r><w:t>No}}</w:t>` → "GDN-2026-000001");
    - "iki yer tutucu bir paragrafta";
    - "kaçış" (`A & B <C>` → `A &amp; B &lt;C&gt;`);
    - "bilinmeyen yer tutucu kalır";
    - "fill docx üretir ve başlık/altbilgi de dolar" (JSZip ile kurulan küçük docx).
  - ABAP: `zbp_r_dh_lettertpl` test `validate_extension_and_size` (birim testlenebilir yardımcı `zcl_dh_letter=>check_file( iv_name, iv_size )`).
- [ ] **Step 2:** RED.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** GREEN: zdh.lib karma; abaplint 0.
- [ ] **Step 5:** Commit — `M8: giden yazı şablonu ve yer tutucu doldurma`.

### Task 4: Giden yazı şablonu (evrak ekranı)

**Files:**
- `zdh.main/webapp/screens/registry/Registry.view.xml`: formda `rgTpl` Select; başlıkta `rgTemplates` (yönetici).
- `Registry.controller.js`:
  - `_loadTemplates`;
  - `onSave`: Dir O ve şablon seçiliyse register → `LetterFill.fill` → `_upload`;
  - `onTemplates` penceresi.
- Yeni fragment `Templates.fragment.xml` (`rgDlgTpl…`):
  - liste;
  - Ekle (ad, açıklama, dosya);
  - Etkin anahtarı;
  - Sil;
  - İndir.
- `ui/scripts/reg-mock.mjs`: `LetterTemplate` (iki örnek şablon, gerçek küçük docx base64; üretici JSZip'i node'da `ui/node_modules/jszip` ile kullanır, yoksa elle kurulmuş minimal docx).
- i18n.
- OPA "şablonla giden evrak kaydedilir, ek dosya GDN numarasını taşır".

**Interfaces:** Consumes Task 3.

- [ ] **Step 1:** Testleri yaz:
  - OPA: giden formu → şablon seç → Kaydet → toast "… yazı şablondan oluşturuldu" → evrak dosyalarında `GDN-2026-… .docx`;
  - sahte sunucuda yüklenen içeriğin `word/document.xml`'i evrak numarasını içerir (OPA yardımcısı JSZip ile açar);
  - şablon penceresi: ekle/sil.
- [ ] **Step 2:** RED.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** GREEN: zdh.main tam paket, lint.
- [ ] **Step 5:** Commit — `M8: evrak ekranında şablondan giden yazı`.

### Task 5: CSV ile toplu içe aktarma

**Files:**
- Create `ui/zdh.upload/webapp/model/CsvImport.js`:
  - `parse(sText) → {header: string[], rows: string[][]}`;
  - `plan(oParsed, aFiles, mCatalog) → {rows: [{line, file, docType, title, orgId, conf, index, status: "ok"|"error", message}], ready, errors}`.
- Create `ui/zdh.upload/webapp/view/CsvImport.fragment.xml` (`csv…`).
- `Upload.view.xml`: "Toplu içe aktar" kartı.
- `Upload.controller.js`: `onCsvOpen`, `onCsvAnalyze`, `onCsvImport`.
- Tests: `test/unit/CsvImport.qunit.js` (testsuite kaydı); i18n.

**Interfaces:**
- Consumes:
  - `UploadFlow.uploadOne(oFile, oForm, oDeps)` (`askDuplicate` her zaman `{proceed:false}`);
  - `IndexForm` alan tanımları;
  - sayı ve tarih çevirisi: `zdh.upload/model/ValueFormat.js` (yeni; `ExplorerModel`'deki kural, ayrı kopya: bileşenler arası bağımlılık yok).
- Produces: `CsvImport.MAX_ROWS = 500`.

- [ ] **Step 1:** Testler:
  - "tırnaklı alan" (ayırıcı ve satır sonu içeren);
  - "BOM ve ayırıcı" (`;` ve `,`);
  - "boş satır yok sayılır";
  - "plan: dosya yok / tür bilinmiyor / birim bilinmiyor / zorunlu boş / geçersiz sayı / listede yok";
  - "türde olmayan sütun uyarı";
  - "sayı ve tarih çevrilir";
  - "500 satır sınırı".
- [ ] **Step 2:** RED.
- [ ] **Step 3:** Uygula. İçe aktarma sırayla. Sonuç satır durumuna yazılır.
- [ ] **Step 4:** GREEN: zdh.upload karma, lint.
- [ ] **Step 5:** Commit — `M8: CSV ile toplu içe aktarma`.

### Task 6: E-posta kuyruğu (arka uç)

**Files:**
- Spec, yeni `tools/spec/t26_mail.py` (ya da `t13_document.py`'ye ek):
  - tablolar `ZDH_MAIL_RULE`, `ZDH_MAIL_IN`, `ZDH_MAIL_ATT`;
  - `ZR/ZC_DH_MailRule` (yönetilen, yönetici);
  - `ZC_DH_MailInbox` (+ DCL: `ZI_DH_UserScope` `UP` kuralın tür/biriminde ya da yönetici) ve `ZC_DH_MailAttachment`;
  - davranış (salt okunur + eylemler `markImported( DocIds : abap.string )`, `discard`);
  - `ZUI_DH_MAIN` servisine ekleri;
  - `zdh.admin` manifest "E-posta kuralları" liste/nesne sayfası.
- Create:
  - `abap/src/doc/zcl_dh_mail_store.clas.abap` + testclasses:
    - `match_rule( it_recipients ) RETURNING rs_rule`;
    - `store( is_rule, iv_from, iv_subject, it_att, iv_body, iv_body_type )`;
    - `mark_imported( iv_mail, iv_doc_ids )`;
    - `discard( iv_mail )`;
  - `abap/src/doc/zcl_dh_mail_inbound.clas.abap` (`IF_INBOUND_EXIT_BCS`: BCS belgesinden alıcı, gönderen, konu, ek ve gövdeyi okur, `store`'a verir; testsiz ince sarmalayıcı).

**Interfaces:**
- Produces:
  - OData `MailInbox { MailId, RuleId, FromAddr, Subject, ReceivedAt, Status, Doctype, OrgId, FolderId, AttCount }`, `_Attachments`;
  - `MailAttachment { MailId, AttNo, FileName, Mime, FileSize, Content }`;
  - eylemler `markImported(DocIds)`, `discard`.

- [ ] **Step 1:** Testler (`ltcl_mail_store`):
  - `match_cc_case_insensitive`;
  - `inactive_rule_ignored`;
  - `no_rule_logs_warning`;
  - `body_when_no_attachment`;
  - `bad_extension_skipped`;
  - `mark_imported_sets_status`;
  - `mark_twice_fails` (175);
  - `discard_new_only` (175).
- [ ] **Step 2:** RED.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** GREEN: abaplint 0 (mock ve sayfalama denetimleri dahil).
- [ ] **Step 5:** Commit — `M8: e-posta kuyruğu (arka uç)`.

### Task 7: E-posta kutusu (Belge yükle) ve sahte veri

**Files:**
- `zdh.upload/webapp/view/Upload.view.xml`: `mailCard` listesi.
- `Upload.controller.js`: `onMailTake`, `onMailDiscard`; yükleme bitince `markImported`.
- `model/DocService.js`:
  - `mailInbox()`;
  - `mailAttachments(sMailId) → [{name, type, file: Blob}]`;
  - `markImported(sMailId, aDocIds)`;
  - `discardMail(sMailId)`.
- Sahte veri:
  - zdh.upload `localService` (metadata + `MailInbox.json`, `MailAttachment.json`, eylem işleyicileri);
  - zdh.main metadata'yı `merge-main-mock` ile güncel tut.
- i18n.
- Tests: `DocService.qunit.js` (dört yöntem) ve `UploadSteps` etkisi yok.

**Interfaces:** Consumes Task 6 OData adları; `Uploader.addFile(File)`.

- [ ] **Step 1:** Testleri yaz:
  - `DocService` yöntemleri (URL ve gövde);
  - controller mantığı için saf yardımcı `MailQueue.toFiles(aAtt) → File[]` (base64 → Blob) testli.
- [ ] **Step 2:** RED.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** GREEN: zdh.upload karma, lint, abaplint.
- [ ] **Step 5:** Commit — `M8: e-posta kutusundan içe aktarma (arayüz)`.

### Task 8: Belgeler

**Files:** `docs/kurulum.md` §22, `docs/kararlar.md` "M8", `docs/ozellikler.md`.

- [ ] **Step 1:** `kurulum.md` §22:
  - etkinleştirme sırası;
  - rol uygulama izni HOLD;
  - belge türünde HOLD_ALLOWED;
  - SO50 kuralı (alıcı adresi → çıkış sınıfı `ZCL_DH_MAIL_INBOUND`), SCOT'ta SMTP girişinin açık olması;
  - `zdh.admin` "E-posta kuralları";
  - şablon hazırlama (yer tutucu listesi);
  - CSV örneği;
  - kontroller.
- [ ] **Step 2:** `kararlar.md` M8 (ledger Ruling'leri); `ozellikler.md` dört satır ✅ M8.
- [ ] **Step 3:** `npm run -s lint:abap` 0.
- [ ] **Step 4:** Commit — `M8: kurulum, kararlar ve özellik listesi`.
