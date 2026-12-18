# M7c — Belge türleri ve Kabinet şablonları — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prototipin "Belge türleri ve indeksler" ve "Kabinet şablonları" ekranlarını gerçek yapmak. Belge türleri: sol ağaç, 4 KPI ve 4 sekme (İndeks alanları, Genel, Saklama ve imha, Akış ve bildirim). Şablonlar: şablon listesi, düzey zinciri, düzey düzenleyici ve önizleme ağacı. Yeni alanlar yalnız saklanmaz; uygulanabilenler uygulanır.

**Architecture:**
- Belge türü (`ZDH_DTYPE`) ve indeks alanı (`ZDH_DTFLD`) yeni alanlarla genişler. Şablon (`ZDH_CAB_TPL`) ve düzey (`ZDH_CAB_LVL`) genişler; şablona metin tablosu `ZDH_CAB_TPLT` eklenir.
- Belge türüne özel biçim ve boyut sınırı `ZCL_DH_FILE_RULES`'ta uygulanır. Akış bildirim bayrakları `ZCL_DH_WF_NOTIFY`'da, saklama uyarısı yeni `ZCL_DH_RETENTION`'da, şablon doğrulaması yeni `ZCL_DH_CAB_TPL`'de.
- Mevcut `DocType` ve `CabinetTpl` iş nesneleri (`ZUI_DH_MAIN`, taslaklı) yeni alanlar ve eylemlerle genişler.
- İki ekran `zdh.main/webapp/screens/types/` altında serbest görünüm olur; menüde FE yerine bu rotalara döner.

**Tech Stack:** ABAP 7.57 RAP (managed, draft) + CDS; SAPUI5 1.108, OData V4 (`ODataHttp` draftEdit/draftActivate), `zdh.lib` PageHeader/KpiTile; sap-fe-mockserver; karma QUnit + OPA.

**Spec:** `docs/superpowers/specs/2026-12-09-dochub-prototip-ekranlari-design.md`:
- §7: Belge türü `ZDH_DTYPE` ve `ZDH_DTFLD` satırları; Kabinet `ZDH_CAB_LVL` satırı.
- §9.3: Belge türleri, Kabinet şablonları; seçim listeleri FE'de kalır ve bağlantıyla açılır.
- §13 M7.

Prototip: `docs/prototip-envanteri.md` bölümleri `doctypes`, `cabtpl`; `ui/prototype/data.js` `D.doctypes`; `ui/prototype/screens3.js` `D.cabTemplates`.

## Global Constraints

- M1–M7b Global Constraints aynen geçerli:
  - Önekler; üretici `python3 tools/abapgit_gen.py`; abaplint 0.
  - Dört dil tr/en/ru/uz: `ui/scripts/main-i18n-keys.mjs`, ardından `node ui/scripts/main-i18n.mjs`.
  - Commit eki.
  - Doğrulama: `npm run -s lint:abap`, `cd ui && npm run -s lint`, zdh.lib ve zdh.main karma.
- Metinler prototipten birebir (Türkçe), dört dile çevrilir.
- Seçim listeleri (`ValueList`) FE yönetim uygulamasında kalır; Belge türleri ekranından bağlantıyla açılır.
- Parola, anahtar, sunucu adresi istenmez, depoya yazılmaz.

## Kapsam kararları

**Ruling 1 — Veri modeli**

`ZDH_DTYPE` yeni alanlar:

| Alan | Tür | Değerler |
|---|---|---|
| SAP_OBJ | CHAR10 | AR_OBJECT/BO türü, ör. BKPF |
| SAP_OBJ_TEXT | CHAR40 | |
| RET_START | CHAR1 | `D` belge tarihi, `A` arşivleme tarihi, `E` sözleşme bitişi |
| LEGAL_BASIS | CHAR120 | |
| HOLD_ALLOWED | bool | |
| FORMATS | CHAR80 | küçük harf uzantılar, virgülle; boş = genel ayar |
| MAX_MB | INT4 | 0 = genel `MAX_FILE_MB` |
| MAX_VERSIONS | INT4 | 0 = sınırsız |
| MUTE_ASSIGN | bool | boş = atama e-postası gider |
| MUTE_SLA | bool | boş = SLA aşımı e-postası gider |
| NOTIF_RET90 | bool | |

