# DocHub Aşama 1 (Çekirdek) — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** S/4HANA 2022 arka ucunda DocHub'ın çekirdek katmanını (saklama, belge türü/indeks, kabinet, yükleme, sürüm, arama + faset, önizleme, mükerrer kontrolü, yetki, denetim/KVKK, yönetim) ve Fiori sunucusunda bunları kullanan UI5 uygulamalarını yazmak.

**Architecture:** Tüm iş mantığı arka uçta: Z tabloları, saf ABAP servis sınıfları (birim testli), üstünde RAP iş nesneleri ve OData V4 servisi `ZUI_DH_MAIN_O4`. Saklama `ZIF_DH_STORAGE` arayüzünün arkasında (Content Server / geliştirme veritabanı). Ön uçta Fiori Elements V4 uygulamaları + ortak UI5 kütüphanesi `zdh.lib` (ECharts, PDF.js, UTIF.js, Uppy).

**Tech Stack:** ABAP 7.57 (S/4HANA 2022 SP01), RAP managed (+draft, +additional save), CDS + DCL, OData V4; SAPUI5 ≥ 1.108 (ön uç SAP_UI 7.57 — kesin sürüm doğrulanacak), Fiori Elements V4; Apache ECharts 6, PDF.js, UTIF.js, Uppy; abaplint, @ui5/linter, karma-ui5 (QUnit).

**Spec:** `docs/superpowers/specs/2026-12-08-dochub-asama1-cekirdek-design.md` (+ `docs/sistem-bilgileri.md`, `docs/gorsellestirme.md`)

## Global Constraints

- Namespace `Z`; paket `ZDOCHUB`, alt paketler `ZDOCHUB_CORE`, `ZDOCHUB_DOC`, `ZDOCHUB_ADMIN`.
- Önekler: tablo `ZDH_`, sınıf `ZCL_DH_`, arayüz `ZIF_DH_`, istisna `ZCX_DH_`, CDS arayüz `ZI_DH_`, CDS tüketim `ZC_DH_`, kök/RAP `ZR_DH_`, mesaj sınıfı `ZDH`.
- ABAP söz dizimi en fazla 7.57 (abaplint `"version": "v757"`). Bulut (ABAP Cloud) zorunlu değil ama yayımlanmış API tercih edilir.
- Anahtarlar UUID (`sysuuid_x16`). Tüm tablolar istemci bağımlı (`client` alanı), teslimat sınıfı `A`.
- Ortam bilgisi (depo kimliği, sunucu, port, boyut sınırı, uzantılar) koda sabit yazılmaz; `ZDH_CONFIG` / `ZDH_REPO`'dan okunur.
- `ZDH_AUDIT` ve `ZDH_ACCESS_LOG` için UPDATE/DELETE kodu yazılmaz.
- Aşama 1'de kalıcı silme yok (çöp kutusu yalnız bayrak).
- Veri çevirileri ISO dil koduyla (`CHAR 2`: `en`, `tr`, `ru`, `uz`); geri dönüş: kullanıcı dili → `en` → teknik ad. Kullanıcı dili `ZDH_USER_PREF`, boşsa oturum dilinin ISO karşılığı.
- UI metinleri `i18n_en/_tr/_ru/_uz.properties`; ABAP mesajları EN/TR/RU.
- JS kütüphaneleri `zdh.lib/thirdparty` içine paketlenir; CDN yok. Sürümler: ECharts 6.x, PDF.js 4.x (legacy build), UTIF.js 3.x, Uppy 4.x.
- Varsayılan ayarlar: en büyük dosya 100 MB, çöp kutusu 30 gün, uzantılar `pdf,tif,tiff,jpg,jpeg,png,docx,xlsx,dwg`.

## Bu ortamdaki doğrulama sınırı

Bu çalışma ortamında SAP sistemi yok. Her ABAP görevinde "test" adımları şöyle işler:
- **Burada:** testler ve kod yazılır, `npx abaplint` temiz geçmelidir (söz dizimi, tip, adlandırma, kullanılmayan değişken vb.).
- **Sistemde (kullanıcı):** Her **Kontrol noktası**nda kullanıcı abapGit ile çeker, etkinleştirir, ABAP Unit'i (`Ctrl+Shift+F10`) çalıştırır ve sonucu bildirir. Hatalar bir sonraki adımdan önce düzeltilir.
UI5 tarafı burada tam test edilir (lint + QUnit, headless Chromium).

## Review Focus

1. **Rol ataması olmayan kullanıcı:** Belge listesi, arama, faset ve klasör ağacı boş döner; hata vermez. → Task 9 ve Task 15 testleri.
2. **Yetkisiz belgenin faset sayısına sızması:** Faset sayıları yalnız görünür belgelerden hesaplanır. → Task 15 testi.
3. **Türkçe büyük/küçük harf:** `İstanbul` araması `istanbul`, `İSTANBUL` değerli belgeyi bulur; `ı/I` ayrımı bozulmaz. → Task 15 testi (arama değerleri `to_upper` yerine normalize edilmiş arama sütunuyla).
4. **Dosya adı ve uzantı uçları:** `RAPOR.PDF` (büyük harf), uzantısız ad, `a.pdf.exe`, 0 baytlık dosya. → Task 4 testleri.
5. **Content Server seçili ama belge türünün deposu tanımsız:** Yükleme açık bir mesajla (`ZDH/020`) reddedilir; yarım kayıt kalmaz. → Task 3 ve Task 13 testleri.

---

## Dosya yapısı

```
abaplint.json                      ABAP denetim kuralları (v757, adlandırma)
.abapgit.xml                       abapGit: başlangıç klasörü /abap/src/, PREFIX klasör mantığı
.github/workflows/ci.yml           abaplint + ui lint + QUnit
abap/src/
  package.devc.xml                 ZDOCHUB
  core/   (ZDOCHUB_CORE)           alan/veri öğeleri, ayar, denetim, saklama, dosya kuralları, org, yetki, dil
  doc/    (ZDOCHUB_DOC)            belge türü, kabinet, klasör, belge tabloları; mükerrer, indeks doğrulama, arama; RAP belge/klasör
  admin/  (ZDOCHUB_ADMIN)          RAP yönetim nesneleri, servis tanımı/bağlaması
ui/
  package.json, karma.conf.js      ortak araçlar
  zdh.lib/                         ortak UI5 kütüphanesi (+ thirdparty/)
  zdh.explorer/                    FE V4 liste + nesne sayfası (Belge gezgini, Belge)
  zdh.upload/                      freestyle UI5 (Belge yükle)
  zdh.cabinet/                     freestyle UI5 (Kabinetler)
  zdh.admin/                       FE V4 çok sayfalı (tüm yönetim ekranları + denetim)
docs/kurulum.md                    kurulum, FLP, PFCG, ilk ayar, kabul testi
```