- `ZDH_DTFLD`: + SAP_SRC CHAR40 (`TABLO-ALAN`).
- `ZDH_CAB_TPL`: + PUBLISHED_AT TIMESTAMPL, PUBLISHED_BY SYUNAME.
- Yeni tablo `ZDH_CAB_TPLT`: TPL_ID, LANG, TEXT, DESCR CHAR255.
- `ZDH_CAB_LVL` yeni alanlar:
  - LVL_NAME CHAR40
  - META STRING (alan adları, `;` ile)
  - OPEN_MODE CHAR1: `M` elle, `S` SAP kaydında otomatik, `B` ikisi de
  - SRC CHAR60
  - INHERIT bool
  - DYN_AUTH bool
  - SAP_MATCH bool
  - AUTO_SUB STRING (JSON `[{"name":"Faturalar","types":["ZFI_INV"]}]`)
- Mevcut NAME_PATTERN ve DOCTYPES aynen kalır.

**Ruling 2 — Uygulanan alanlar**

Uygulananlar:
- `FORMATS` ve `MAX_MB`: yüklemede `ZCL_DH_FILE_RULES=>check( …, iv_doctype )` belge türü değeri doluysa onu, değilse genel ayarı kullanır.
- `MUTE_ASSIGN` ve `MUTE_SLA`: `ZCL_DH_WF_NOTIFY` `task_opened` ve `task_overdue`, belgenin türünde bayrak doluysa e-posta göndermez. Uygulama içi bildirim kalır.
- `NOTIF_RET90`: `ZCL_DH_RETENTION=>notify_due( iv_today )` `ZDH_TRASH_JOB`'tan çağrılır. Saklama bitişine tam 90 gün kalan belgeler için yöneticilere bir kez `RET_DUE` bildirimi gider. Bitiş = oluşturma tarihi + `RETENTION_MONTHS` (`ZCL_DH_REPORT` saklama hesabıyla aynı).
- `WF_ID`/`WF_START`: zaten uygulanıyor.

Saklanıp henüz uygulanmayanlar (kurulum belgesine yazılır):
- `RET_START`: saklama hesabı arşivleme tarihinden yapılır.
- `MAX_VERSIONS`: eski sürüm silmek yıkıcı.
- `HOLD_ALLOWED`: hukuki kilit M8'de bu bayrağı okur.

**Ruling 3 — Alan türü gösterimi:** Etki alanı `ZDH_FTYPE` C/N/D kalır (doğrulayıcı buna bağlı). Ekranda gösterim C→CHAR, N→NUMC, D→DATS. Prototipteki CURR/CUKY ayrımı yoktur. Yanlışsa maliyeti: gösterimde ayrım eksik kalır.

**Ruling 4 — "SAP'den alan öner"**
- `ZCL_DH_DTYPE_SUGGEST=>for_object( iv_obj, it_existing ) → tt_field { fieldname, ftype, flen, sap_src }`.
- `DD03L`'de `tabname = iv_obj` (etkin) alanlarından MANDT/CLIENT ve tanımlı olanlar dışında, anahtar alanlar önce, en çok 3 öneri döner.
- INTTYPE eşlemesi: `D`→D; `P`/`I`/`N`→N; diğerleri →C.
- Servis: `DocType` statik işlevi `suggestFields( SapObj ) → [ZA_DH_FieldSug]`. Ekran önerileri taslağa alan olarak ekler.

**Ruling 5 — "İndeksleri yeniden oluştur"**
- Yeni rapor `ZDH_INDEX_JOB`, `ZCL_DH_INDEX_REBUILD=>run( iv_doctype OPTIONAL ) → i`. Her `ZDH_INDEX` satırının arama değeri `VALUE_S`'i mevcut normalleştirme kuralıyla yeniden hesaplar; değişen satır sayısını döner.
- Ekrandaki düğme işi başlatmaz. Prototip iletisini gösterir: "İndeks yenileme işi planlandı: bu gece 01:00". İş SM36'da gece 01:00'e kurulur (kurulum §20).
- Yanlışsa maliyeti: düğme iş planlamaz; kurulum adımı unutulursa yenileme olmaz.