Bir ABAP nesnesi = abapGit dosya üçlüsü/ikilisi (`.clas.abap`, `.clas.testclasses.abap`, `.clas.xml`; `.tabl.xml`; `.ddls.asddls`+`.ddls.xml`; `.bdef.asbdef`+`.bdef.xml`; `.dcls.asdcls`+`.dcls.xml`; `.ddlx.asddlxs`+`.ddlx.xml`; `.srvd.srvdsrv`+`.srvd.xml`; `.srvb.xml`; `.msag.xml`; `.suso.xml`; `.doma.xml`; `.dtel.xml`).

---

### Task 1: Depo iskeleti ve sürekli denetim

**Files:**
- Create: `abaplint.json`, `.abapgit.xml`, `abap/src/package.devc.xml`, `abap/src/core/package.devc.xml`, `abap/src/doc/package.devc.xml`, `abap/src/admin/package.devc.xml`, `package.json` (kök: `abaplint` betiği), `.github/workflows/ci.yml`, `.gitignore`

**Interfaces:**
- Produces: `npm run lint:abap` → `abaplint` (çıkış 0 = temiz). Sonraki tüm ABAP görevleri bunu çalıştırır.

- [ ] **Step 1:** `abaplint.json`: `syntax.version = "v757"`, `errorNamespace = "^(Z|LCL_|LTCL_|LIF_)"`, kurallar: varsayılan set + `object_naming` (TABL `^ZDH_`, CLAS `^ZCL_DH_|^ZCX_DH_`, INTF `^ZIF_DH_`, DDLS `^Z(I|C|R)_DH_`), `downport` kapalı, `keyword_case` kapalı.
- [ ] **Step 2:** `.abapgit.xml`: `STARTING_FOLDER=/abap/src/`, `FOLDER_LOGIC=PREFIX`, `MASTER_LANGUAGE=E`, `I18N_LANGS=TR,RU`.
- [ ] **Step 3:** Paket XML'leri (`ZDOCHUB` üst; `ZDOCHUB_CORE/DOC/ADMIN` alt, açıklamalar EN).
- [ ] **Step 4:** `ci.yml`: `push` ve `pull_request`'te `npm ci && npm run lint:abap`; `ui/` için `npm ci && npm run lint && npm test` (Task 18'de dolacak, şimdilik yalnız ABAP işi).
- [ ] **Step 5:** Çalıştır: `npm i && npm run lint:abap` → Beklenen: hata yok.
- [ ] **Step 6:** Commit `chore: depo iskeleti, abaplint ve CI`.

### Task 2: Ortak sözlük nesneleri ve mesaj sınıfı

**Files:**
- Create (core): domainler `ZDH_LANG` (CHAR2, sabit değerler en/tr/ru/uz), `ZDH_ACTION` (CHAR2: `RD` görüntüle, `UP` yükle, `CH` değiştir, `DL` sil), `ZDH_STORAGE_KIND` (CHAR2: `CS`, `DB`), `ZDH_CONF_LEVEL` (NUMC1, 0–4); veri öğeleri `ZDH_UUID` (SYSUUID_X16), `ZDH_DOCTYPE` (CHAR20), `ZDH_LANG`, `ZDH_ACTION`, `ZDH_REPO_ID` (CHAR2), `ZDH_TECHNAME` (CHAR30), `ZDH_TEXT` (CHAR80), `ZDH_SHA256` (CHAR64); mesaj sınıfı `ZDH.msag.xml`; istisna sınıfı `ZCX_DH` (`IF_T100_DYN_MSG`, `IF_ABAP_BEHV_MESSAGE` uygular).

**Interfaces:**
- Produces: `ZCX_DH` — `RAISE EXCEPTION NEW zcx_dh( textid = VALUE #( msgid = 'ZDH' msgno = 'nnn' attr1 = ... ) )`. Mesaj numaraları:
  `001` Dosya boş · `002` Uzantı izinli değil: &1 · `003` Dosya &1 MB sınırını aşıyor · `010` Zorunlu indeks eksik: &1 · `011` &1 alanı için geçersiz değer: &2 · `012` &1 alanı &2 karakteri aşıyor · `013` &1 değeri seçim listesinde yok · `020` Belge türü &1 için depo tanımlı değil · `021` Saklama yeri hatası: &1 · `022` Üretim sisteminde veritabanı saklama seçilemez · `030` Aynı içerik zaten var: &1 · `031` Aynı indeks anahtarı zaten var: &1 · `032` Erişiminiz olmayan benzer bir belge var · `033` Mükerrer gerekçesi zorunlu · `040` Bu işlem için yetkiniz yok · `041` Klasör boş değil · `050` Yalnız çöp kutusundaki belge geri alınabilir.

- [ ] **Step 1:** Domain, veri öğesi XML'leri ve `ZDH` mesaj sınıfı (EN metin; TR/RU çevirileri `.msag.xml` I18N bölümünde).
- [ ] **Step 2:** `ZCX_DH` sınıfı.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(core): ortak sözlük nesneleri, ZDH mesajları, ZCX_DH`.

### Task 3: Ayarlar, depo kaydı ve kullanıcı dili

**Files:**
- Create (core): tablolar `ZDH_CONFIG` (`client, conf_key CHAR30, conf_value CHAR255`), `ZDH_REPO` (`client, repo_id ZDH_REPO_ID, descr, storage_kind ZDH_STORAGE_KIND, active`), `ZDH_USER_PREF` (`client, uname, lang ZDH_LANG, default_folder ZDH_UUID`); sınıflar `ZCL_DH_CONFIG`, `ZCL_DH_LANGUAGE` + test sınıfları.

**Interfaces:**
- Produces:
  - `ZCL_DH_CONFIG=>get_instance( ) RETURNING VALUE(ro) TYPE REF TO zcl_dh_config`
  - `get_max_file_mb( ) RETURNING VALUE(rv) TYPE i` (varsayılan 100) · `get_allowed_extensions( ) RETURNING VALUE(rt) TYPE string_table` (küçük harf; varsayılan listeyle) · `get_trash_days( ) RETURNING VALUE(rv) TYPE i` (30) · `get_repo( iv_repo_id TYPE zdh_repo_id ) RETURNING VALUE(rs) TYPE zdh_repo RAISING zcx_dh` (yoksa/pasifse `020`) · `is_production( ) RETURNING VALUE(rv) TYPE abap_bool` (T000-CCCATEGORY = 'P').
  - `ZCL_DH_LANGUAGE=>get_user_language( iv_uname TYPE syuname DEFAULT sy-uname ) RETURNING VALUE(rv) TYPE zdh_lang` (tercih → oturum dili ISO karşılığı en/tr/ru → yoksa `en`).

- [ ] **Step 1: Testler (ltcl_config, `cl_osql_test_environment` ile):** `default_max_file_is_100`, `config_overrides_default` (ZDH_CONFIG `MAX_FILE_MB=25` → 25), `extensions_lowercased` (`PDF,Tif` → `pdf`,`tif`), `inactive_repo_raises_020`, `unknown_repo_raises_020`. ltcl_language: `pref_wins_over_logon` (pref `uz`, oturum `R` → `uz`), `logon_ru_maps_ru`, `logon_de_falls_back_en`.
- [ ] **Step 2:** `npm run lint:abap` → testler derlenebilir olmalı (sınıflar henüz yoksa abaplint "unknown class" hatası verir — beklenen).
- [ ] **Step 3:** Tablolar ve sınıflar.
- [ ] **Step 4:** `npm run lint:abap` → temiz.
- [ ] **Step 5:** Commit `feat(core): ayarlar, depo kaydı, kullanıcı dili`.

### Task 4: Dosya kuralları ve içerik özeti

**Files:**
- Create (core): `ZCL_DH_FILE_RULES` + testler.

**Interfaces:**
- Consumes: `ZCL_DH_CONFIG` (Task 3).
- Produces: `ZCL_DH_FILE_RULES=>check( iv_file_name TYPE string iv_size TYPE int8 ) RAISING zcx_dh` · `=>sha256( iv_content TYPE xstring ) RETURNING VALUE(rv) TYPE zdh_sha256` (`cl_abap_message_digest=>calculate_hash_for_raw`, `SHA256`, küçük harf hex) · `=>extension( iv_file_name TYPE string ) RETURNING VALUE(rv) TYPE string` (son noktadan sonrası, küçük harf; yoksa boş).

- [ ] **Step 1: Testler:** `uppercase_ext_allowed` (`RAPOR.PDF` geçer), `no_extension_rejected_002`, `double_ext_uses_last` (`a.pdf.exe` → `002`), `zero_bytes_rejected_001`, `over_limit_rejected_003` (sınır 1 MB, boyut 1 048 577), `sha256_known_value` (`'616263'` → `ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad`).
- [ ] **Step 2:** Sınıf.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(core): dosya kuralları ve SHA-256`.

### Task 5: Saklama katmanı

**Files:**
- Create (core): `ZIF_DH_STORAGE`, `ZCL_DH_STORAGE_DB`, `ZCL_DH_STORAGE_CS`, `ZCL_DH_STORAGE_FACTORY`, tablo `ZDH_CONTENT_DEV` (`client, storage_id CHAR40, content RAWSTRING, mime CHAR128`) + testler (DB ve factory).

**Interfaces:**
- Consumes: `ZCL_DH_CONFIG=>get_repo` (Task 3).
- Produces:
  ```abap
  INTERFACE zif_dh_storage.
    METHODS create IMPORTING iv_content TYPE xstring iv_mime TYPE string iv_file_name TYPE string
                   RETURNING VALUE(rv_storage_id) TYPE string RAISING zcx_dh.
    METHODS read   IMPORTING iv_storage_id TYPE string RETURNING VALUE(rv_content) TYPE xstring RAISING zcx_dh.
    METHODS delete IMPORTING iv_storage_id TYPE string RAISING zcx_dh.
  ENDINTERFACE.
  ```
  `ZCL_DH_STORAGE_FACTORY=>get( iv_repo_id TYPE zdh_repo_id ) RETURNING VALUE(ro) TYPE REF TO zif_dh_storage RAISING zcx_dh` (repo `DB` + üretim → `022`; `CS` → `ZCL_DH_STORAGE_CS` repo kimliğiyle). `ZCL_DH_STORAGE_FACTORY=>inject( iv_repo_id io_storage )` yalnız test için (`FOR TESTING` arkadaşlığıyla).
  CS uygulaması: `SCMS_DOC_CREATE` (`mandt`, `stor_cat` boş, `crep_id`, `doc_prot`, `content_bin` tablosuna `SCMS_XSTRING_TO_BINARY`), `SCMS_DOC_READ`, `SCMS_DOC_DELETE`; dönen `doc_id` = storage_id. RFC hata → `021` (attr1 = sy-msgv1).

- [ ] **Step 1: Testler:** `db_roundtrip` (create → read aynı xstring), `db_delete_then_read_raises_021`, `factory_db_in_production_raises_022` (test ortamı `is_production` sahte = true), `factory_unknown_repo_raises_020`.
- [ ] **Step 2:** Arayüz ve sınıflar (CS uygulaması testsiz: sistemde entegrasyon testi, `docs/kurulum.md` kabul adımı).
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(core): saklama arayüzü, DB ve Content Server uygulamaları`.

### Task 6: Denetim ve KVKK erişim günlüğü

**Files:**
- Create (core): tablolar `ZDH_AUDIT` (`client, log_id ZDH_UUID, ts TIMESTAMPL, uname, obj_type CHAR10, obj_id ZDH_UUID, action CHAR10, detail STRING`), `ZDH_ACCESS_LOG` (`client, log_id, ts, uname, doc_id, ver_no INT4, action ZDH_ACTION_LOG CHAR4: VIEW/PREV/DOWN`); `ZCL_DH_AUDIT` + testler.

**Interfaces:**
- Produces: `ZCL_DH_AUDIT=>log( iv_obj_type TYPE csequence iv_obj_id TYPE zdh_uuid iv_action TYPE csequence iv_detail TYPE string OPTIONAL )` · `=>log_access( iv_doc_id TYPE zdh_uuid iv_ver_no TYPE i iv_action TYPE csequence )`. Her ikisi yalnız INSERT; RAP kaydetme sırasında çağrılabilir (COMMIT yok).

- [ ] **Step 1: Testler:** `log_inserts_row_with_user_and_ts`, `access_log_inserts_row`. Ayrıca abaplint özel kuralı: `ZDH_AUDIT`/`ZDH_ACCESS_LOG` için `UPDATE`/`DELETE`/`MODIFY` yasak (abaplint `forbidden_identifier` ile `/(UPDATE|DELETE|MODIFY)\s+zdh_(audit|access_log)/i`).
- [ ] **Step 2:** Tablolar, sınıf, abaplint kuralı.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(core): denetim ve erişim günlüğü`.

### Task 7: Organizasyon, roller ve düzleştirilmiş birim ağacı

**Files:**
- Create (core): tablolar `ZDH_ORG` (`client, org_id ZDH_UUID, parent_id, code CHAR20, kind CHAR1 S=sektör U=birim`), `ZDH_ORGT` (`client, org_id, lang ZDH_LANG, text`), `ZDH_ORG_FLAT` (`client, ancestor_id, org_id, depth INT4`), `ZDH_ROLE` (`client, role_id, code CHAR20`), `ZDH_ROLET`, `ZDH_ROLE_PERM` (`client, role_id, doctype CHAR20 '*'=tümü, action ZDH_ACTION`), `ZDH_USER_ROLE` (`client, uname, role_id, org_id, incl_sub ABAP_BOOL, conf_level ZDH_CONF_LEVEL`); sınıf `ZCL_DH_ORG_FLATTEN` + testler.

**Interfaces:**
- Produces: `ZCL_DH_ORG_FLATTEN=>rebuild( )` — `ZDH_ORG_FLAT`'ı baştan yazar: her birim kendi atası (depth 0) + tüm üstleri. Döngü varsa `zcx_dh` (yeni mesaj `042` "Organizasyon ağacında döngü").