**Ruling 6 — Şablon kuralları**

`ZCL_DH_CAB_TPL=>check( iv_tpl_id ) → tt_issue { level TYPE i, msgno, v1 }` şu sorunları bulur:
- 160: düzey yok.
- 161: düzey adı boş.
- 162: kalıpta `{X}` var ama X o düzeyin ya da üst düzeylerin META'sında yok.
- 163: otomatik alt klasörde bilinmeyen belge türü.
- 164: aynı adlı iki alt klasör.

`CabinetTpl` eylemleri:
- `validate` → `[ZA_DH_TplIssue]`.
- `publish`: sorun varsa ilk sorunla hata verir; yoksa PUBLISHED_AT/BY yazılır ve denetim `PUBLISH` kaydı düşülür. İleti: "Şablon yayınlandı. Mevcut klasörler korunur, yeni klasörler yeni kurala göre açılır."
- `copy` → yeni şablon. Kod `<kod>_K` (20'ye kesilir), metinler "(kopya)" ekiyle, düzeyler aynen.

Klasör açılışını kalıba göre yapmak M7d'nin işidir (Kabinetler). Buradaki "Yayınla" yalnız sürümü işaretler.

**Ruling 7 — Servis alanları**
- `DocType`: yeni alanların tümü; okuma alanı `FolderCount` yok.
- `CabinetTpl`: + `_CabinetTplTx` çocuğu; hesaplanan `FolderCount` (`ZDH_FOLDER` TPL_ID sayısı; CDS ilişkisi + `count`); `PublishedAt`.
- KPI'lar (belge sayısı, indeksi eksik) mevcut `ZUI_DH_RPT` `RptQuality`'den okunur (dönem süzgeçsiz).

**Ruling 8 — Ekranlar**
- Rotalar `doctypes:?query:` (`id`) ve `cabtpl:?query:` (`id`).
- Menüde `doctypes` ve `cabtpl` rota alır. Uygulama izni `DTYPE` olarak kalır.
- Belge türleri başlığında "Seçim listeleri" düğmesi FE `ValueList` yönetim sayfasını açar: mevcut menü `path` mekanizması, `adminPath`.
- Kaydet tek taslakta yapılır: Edit → PATCH/POST/DELETE → Activate; hata olursa Discard. Bu, Roller ekranıyla aynı desendir.
- Denetleyiciler `screens/auth/AuthBase`'i genişletir (http, dialog, fail, text, lang ortak). Yanlışsa maliyeti: ileride taşınması gerekir.

## Review Focus

1. **Kaydetme yarıda kalırsa:** etkin satır bozulmamalı, taslak atılmalı (Discard). Ekran hatayı gösterir, eski değerler kalır.
   - Test: Task 5 OPA `doctype_save_error_keeps_values`.
2. **Yükleme kuralları:**
   - Belge türünde `FORMATS` dolu ve uzantı listede yoksa 002 verilir.
   - Belge türü `MAX_MB` genelden büyükse belge türü değeri geçerlidir.
   - `MAX_MB` 0 ise genel ayar geçerlidir.
   - Testler: Task 1 `rules_doctype_format_denied`, `rules_doctype_max_mb_overrides`, `rules_doctype_zero_uses_global`.
3. **Kalıpta bilinmeyen yer tutucu ya da boş şablon:** yayınlanmaz, ilk sorun iletiyle döner.
   - Testler: Task 3 `publish_with_issue_fails`, `check_unknown_placeholder_162`, `check_no_levels_160`.
4. **Saklama uyarısı tekrar etmemeli:** her gün çalışan iş aynı belge için ikinci kez bildirim yazmamalı (tam 90 gün kuralı). Saklama süresi 0 olan türler atlanır.
   - Testler: Task 2 `ret_due_once_at_90`, `ret_due_skips_zero_retention`.
5. **Önizleme ve zincir, örnek değeri olmayan meta alanında çökmemeli:** `{X}` örnek yoksa `X` adıyla gösterilir. Otomatik alt klasörü olmayan son düzey alt satır üretmez.
   - Test: Task 4 `preview_missing_sample_keeps_name`.

---

## Dosya yapısı

```
tools/spec/t08_doctype.py, t09_folder.py      tablo alanları, ZDH_CAB_TPLT, yeni sınıf XML'leri
tools/spec/t16_admin.py                       DocType, CabinetTpl BO alanları, eylemler, işlev
abap/src/core/zcl_dh_file_rules.clas.*        belge türüne özel biçim/boyut
abap/src/wf/zcl_dh_wf_notify.clas.abap        bildirim bayrakları
abap/src/doc/zcl_dh_retention.clas.*          90 gün uyarısı; zdh_trash_job çağırır
abap/src/doc/zcl_dh_index_rebuild.clas.*      + zdh_index_job.prog
abap/src/admin/zcl_dh_dtype_suggest.clas.*    SAP'den alan önerisi
abap/src/admin/zcl_dh_cab_tpl.clas.*          şablon denetimi
ui/scripts/types-mock.mjs                     sahte belge türü ve şablon verisi
ui/zdh.main/webapp/screens/types/             TypeModel.js, DocTypes, CabTpl, parçalar
```

### Task 1: Veri modeli ve belge türüne özel yükleme kuralları

**Files:**
- `t08_doctype.py`, `t09_folder.py`, `t16_admin.py`: yalnız tablo alanları ve CDS'e geçen alanlar.
- `zcl_dh_file_rules.clas.*`.
- Çağıranlar: `grep -rn "zcl_dh_file_rules=>check"`. Belge türü elde olan her yerde geçirilir.
- `zcl_dh_setup.clas.abap`: değişmez (boş bayraklar = bildirim açık).

**Interfaces — Produces:**
- `ZCL_DH_FILE_RULES=>check( iv_file_name TYPE string iv_size TYPE int8 iv_doctype TYPE zdh_doctype OPTIONAL ) RAISING zcx_dh`.
- Ruling 1 tablo alanları. CDS adları: `SapObj`, `SapObjText`, `RetStart`, `LegalBasis`, `HoldAllowed`, `Formats`, `MaxMb`, `MaxVersions`, `MuteAssign`, `MuteSla`, `NotifRet90`, `SapSrc`, `LvlName`, `Meta`, `OpenMode`, `Src`, `Inherit`, `DynAuth`, `SapMatch`, `AutoSub`, `PublishedAt`, `PublishedBy`.

- [ ] **Step 1: Testler** (`zcl_dh_file_rules` test sınıfı, `ZDH_DTYPE` OSQL dublörü):
  - `rules_doctype_format_denied`: FORMATS `pdf,tif`, `a.docx` → 002.
  - `rules_doctype_max_mb_overrides`: genel 1, tür 5, boyut 3 MB → hata yok.
  - `rules_doctype_zero_uses_global`: tür 0, genel 1, 3 MB → 003.
  - `rules_no_doctype_global`: mevcut davranış.
- [ ] **Step 2:** abaplint → bilinmeyen parametre (RED).
- [ ] **Step 3:** Üret, uygula.
- [ ] **Step 4:** abaplint 0.
- [ ] **Step 5:** Commit `doc: belge türü ve şablon alanları, türe özel yükleme kuralları`.

### Task 2: Bildirim bayrakları, saklama uyarısı, indeks yenileme

**Files:**
- `zcl_dh_wf_notify.clas.abap` (+ testler).
- Yeni `zcl_dh_retention.clas.*`, `zcl_dh_index_rebuild.clas.*`, `zdh_index_job.prog.*`.
- `zdh_trash_job.prog.abap`.
- `zdh.msag.xml`: bildirim metni gerekirse.
- UI i18n `ntRET_DUE` "Saklama süresi 90 gün sonra doluyor: {0}" ve `SharesModel.NOTIF_KEYS`'e ekleme.

**Interfaces — Produces:**
- `ZCL_DH_RETENTION=>notify_due( iv_today TYPE d ) → i` (yazılan bildirim sayısı); `=>end_date( iv_created TYPE timestampl iv_months TYPE i ) → d`.
- `ZCL_DH_INDEX_REBUILD=>run( iv_doctype TYPE zdh_doctype OPTIONAL ) → i`.

- [ ] **Step 1: Testler:**
  - `notify_assign_off_no_mail`: MUTE_ASSIGN X → `deliver` çağrılmaz (mevcut posta dublörü).
  - `notify_sla_off_no_mail`: MUTE_SLA X.
  - `ret_due_once_at_90`: oluşturma 20161201, 120 ay, bugün 20260902 → 1 bildirim; 20260903 → 0.
  - `ret_due_skips_zero_retention`.
  - `ret_due_flag_off_skips`.
  - `rebuild_updates_value_s`: VALUE_C "Ab Ç" eski VALUE_S boş → normalleştirilmiş; dönüş 1.
- [ ] **Step 2–4:** RED → uygula → abaplint 0.
- [ ] **Step 5:** Commit `doc: tür bildirim bayrakları, saklama 90 gün uyarısı, indeks yenileme işi`.

### Task 3: Servis — DocType ve CabinetTpl

**Files:**
- `t16_admin.py`: DOCTYPE + `suggestFields`; CABINET + `_CabinetTplTx`, `validate`, `publish`, `copy`, `FolderCount`.
- Üretilen `abap/src/admin/*`.
- Yeni `zcl_dh_dtype_suggest.clas.*`, `zcl_dh_cab_tpl.clas.*`.
- `zdh.msag.xml`: 160–165, 165 = "Şablon yayınlandı…".
- `python3 tools/mock_admin_csdl.py`.

**Interfaces — Produces (OData, `ZUI_DH_MAIN`):**
- `DocType` yeni alanlar; `DocTypeField.SapSrc`; statik işlev `suggestFields(SapObj: String) → Collection(ZA_DH_FieldSug { Fieldname, Ftype, Flen, SapSrc })`.
- `CabinetTpl { TplId, Code, PublishedAt, FolderCount, _CabinetTplTx { Lang, Text, Descr }, _CabinetLevel { Seq, LvlName, NamePattern, Meta, OpenMode, Src, Inherit, DynAuth, SapMatch, AutoSub, Doctypes } }`.
- Eylemler: `validate → Collection(ZA_DH_TplIssue { Level, Message })`, `publish → $self`, `copy → $self`.

- [ ] **Step 1: Testler:**
  - `ZCL_DH_CAB_TPL`: `check_no_levels_160`; `check_unknown_placeholder_162` (`{İl}` META'da yok); `check_placeholder_from_upper_level_ok`; `check_unknown_subfolder_type_163`; `check_duplicate_subfolder_164`.
  - `ZBP_R_DH_CABINETTPL`: `publish_with_issue_fails`, `publish_sets_published_at`, `copy_keeps_levels`.
  - `ZCL_DH_DTYPE_SUGGEST`: `suggest_three_skips_existing_and_mandt` (DD03L dublörü BKPF: MANDT, BUKRS, BELNR, GJAHR, BLDAT; mevcut BUKRS → BELNR, GJAHR, BLDAT; BLDAT ftype D).
- [ ] **Step 2–4:** RED → üret/uygula → abaplint 0; mock CSDL; ui lint 0.
- [ ] **Step 5:** Commit `admin: belge türü önerisi, şablon doğrulama, yayınlama ve kopyalama`.

### Task 4: Sahte veri ve ekran modeli

**Files:**
- Yeni `ui/scripts/types-mock.mjs` (merge-main-mock sonunda, sys-mock'tan sonra).
- Mock eylem işleyicisi: M7b `sys` işleyicisinin bulunduğu dosya; `suggestFields`, `validate`, `publish`, `copy`.
- `screens/types/TypeModel.js`.
- Testler `unit/TypeModel.qunit.js`, `unit/TypesMock.qunit.js`.

**Interfaces — Produces:**
- Sahte veri prototipten:
  - 9 belge türü (`D.doctypes` + ZEV_IN, ZEV_OUT): alanlar, SAP kaynağı, değer listeleri, `RptQuality` sayıları count/missing.
  - 4 şablon K1–K4: düzeyler, alt klasör türleri, klasör sayıları 1284, 3412, 216, 540.
- `TypeModel`:
  - `kpis(oType, oQuality) → [{label, value, note, state}]`: oran 2 ondalık; eksik > 0 → Warning, değilse Success.
  - `ftypeText(s)`.
  - `retYears(nMonths)`.
  - `placeholders(sPattern) → string[]`.
  - `previewRows(oTpl, mSamples) → [{level, text}]`: düzey başına kalıp örnek değerle; son düzeyin otomatik alt klasörleri; prototipteki örnek değerler `SAMPLES` sabiti.
  - `openModeDefault(sSrc)`: "SAP" içeriyorsa `S`, değilse `M`.
  - `parseAutoSub(s) / stringifyAutoSub(a)`.
  - `splitMeta / joinMeta`.

- [ ] **Step 1: Testler:**
  - `kpis oran 0,13 ve Warning`.
  - `placeholders iki alan`.
  - `previewRows K1 → 3 düzey + 5 alt klasör, "Namuna Enerji (2000)"`.
  - `preview_missing_sample_keeps_name`.
  - `openModeDefault`.
  - `autoSub gidiş-dönüş`.
  - TypesMock: `publish K1 PublishedAt dolar`, `copy yeni şablon`.
- [ ] **Step 2–4:** FAIL → uygula → PASS, ui lint 0.
- [ ] **Step 5:** Commit `main: sahte belge türü ve şablon verisi, ekran modeli`.

### Task 5: Belge türleri ekranı

**Files:**
- `screens/types/DocTypes.view.xml`, `.controller.js`.
- Parçalar `NewDocType.fragment.xml`, `NewField.fragment.xml`.
- `manifest.json` rota, `model/Menu.js`.
- OPA `pages/Types.js`, `opaTests.qunit.js`.
- i18n.

Düzen envanterdeki gibi:

- **Başlık:** "Seçim listeleri", "İndeksleri yeniden oluştur", "Yeni belge türü" (birincil), "Kaydet".
- **Sol ağaç:** ad, "`<kod>` · `<depo>`", sayı.
- **4 KPI.**
- **İndeks alanları sekmesi:**
  - "SAP'den alan öner", "Alan ekle".
  - Tablo: # | Alan | Teknik ad | Tip | Uzunluk | Zorunlu | Aranabilir | SAP kaynağı | Değer listesi.
  - Zorunlu ve Aranabilir onay kutuları düzenlenebilir.
- **Genel sekmesi:** Kod salt okunur. Ad, İçerik deposu (seçim), SAP nesne türü + metni, Bağlantı tablosu salt okunur "TOA01", İzin verilen biçimler, En büyük dosya (MB), Sürüm tutma (en çok).
- **Saklama ve imha sekmesi:** süre seçimi 5/7/10/15/30/50 yıl, başlangıç, süre dolunca, yasal dayanak, hukuki kilit onay kutusu.
- **Akış ve bildirim sekmesi:** Bağlı akış (Yok + akışlar), Başlatma, üç bildirim çipi (ToggleButton).

İletiler:
- "İndeksleri yeniden oluştur" → "İndeks yenileme işi planlandı: bu gece 01:00".
- Öneri → "SAP nesnesi `<obj>` alanlarından `<n>` öneri".
- Alan ekle → "Yeni alan eklendi".
- Kaydet → "Belge türü kaydedildi".

- [ ] **Step 1: OPA (önce kırmızı):**
  - 9 tür, ilk ZFI_INV, 4 KPI ("Belge", "İndeks alanı", "İndeksi eksik", "Saklama" "10 yıl"), alan tablosu 9 satır.
  - ZEV_IN seç → 6 satır.
  - SAP'den alan öner → 3 yeni satır + ileti.
  - Alan ekle penceresi → satır + "Yeni alan eklendi".
  - Saklama 15 yıl → Kaydet → "Belge türü kaydedildi", yeniden yüklemede "15 yıl".
  - Yeni belge türü → kod/ad/depo → listede.
  - `doctype_save_error_keeps_values`: mock hata enjeksiyonu → hata penceresi, eski değer.
- [ ] **Step 2–4:** kırmızı → uygula → yeşil; ui lint 0.
- [ ] **Step 5:** Commit `main: belge türleri ekranı`.

### Task 6: Kabinet şablonları ekranı

**Files:**
- `screens/types/CabTpl.view.xml`, `.controller.js`.
- `NewTpl.fragment.xml`.
- Rota, menü, OPA, i18n.

Düzen envanterdeki gibi:

- **Başlık:** "Kopyala", "Doğrula", "Yayınla" (birincil), "Kaydet".
- **Sol liste:** ad + klasör sayısı, "Yeni şablon".
- **Şablon kartı:** ad, "`<n>` klasör" çipi, açıklama.
- **Düzey zinciri:** "Düzey n" / ad / kalıp, "›" ayırıcı. "Düzey ekle".
- **Düzey düzenleyici:**
  - Düzey adı, Klasör adı kalıbı (yardım "Süslü parantez içinde üst veri alanları").
  - Üst veri çipleri + "+".
  - Klasör nasıl açılır, Veri kaynağı.
  - Otomatik alt klasör çipleri ve türleri + "+" (yardım metni).
  - Üç onay kutusu.
- **Önizleme kartı** (`TypeModel.previewRows`).

İletiler:
- Doğrula: sorun yoksa "Doğrulama: sorun yok", varsa sorunlar listesi (MessageBox).
- Yayınla → ABAP ileti 165 metni.
- Kopyala → "Şablon kopyalandı".
- Düzey ekle → "Yeni düzey eklendi".
- Alan eklendi, Alt klasör eklendi.
- Yeni şablon → "Boş şablon oluşturuldu".

Varsayılan: ilk şablon, düzey 0. Şablon seçince düzey 0.

- [ ] **Step 1: OPA (önce kırmızı):**
  - 4 şablon, K1 "1.284 klasör", zincir 3 düzey.
  - Düzey 3 seç → 5 alt klasör çipi.
  - Önizleme "Namuna Enerji (2000)".
  - Doğrula → "Doğrulama: sorun yok".
  - Kalıba `{Yok}` yaz → Doğrula → sorun listesi.
  - Yayınla → ileti.
  - Kopyala → 5 şablon.
  - Düzey ekle → zincirde 4 düzey.
- [ ] **Step 2–4:** kırmızı → uygula → yeşil; ui lint 0.
- [ ] **Step 5:** Commit `main: kabinet şablonları ekranı`.

### Task 7: Belgeler, prototip karşılaştırması, tüm testler

**Files:**
- `docs/kurulum.md` §20:
  - Tablolar.
  - `ZDH_INDEX_JOB` SM36 01:00.
  - Uygulanan ve uygulanmayan tür alanları.
  - Kontroller.
- `docs/kararlar.md`: M7c bölümü.
- `docs/ozellikler.md`: durumlar.

- [ ] **Step 1:** Playwright ile `#doctypes` ve `#cabtpl` ekranlarını prototiple karşılaştır; farkları düzelt ya da kararlar'a yaz.
- [ ] **Step 2:** Tüm denetimler:
  - `npm run -s lint:abap` → 0.
  - `cd ui && npm run -s lint` → 0.
  - zdh.lib karma → SUCCESS.
  - zdh.main `npm test` → SUCCESS.
- [ ] **Step 3:** Commit `docs: M7c kurulum ve kararlar`, gönder.