- [ ] **Step 1: Testler:** `three_levels` (A > B > C → C'nin ataları C/0, B/1, A/2; toplam 6 satır), `cycle_raises_042`, `rebuild_is_idempotent`.
- [ ] **Step 2:** Tablolar ve sınıf (mesaj `042` ekle).
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(core): organizasyon, roller, düzleştirilmiş ağaç`.

### Task 8: Belge türü, indeks alanları, seçim listeleri ve indeks doğrulayıcı

**Files:**
- Create (doc): tablolar `ZDH_DTYPE` (`client, doctype CHAR20, repo_id, retention_months INT4, kvkk ABAP_BOOL, conf_default ZDH_CONF_LEVEL, version_mode CHAR1 A/M, active`), `ZDH_DTYPET` (`client, doctype, lang, text`), `ZDH_DTFLD` (`client, doctype, field CHAR30, ftype CHAR1 C/N/D, length INT4, required, searchable, facet, vlist CHAR20, seq INT4`), `ZDH_DTFLDT`, `ZDH_DUPKEY` (`client, doctype, field`), `ZDH_VLIST` (`client, vlist`), `ZDH_VLISTV` (`client, vlist, value CHAR60, seq`), `ZDH_VLISTT` (`client, vlist, value, lang, text`); sınıf `ZCL_DH_INDEX_VALIDATOR` + testler.

**Interfaces:**
- Produces:
  ```abap
  TYPES: BEGIN OF ty_index_value, field TYPE zdh_techname, value TYPE string, END OF ty_index_value,
         tt_index_values TYPE STANDARD TABLE OF ty_index_value WITH KEY field.
  " (ZIF_DH_TYPES arayüzünde tanımlanır; sonraki görevler bunu kullanır)
  ```
  `ZCL_DH_INDEX_VALIDATOR=>validate( iv_doctype TYPE zdh_doctype it_values TYPE zif_dh_types=>tt_index_values ) RAISING zcx_dh` — sırayla: zorunlu (`010`), tip (`011`: N sayısal, D `YYYY-MM-DD`), uzunluk (`012`), seçim listesi (`013`). `=>normalize_for_search( iv_value TYPE string ) RETURNING VALUE(rv) TYPE string` — Türkçe uyumlu büyük harf: önce `i→İ`, `ı→I` eşleme, sonra `to_upper`; boşluk kırpma.
  Yeni: `ZIF_DH_TYPES` (core) — ortak tipler.

- [ ] **Step 1: Testler:** `missing_required_010`, `numeric_field_rejects_abc_011`, `date_field_rejects_31_02_011`, `length_exceeded_012`, `value_not_in_list_013`, `optional_empty_ok`, `normalize_turkish` (`'istanbul'`, `'İstanbul'`, `'İSTANBUL'` → hepsi `'İSTANBUL'`; `'ırmak'` → `'IRMAK'`).
- [ ] **Step 2:** Tablolar, `ZIF_DH_TYPES`, sınıf.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(doc): belge türü, indeks alanları, doğrulayıcı`.

### Task 9: Kabinet, klasörler ve klasör erişim hesabı

**Files:**
- Create (doc): tablolar `ZDH_CAB_TPL` (`client, tpl_id, code`), `ZDH_CAB_LVL` (`client, tpl_id, seq, name_pattern CHAR80, doctypes STRING`), `ZDH_FOLDER` (`client, folder_id, parent_id, tpl_id, org_id, code`), `ZDH_FOLDERT`, `ZDH_FOLDER_ACL` (`client, folder_id, principal_kind CHAR1 U/R, principal CHAR40, effect CHAR1 A/D, inherit ABAP_BOOL`), `ZDH_FOLDER_EFF` (`client, folder_id, principal_kind, principal, blocked ABAP_BOOL`); sınıf `ZCL_DH_FOLDER_ACL_CALC` + testler.

**Interfaces:**
- Produces: `ZCL_DH_FOLDER_ACL_CALC=>rebuild( )` — tüm ağaç için `ZDH_FOLDER_EFF` yazar. Kurallar (spec §15.2): devralınan kurallar aşağı iner; aynı klasörde `D` > `A`; kullanıcı kuralı rol kuralından önce; `A` yalnız üstten gelen `D`'yi kaldırmak için anlamlıdır (kapsam genişletmez). `=>is_blocked( iv_folder_id iv_uname ) RETURNING VALUE(rv) TYPE abap_bool` — kullanıcı satırı varsa o; yoksa kullanıcının rollerinden herhangi biri engelliyse ve hiçbiri açıkça izin vermiyorsa engelli.

- [ ] **Step 1: Testler:** `deny_on_parent_blocks_child`, `allow_on_child_overrides_inherited_deny`, `deny_and_allow_same_folder_deny_wins`, `user_rule_beats_role_rule` (rol D, kullanıcı A → açık), `no_inherit_flag_stops_at_folder`, `deep_tree_10_levels`.
- [ ] **Step 2:** Tablolar ve sınıf.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(doc): kabinet şablonu, klasör ağacı, erişim hesabı`.

### Task 10: Belge tabloları ve mükerrer kontrolü

**Files:**
- Create (doc): tablolar `ZDH_DOC` (`client, doc_id, doctype, title CHAR120, org_id, conf_level, status CHAR1 A/T(çöp), cur_ver INT4, trashed_at TIMESTAMPL, created_by, created_at, changed_by, changed_at, local_last_changed TIMESTAMPL, last_changed TIMESTAMPL`), `ZDH_DOC_VER` (`client, doc_id, ver_no INT4, file_name CHAR255, mime CHAR128, size INT8, sha256, repo_id, storage_id CHAR40, content RAWSTRING (yalnız yükleme aktarımı; kaydetmeden sonra boşaltılır), dup_reason STRING, uploaded_by, uploaded_at`), `ZDH_DOC_OBJ` (`client, doc_id, bo_type CHAR10, bo_key CHAR70`), `ZDH_FOLDER_DOC` (`client, folder_id, doc_id`), `ZDH_INDEX` (`client, doc_id, field, value_c CHAR255, value_n DEC31_10, value_d DATS, value_s CHAR255 (normalize)`; ikincil indeks `field, value_s`); sınıf `ZCL_DH_DUPLICATE` + testler.

**Interfaces:**
- Consumes: `ZCL_DH_INDEX_VALIDATOR=>normalize_for_search` (Task 8), `ZCL_DH_AUTH=>can_read` (Task 11 — bu görevde arayüz `ZIF_DH_VISIBILITY` üzerinden enjekte edilir, böylece sıra bağımlılığı olmaz).
- Produces:
  ```abap
  TYPES: BEGIN OF ty_dup_hit, kind TYPE c LENGTH 1, " H=içerik, K=indeks anahtarı
           visible TYPE abap_bool, doc_id TYPE zdh_uuid, title TYPE string, END OF ty_dup_hit,
         tt_dup_hits TYPE STANDARD TABLE OF ty_dup_hit WITH EMPTY KEY.   " ZIF_DH_TYPES içinde
  ```
  `ZCL_DH_DUPLICATE=>find( iv_doctype iv_sha256 it_values io_visibility TYPE REF TO zif_dh_visibility OPTIONAL ) RETURNING VALUE(rt) TYPE zif_dh_types=>tt_dup_hits` — görünmeyen isabetlerde `doc_id`/`title` boş, `visible = abap_false`. Çöp kutusundakiler dahil. `ZIF_DH_VISIBILITY~can_read( iv_doc_id ) RETURNING VALUE(rv) TYPE abap_bool`.

- [ ] **Step 1: Testler:** `same_hash_visible_returns_title`, `same_hash_invisible_hides_title`, `index_key_match_two_fields`, `index_key_partial_match_no_hit`, `doctype_without_dupkey_skips_key_check`, `trashed_doc_still_detected`.
- [ ] **Step 2:** Tablolar, `ZIF_DH_VISIBILITY` (core), sınıf.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(doc): belge tabloları ve mükerrer kontrolü`.

### Task 11: Yetki — kullanıcı kapsamı CDS, DCL ve ZCL_DH_AUTH

**Files:**
- Create (core/doc): yetki nesnesi `ZDH_APP` (`ACTVT`: 16 = kullan, 02 = yönet) `.suso.xml`; CDS `ZI_DH_UserScope` (kullanıcı × doctype × action × org_id (düzleştirilmiş, `incl_sub` hesaba katılmış) × conf_level, `$session.user` ile değil parametresiz: tüm kullanıcılar, DCL'de süzülür); CDS `ZI_DH_DocVisible` (doc_id × uname: birim+tür `RD` izni ∧ conf_level ≤ kullanıcı seviyesi ∧ (klasörsüz ∨ engelsiz en az bir klasör)); `ZCL_DH_AUTH` (+ `ZIF_DH_VISIBILITY` uygular) + testler (`cl_cds_test_environment`).

**Interfaces:**
- Produces: `ZCL_DH_AUTH=>get( ) RETURNING VALUE(ro) TYPE REF TO zcl_dh_auth` · `can_read( iv_doc_id ) ` · `can( iv_action TYPE zdh_action iv_doctype iv_org_id ) RETURNING VALUE(rv) TYPE abap_bool` · `check( iv_action iv_doctype iv_org_id ) RAISING zcx_dh` (`040`) · `is_admin( )` (`AUTHORITY-CHECK OBJECT 'ZDH_APP' ID 'ACTVT' FIELD '02'`). DCL kalıbı (her belge tüketim görünümü için):
  ```
  where doc_id = ( exists in ZI_DH_DocVisible where uname = aspect user )  " doc_id üzerinden
  ```
  (DCL alt sorgu desteklemediğinden: `ZI_DH_DocVisible`'a `_Visible` ilişkisi ve `where _Visible.uname ?= aspect user`.)

- [ ] **Step 1: Testler (CDS test ortamı + OSQL):** `no_role_sees_nothing`, `role_on_parent_unit_with_incl_sub_sees_child_unit_doc`, `role_without_incl_sub_does_not_see_child`, `conf_level_above_user_hidden`, `doc_in_blocked_and_open_folder_visible`, `doc_only_in_blocked_folder_hidden`, `wildcard_doctype_perm`.
- [ ] **Step 2:** Yetki nesnesi, CDS'ler, DCL `ZI_DH_DocVisible` için gerekli değil (iç görünüm), sınıf.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(core): yetki kapsamı, görünürlük CDS'i, ZCL_DH_AUTH`.

### Kontrol noktası A (kullanıcı, sistemde)

- [ ] abapGit ile `ZDOCHUB` paketini çek, etkinleştir. ABAP Unit'i paket üzerinde çalıştır. Beklenen: Task 3–11 testlerinin tümü yeşil. Sonuçları bildir; kırmızılar Task 12'den önce düzeltilir.

### Task 12: Dil — metin CDS'leri

**Files:**
- Create (core/doc): `ZI_DH_UserLang` (`$session.user` → `ZCL_DH_LANGUAGE` mantığının CDS karşılığı: `ZDH_USER_PREF.lang`, yoksa `$session.system_language` → `case` ile en/tr/ru, yoksa `en`); metin görünümleri `ZI_DH_DocTypeText`, `ZI_DH_FieldText`, `ZI_DH_FolderText`, `ZI_DH_OrgText`, `ZI_DH_RoleText`, `ZI_DH_VListText` — her biri `text` alanını `coalesce( kullanıcı dili, en, teknik ad )` ile verir.

**Interfaces:**
- Produces: her metin görünümü `{ key <anahtarlar>, Text : abap.char(80) }` — RAP/tüketim görünümleri `_Text` ilişkisiyle kullanır (`@ObjectModel.text.element: ['Text']`).

- [ ] **Step 1: Testler (`cl_cds_test_environment`):** `user_pref_uz_returns_uz_text`, `missing_uz_falls_back_en`, `missing_all_returns_techname`.
- [ ] **Step 2:** CDS'ler.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat: kullanıcı diline göre metin CDS'leri`.

### Task 13: RAP — Belge iş nesnesi

**Files:**
- Create (doc): `ZR_DH_Document` (kök, `ZDH_DOC`), `ZR_DH_DocVersion` (`ZDH_DOC_VER`; `content` için `@Semantics.largeObject: { mimeType: 'Mime', fileName: 'FileName', contentDispositionPreference: #INLINE }`), `ZR_DH_DocIndex`, `ZR_DH_DocFolder`, `ZR_DH_DocObject`; BDEF `ZR_DH_Document` (managed, `with additional save`, `lock master`, `authorization master ( instance, global )`, etag `local_last_changed`); davranış sınıfı `ZBP_R_DH_DOCUMENT` (`lhc_document`, `lsc_document`); tüketim `ZC_DH_Document` (+ alt), DDLX'ler, DCL `ZC_DH_DOCUMENT` (Task 11 kalıbı); testler `ltcl_document` (`cl_botd_txbufdbl_bo_test_env` ile tampon dublörü + `ZCL_DH_STORAGE_FACTORY=>inject`).

**Interfaces:**
- Consumes: Task 4 (`check`, `sha256`), Task 5 (`ZCL_DH_STORAGE_FACTORY`), Task 6 (`ZCL_DH_AUDIT`), Task 8 (`validate`, `normalize_for_search`), Task 10 (`find`), Task 11 (`ZCL_DH_AUTH`).
- Produces (OData V4 varlıkları `ZUI_DH_MAIN_O4` içinde, Task 16): `Document` (+ `_Versions`, `_Index`, `_Folders`, `_Objects`); eylemler: `uploadNewVersion` (parametre `ZA_DH_NewVersion { FileName, Mime, Content (LOB), DupReason }`), `moveToTrash`, `restore`; statik işlev `checkDuplicate( DocType, Sha256, IndexJson ) → ZA_DH_DupHit[]` (`IndexJson` = `[{"field":"..","value":".."}]`).
  Davranış: belirlemeler `setHash` (sürüm create: `sha256`, `size`), `setDefaults` (conf_level = tür varsayılanı, status `A`, cur_ver 1, org_id boşsa hedef klasörün birimi); doğrulamalar `validateIndex`, `validateFile`, `validateDuplicate` (isabet varsa ve `DupReason` boşsa `033`), `validateRepo` (türün deposu: `020`); yetki: create `UP`, update `CH`, `moveToTrash` `DL`; ek kaydetme: her yeni sürüm için `storage->create`, `storage_id` yaz, `content` boşalt; denetim `log( 'DOC', id, 'CREATE'|'NEWVER'|'TRASH'|'RESTORE' )`; `ZDH_INDEX.value_s` = normalize.

- [ ] **Step 1: Testler:** `create_with_index_and_folder_ok` (sahte saklama → storage_id dolu, content boş), `create_missing_required_index_fails_010`, `create_duplicate_without_reason_fails_033`, `create_duplicate_with_reason_ok_and_reason_saved`, `repo_missing_fails_020_nothing_saved`, `new_version_increments_cur_ver`, `trash_then_restore`, `restore_active_doc_fails_050`, `user_without_up_permission_fails_040`.
- [ ] **Step 2:** CDS, BDEF, davranış sınıfı, tüketim, DDLX, DCL.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(doc): RAP belge iş nesnesi`.

### Task 14: İçerik okuma (önizleme/indirme) ve KVKK günlüğü

**Files:**
- Create (doc): özel varlık `ZC_DH_VersionContent` (`DocId, VerNo, FileName, Mime, Content @Semantics.largeObject`) + sorgu sınıfı `ZCL_DH_Q_CONTENT` (`IF_RAP_QUERY_PROVIDER`); BDEF'siz salt okunur; testler.

**Interfaces:**
- Consumes: `ZCL_DH_AUTH=>can_read`, `ZCL_DH_STORAGE_FACTORY`, `ZCL_DH_AUDIT=>log_access`.
- Produces: `GET .../VersionContent(DocId=..,VerNo=..)/Content` → ikili içerik. Yetkisizse boş sonuç (varlık bulunamadı), içerik hiç okunmaz. KVKK türünde her okuma `log_access( 'PREV' )`; istek `sap-dh-download=X` başlığı/parametresi taşıyorsa `'DOWN'`. Belge sayfası açılışı için `Document` üzerinde `registerView` eylemi (KVKK türünde `VIEW` yazar, diğerlerinde hiçbir şey).
- Not: Özel varlıkta LOB desteği sistemde doğrulanmalı (spec §12). Desteklenmiyorsa yedek: aynı sınıf bir OData V2 medya servisi (`ZDH_CONTENT_SRV`, SEGW `GET_STREAM`) arkasına alınır; UI yalnız URL değiştirir.

- [ ] **Step 1: Testler:** `unauthorized_returns_no_row_and_no_storage_read` (sahte saklama çağrı sayacı 0), `kvkk_type_logs_prev`, `non_kvkk_type_logs_nothing`, `register_view_logs_view_for_kvkk`.
- [ ] **Step 2:** Özel varlık, sorgu sınıfı, eylem.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(doc): içerik okuma ve KVKK erişim günlüğü`.

### Task 15: Arama ve faset sayıları

**Files:**
- Create (doc): özel varlıklar `ZC_DH_SearchResult` (`DocId, DocType, DocTypeText, Title, OrgText, CurVer, ChangedAt, Status`) ve `ZC_DH_FacetCount` (`Field, Value, ValueText, Cnt`); sorgu sınıfları `ZCL_DH_Q_SEARCH`, `ZCL_DH_Q_FACET`; yardımcı `ZCL_DH_SEARCH` (ortak koşul oluşturucu) + testler.

**Interfaces:**
- Consumes: `normalize_for_search` (Task 8), `ZI_DH_DocVisible` (Task 11), metin CDS'leri (Task 12).
- Produces: OData filtreleri: `DocType eq`, `Folder eq` (alt klasörler dahil), `Status eq` (varsayılan `A`), `$search` (başlık + aranabilir indeksler, normalize, `LIKE %..%`), indeks koşulları özel parametre `IndexFilter` (JSON: `[{"field":"X","op":"EQ|CP|BT|GE|LE","low":"..","high":".."}]`). `ZCL_DH_SEARCH=>build( is_request ) RETURNING VALUE(rv_where) TYPE string` dinamik `WHERE` (yalnız beyaz listedeki sütunlar, değerler `cl_abap_dyn_prg=>quote` ile). Görünürlük her zaman `ZI_DH_DocVisible` üzerinden `uname = sy-uname` birleşimi. Faset: yalnız `facet = X` alanları + `DocType` + `Org`; ilk 20 değer, sayıya göre azalan.

- [ ] **Step 1: Testler:** `no_role_returns_empty`, `facet_counts_exclude_invisible` (2 görünür + 3 görünmez aynı değer → Cnt 2), `search_turkish_case` (`istanbul` → `İSTANBUL` değerli belgeyi bulur), `index_filter_bt_numeric`, `index_filter_injection_quoted` (`low = "x' OR '1'='1"` → 0 sonuç, kısa devre yok), `trashed_excluded_by_default`, `folder_filter_includes_subfolders`.
- [ ] **Step 2:** Özel varlıklar ve sınıflar.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(doc): arama ve faset sayıları`.

### Task 16: RAP — Klasör ve yönetim nesneleri, servis

**Files:**
- Create (doc/admin): `ZR_DH_Folder` (managed, draftsız; alt `_Acl`, `_Text`; eylemler `move( NewParent )`; silme yalnız boşsa `041`; kaydetmeden sonra `ZCL_DH_FOLDER_ACL_CALC=>rebuild`); `ZC_DH_FolderUsage` (klasör × belge sayısı × toplam boyut, DCL'li); draftlı managed: `ZR_DH_DocType` (+`_Field`,`_DupKey`,`_Text`), `ZR_DH_CabinetTpl` (+`_Level`), `ZR_DH_Org` (+`_Text`; kaydetmeden sonra `ZCL_DH_ORG_FLATTEN=>rebuild`), `ZR_DH_Role` (+`_Perm`,`_Text`), `ZR_DH_UserRole` (kaydetmeden sonra `ZCL_DH_FOLDER_ACL_CALC=>rebuild`), `ZR_DH_ValueList` (+`_Value`,`_Text`), `ZR_DH_Repo`, `ZR_DH_Config`, `ZR_DH_UserPref` (kullanıcı yalnız kendi satırı); salt okunur `ZC_DH_Audit`, `ZC_DH_AccessLog`; tüketim görünümleri + DDLX; servis tanımı `ZUI_DH_MAIN`, bağlama `ZUI_DH_MAIN_O4` (OData V4 UI). Yönetim nesnelerinde yetki: `ZCL_DH_AUTH=>is_admin( )` (global). Testler: klasör ve yönetim davranışları.

**Interfaces:**
- Produces: OData V4 varlık kümeleri: `Document, DocVersion, DocIndex, DocFolder, VersionContent, SearchResult, FacetCount, Folder, FolderAcl, FolderUsage, DocType, DocTypeField, DocTypeDupKey, CabinetTpl, CabinetLevel, Org, Role, RolePerm, UserRole, ValueList, ValueListValue, Repo, Config, UserPref, Audit, AccessLog` + metin varlıkları. UI görevleri yalnız bu adları kullanır.

- [ ] **Step 1: Testler:** `folder_delete_nonempty_fails_041`, `folder_move_into_own_child_fails` (yeni mesaj `043`), `org_save_rebuilds_flat`, `doctype_field_vlist_must_exist`, `non_admin_cannot_change_doctype_040`, `user_pref_only_own_row`, `config_db_storage_in_production_fails_022`.
- [ ] **Step 2:** Tüm CDS/BDEF/sınıf/DDLX/servis nesneleri.
- [ ] **Step 3:** `npm run lint:abap` → temiz.
- [ ] **Step 4:** Commit `feat(admin): klasör ve yönetim iş nesneleri, OData V4 servisi`.

### Kontrol noktası B (kullanıcı, sistemde)

- [ ] abapGit ile çek, etkinleştir; ABAP Unit tüm paket. `ZUI_DH_MAIN_O4` servis bağlamasını yayınla (`/IWFND/V4_ADMIN` ile Fiori sunucusunda servis grubunu ekle). Tarayıcıdan `$metadata` açılır. Özel varlıkta LOB (Task 14 notu) çalışıyor mu bildir.

### Task 17: UI araçları ve ortak kütüphane `zdh.lib`

**Files:**
- Create: `ui/package.json` (`@ui5/cli`, `@ui5/linter`, `karma`, `karma-ui5`, `karma-chrome-launcher`, `echarts@6`, `pdfjs-dist@4`, `utif`, `@uppy/core @uppy/dashboard @uppy/xhr-upload`), `ui/karma.conf.js` (ChromeHeadless, `CHROME_BIN` boşsa `/opt/pw-browsers/chromium`), `ui/scripts/copy-thirdparty.mjs`, `ui/zdh.lib/ui5.yaml`, `ui/zdh.lib/src/zdh/lib/{library.js, manifest.json, messagebundle*.properties}`, `ui/zdh.lib/src/zdh/lib/thirdparty/` (betikle dolar, git'e eklenir), kontroller: `EChart.js`, `echartsTheme.js`, `DocPreview.js`, `Uploader.js`, `formatter.js`; testler `ui/zdh.lib/test/zdh/lib/qunit/*.qunit.js`.

**Interfaces:**
- Produces:
  - `zdh.lib.EChart` (sap.ui.core.Control): özellikler `option: object`, `height: sap.ui.core.CSSSize = "300px"`, `renderer: "canvas"|"svg"`; olay `chartClick({ name, value, data })`; yöntemler `exportPng() → string (dataURL)`. Tema `zdh-maki` (açık/koyu, prototip `index.html` `:root` renklerinden: `--accent #0064D9`, `--good #256F3A`, `--warn #A93E00`, `--bad #AA0808`, `--violet #5D36FF`, `--ink #1D2D3E`, `--muted #556B82`); `aria.enabled: true`, `aria.decal.show: true`; yerel ayar UI5 diline göre (`EN/TR/RU`, `uz` → EN biçimleri + i18n eksen metinleri).
  - `zdh.lib.DocPreview`: `src: string`, `mime: string`; PDF → PDF.js (sayfa küçük resimleri + yakınlaştırma), TIFF → UTIF.js çoklu sayfa, resim → `<img>`, diğer → indirme bağlantısı. `src` yetkisiz/404 → "Önizleme yok" mesajı.
  - `zdh.lib.Uploader`: Uppy Dashboard; `maxFileSizeMb`, `allowedExtensions` (sunucudaki `Config`'ten), olay `filesReady([{ file, name, size, type }])`. Dosyayı kendisi göndermez; gönderim uygulamanın OData V4 bağlamında (LOB `PUT`).
  - `zdh.lib.formatter`: `fileSize(bytes) → "1,2 MB"` (yerel ayara göre), `status(code) → i18n`, `mimeIcon(mime) → sap-icon`.

- [ ] **Step 1: Testler:** `EChart applies zdh-maki theme`, `EChart re-renders on setOption`, `EChart chartClick fires with data`, `formatter.fileSize 1288490 → "1,2 MB" (tr), "1.2 MB" (en)`, `DocPreview chooses pdf/tiff/img/download by mime`, `Uploader rejects .exe and >max`.
- [ ] **Step 2:** Çalıştır: `cd ui && npm test` → Beklenen: FAIL (modüller yok).
- [ ] **Step 3:** Kütüphane, kontroller, `copy-thirdparty.mjs`.
- [ ] **Step 4:** `cd ui && npm run lint && npm test` → Beklenen: tüm testler PASS, lint temiz.
- [ ] **Step 5:** Commit `feat(ui): zdh.lib ortak kütüphane (ECharts, önizleme, yükleme)`.

### Task 18: Çeviriler ve ortak tasarım

**Files:**
- Create: `ui/zdh.lib/src/zdh/lib/i18n/i18n{,_en,_tr,_ru,_uz}.properties` (ortak metinler), `ui/zdh.lib/src/zdh/lib/themes/base/library.source.less` (prototip `index.html` CSS'inden kart, pill, chip, kpi, tabs; Horizon üzerine), `ui/scripts/port-i18n.mjs` (prototip `i18n.js` → properties; çıktılar commitlenir).

**Interfaces:**
- Produces: CSS sınıfları `zdhCard`, `zdhPill zdhPill--good|warn|bad|info|neutral|violet`, `zdhChip`, `zdhKpi`; i18n anahtar önekleri `common.*`, `doc.*`, `cab.*`, `upload.*`, `admin.*`, `msg.*`.

- [ ] **Step 1: Test:** `i18n keys identical across en/tr/ru/uz` (QUnit: her dosyada aynı anahtar kümesi, boş değer yok).
- [ ] **Step 2:** `npm test` → FAIL.
- [ ] **Step 3:** Port betiği, properties, LESS.
- [ ] **Step 4:** `npm run lint && npm test` → PASS.
- [ ] **Step 5:** Commit `feat(ui): dört dilli metinler ve MAKİ stili`.

### Task 19: Belge gezgini ve Belge sayfası (`zdh.explorer`)

**Files:**
- Create: `ui/zdh.explorer/` (FE V4: `ListReport` → `SearchResult`, `ObjectPage` → `Document`), `ext/fragment/FacetPanel.fragment.xml` + `ext/controller/FacetPanel.controller.js` (`FacetCount`'u aynı filtrelerle okur, tıklayınca filtre ekler; ECharts yatay çubuk), `ext/fragment/Preview.fragment.xml` (`zdh.lib.DocPreview`, `src` = `VersionContent(...)/Content`), `ext/controller/ObjectPageExt.js` (sayfa açılışında `registerView`), `test/` (OPA5 mock sunucu ile: `@sap-ux/ui5-middleware-fe-mockserver`, `localService/metadata.xml` + JSON veri).

**Interfaces:**
- Consumes: Task 16 varlık adları, Task 17 kontrolleri, Task 18 metinleri.
- Produces: FLP hedefi `DocHubDocument-display` (nesne sayfası, parametre `DocId`), `DocHubDocument-search`.

- [ ] **Step 1: Testler (OPA5, mock sunucu):** `list shows SearchResult rows`, `facet click adds filter and refreshes counts`, `object page shows index table and versions`, `preview renders pdf`, `register view called once on open`.
- [ ] **Step 2:** `npm test -w zdh.explorer` → FAIL.
- [ ] **Step 3:** Uygulama.
- [ ] **Step 4:** `npm run lint && npm test` → PASS.
- [ ] **Step 5:** Commit `feat(ui): belge gezgini ve belge sayfası`.

### Task 20: Belge yükle (`zdh.upload`)

**Files:**
- Create: `ui/zdh.upload/` (freestyle UI5, OData V4 model `ZUI_DH_MAIN_O4`): görünüm `Upload.view.xml` (sol: `zdh.lib.Uploader`; sağ: belge türü seçimi, türe göre dinamik indeks formu, hedef klasör seçici, birim, başlık), `controller/Upload.controller.js`, `model/IndexForm.js` (DocTypeField → form alanları), test.

**Interfaces:**
- Consumes: `DocType`, `DocTypeField`, `ValueListValue`, `Folder`, `Document` (deep create: `_Versions`, `_Index`, `_Folders`), `checkDuplicate`.
- Produces: FLP hedefi `DocHubDocument-upload` (isteğe bağlı `Folder` parametresi).
  Akış: dosyalar seçilir → SHA-256 tarayıcıda (`crypto.subtle.digest`) → `checkDuplicate` → isabet varsa iletişim kutusu (görünürse bağlantı; görünmezse `msg.dupHidden`; devam için gerekçe zorunlu) → deep create → sürüm `Content` LOB `PUT` → başarı/hata listesi dosya başına.

- [ ] **Step 1: Testler:** `IndexForm builds required/number/date/list fields`, `required empty blocks submit`, `duplicate visible shows link`, `duplicate hidden shows generic text and requires reason`, `one failing file does not stop others`.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Uygulama.
- [ ] **Step 4:** PASS + lint.
- [ ] **Step 5:** Commit `feat(ui): belge yükleme`.

### Task 21: Kabinetler (`zdh.cabinet`)

**Files:**
- Create: `ui/zdh.cabinet/` (freestyle): `Cabinet.view.xml` (sol `sap.m.Tree` — `Folder` hiyerarşisi tembel yükleme; sağ üst `zdh.lib.EChart` ağaç haritası `FolderUsage`'dan; sağ alt `SearchResult` tablosu `Folder eq` filtresiyle), klasör oluştur/yeniden adlandır/taşı/sil iletişim kutuları, test.

**Interfaces:**
- Consumes: `Folder` (+`move`), `FolderUsage`, `SearchResult`.
- Produces: FLP hedefi `DocHubCabinet-display`. Ağaç haritasında kutuya tıklama klasörü seçer; tabloda satır → `DocHubDocument-display`.

- [ ] **Step 1: Testler:** `tree loads children lazily`, `treemap built from FolderUsage (value=size, name=text)`, `treemap click selects folder`, `delete non-empty shows 041 message`.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Uygulama.
- [ ] **Step 4:** PASS + lint.
- [ ] **Step 5:** Commit `feat(ui): kabinetler ve doluluk haritası`.

### Task 22: Yönetim (`zdh.admin`)

**Files:**
- Create: `ui/zdh.admin/` (FE V4, tek uygulama, çok sayfa: rota başına `ListReport`+`ObjectPage`): Belge türleri, Kabinet şablonları, Organizasyon (ağaç tablo), Roller, Kullanıcı atamaları, Seçim listeleri, Depolar, Ayarlar, Denetim günlüğü, KVKK erişim günlüğü, Dilim (UserPref); açılış sayfası = kart listesi (özel sayfa, prototip "Yönetim" kartları); test (mock sunucu).

**Interfaces:**
- Consumes: Task 16 yönetim varlıkları.
- Produces: FLP hedefleri `DocHubAdmin-manage` (yönetici), `DocHubUserPref-manage` (herkes).

- [ ] **Step 1: Testler:** `start page lists 11 cards`, `doctype object page shows fields table with vlist value help`, `config page warns when DB storage chosen`, `audit list is read-only (no create/delete buttons)`.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** Uygulama.
- [ ] **Step 4:** PASS + lint.
- [ ] **Step 5:** Commit `feat(ui): yönetim ekranları`.

### Task 23: Kurulum belgesi, FLP içeriği ve kabul testi

**Files:**
- Create: `docs/kurulum.md`, `ui/*/ui5-deploy.yaml` (hedef sistem URL'si ve paket boş; `ZDOCHUB` / transport ortam değişkeninden), `abap/src/admin/` PFCG rol şablonları için açıklama (rol `ZDH_USER`, `ZDH_ADMIN`: `ZDH_APP` 16/02 + `S_SERVICE` + FLP katalog), FLP katalog ve grup tanımı (`/UI2/FLPD_CUST` adım adım).

**Interfaces:**
- Produces: kullanıcının izleyeceği sıra: abapGit çekme → etkinleştirme → `ZDH_CONFIG` ilk değerleri (otomatik: `ZCL_DH_SETUP=>seed( )` raporu `ZDH_SETUP` — varsayılan ayarlar, `DB` deposu `ZD` geliştirme için) → servis yayını → UI dağıtımı → FLP → PFCG → kabul testi (spec §11 sırası, yetkili ve yetkisiz kullanıcı).

- [ ] **Step 1: Test:** `ZCL_DH_SETUP` için `seed_is_idempotent`, `seed_does_not_create_db_repo_in_production`.
- [ ] **Step 2:** Rapor + sınıf + belgeler.
- [ ] **Step 3:** `npm run lint:abap` ve `cd ui && npm run lint` → temiz.
- [ ] **Step 4:** Commit `docs: kurulum, FLP, PFCG ve kabul testi`.

### Kontrol noktası C (kullanıcı, sistemde)

- [ ] `docs/kurulum.md`'yi uçtan uca uygula; kabul testini yetkili ve yetkisiz iki kullanıcıyla yap. Content Server bilgileri geldiyse `Depolar` ekranından `CS` deposu tanımlanıp belge türlerine bağlanır ve aynı test tekrarlanır.
