# Akış: değişkenler, ifadeler, SAP/BAPI ve kod adımları — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Akış tasarımcısına şunları eklemek:
- akış değişkenleri;
- if/else gibi ifadeli koşullar;
- atama adımı;
- izin listesindeki SAP fonksiyonlarını ve BAPI'leri parametre eşlemeyle çağıran adım;
- ABAP geliştiricilerinin yazdığı sınıfları çalıştıran kod adımı.

SAP ve kod adımları arka plan kuyruğunda çalışır.

**Architecture:**
- **İfade dili:** `ZCL_DH_WF_EXPR` elle yazılır (tokenizer → AST → eval). Koşullar (`C_EXPR`) ve atamalar bunu kullanır.
- **Değişkenler:**
  - Tanımlar grafik JSON'unda `vars` olarak gelir ve `ZDH_WF_VARDEF`'e yazılır.
  - Değerler `ZDH_WF_VAR` tablosundadır.
- **SAP ve kod adımları:**
  - Motor bu adımları çalıştırmaz, `ZDH_WF_QUEUE`'ya yazar.
  - `ZDH_WF_RUN` (SM36, dakikada bir) `ZCL_DH_WF_RUNNER` ile adımı kendi LUW'unda çalıştırır.
  - Ardından `zcl_dh_wf_engine=>resume_system_step` çağrılır.
- **Fonksiyon çağrısı:** `CALL FUNCTION ... PARAMETER-TABLE` ile yapılır.
- **Kod adımı:** `ZIF_DH_WF_ACTION` uygulayan sınıfı çalıştırır.
- **İzin listeleri:** `ZDH_WF_FUNC` ve `ZDH_WF_ACTION`.
- **Yayın kısıtı:** sap/code adımı içeren sürümü yalnız ZDH_ADMIN yayınlar.

**Tech Stack:** ABAP 7.57 RAP + CDS (üretici `tools/spec/t18_wf.py` → `python3 tools/abapgit_gen.py`); ABAP Unit (`cl_osql_test_environment`); SAPUI5 1.108 OData V4; karma QUnit + OPA; sap-fe-mockserver.

**Spec:** `docs/superpowers/specs/2026-12-17-dochub-akis-sap-kod-kosul-design.md` (onaylandı)

## Global Constraints

- **Önekler:** `ZDH_` / `ZCL_DH_` / `ZIF_DH_` / `ZR_DH_` / `ZC_DH_` / `ZA_DH_`.
- **Nesne üretimi:** üretilen nesneler (tablo, domain, dtel, BO, servis) `tools/spec/t18_wf.py`'de tanımlanır, sonra `python3 tools/abapgit_gen.py` çalıştırılır. Elle yazılan sınıflar `abap/src/wf/` altındadır.
- **Çalışma zamanında ABAP üretilmez:**
  - `GENERATE SUBROUTINE POOL`, `INSERT REPORT` ve dinamik program üretimi yasaktır.
  - Yalnız izin listesindeki FM ve sınıflar çalışır.
- **COMMIT yasağı:** RAP kaydetme fazında COMMIT yoktur. COMMIT ve ROLLBACK yalnız `ZCL_DH_WF_RUNNER` ve `ZDH_WF_RUN` içindedir. Motor hiç COMMIT etmez.
- **Gizli bilgi yazılmaz:** değişkene, kuyruk hatasına ve loga parola ya da gizli bilgi yazılmaz. BAPI parametre değerleri loglanmaz; yalnız FM adı, sonuç ve RETURN iletisi loglanır.
- **Değişken adı:**
  - Kural: `^[A-Z][A-Z0-9_]{0,29}$`.
  - Ayrılmış adlar: `DOC IDX TRUE FALSE NULL AND OR NOT`.
  - Tipler: `S` metin, `N` sayı, `D` tarih (YYYYMMDD), `B` mantıksal.
- **İfade sınırları:** en çok 1000 karakter, iç içe derinlik en çok 20. Değerlendirme hatası koşulu yanlış sayar ve ERROR loglar; atamada adım hatası olur.
- **Koşul önceliği:**
  - `C_EXPR` doluysa `C_FIELD/C_OP/...` yok sayılır.
  - Kenarlar SEQ sırasıyla denenir; ilk doğru kenar alınır.
  - Koşulsuz kenar "Değilse"dir. Bir adımdan en çok bir koşulsuz kenar çıkar (ret ve hata kenarları hariç).
- **Hata ve yeniden deneme:**
  - `retry` 0–5 arasıdır (varsayılan 0); bekleme dakika cinsindendir (varsayılan 5).
  - `onError` değerleri `stop`, `branch` ve `wait`tir.
  - Eski değerler okunurken eşlenir: `onError:"r"` → `retry:3, onError:"wait"`; `"s"` → `onError:"stop"`. Veri göçü yapılmaz.
  - `func` alanı boş bir `sap` adımı eskisi gibi SKIP loglanıp atlanır.
- **Tekrar ve tur:**
  - Örnekte daha önce D ile bitmiş bir sistem adımı, `rerun:true` değilse yeniden çalışmaz.
  - Kuyruk satırı ROUND taşır. Değişkenler turlar arasında korunur.
- **Yayın:** sap/code adımı olan sürümü yalnız ZDH_ADMIN yayınlar. Tasarımcı taslak kaydeder ve simüle eder. İzin listelerini yalnız ZDH_ADMIN bakar. Atama ve ifadeli koşul serbesttir.
- **İletiler:** 178–193 (aşağıdaki tablo), `tools/spec/t02_common.py`'de tr/en/ru/uz.
- **Dil:** dört dil tr/en/ru/uz. zdh.main için `ui/scripts/main-i18n-keys.mjs` + `node ui/scripts/main-i18n.mjs`.
- **Doğrulama:**
  - `npm run -s lint:abap` (kök) 0 bulgu;
  - `cd ui/zdh.main && npm test` ve `npx ui5lint` temiz.
  - ABAP Unit SAP'de (ADT) koşar. Burada abaplint sözdizimini ve testlerin derlenebilirliğini doğrular; ABAP Unit sonucu kullanıcının ADT koşusuyla onaylanır.
- **Commit iletisi eki:** oturum kuralı (`Co-Authored-By` + `Claude-Session`).

**İletiler (t02_common.py, tr metin; en/ru/uz karşılıkları yazılır):**

| No | Türkçe |
|---|---|
| 178 | İfade hatası, konum &1: &2 |
| 179 | Bilinmeyen değişken: &1 |
| 180 | Geçersiz değişken adı: &1 |
| 181 | Sıfıra bölme |
| 182 | İfade çok uzun ya da çok derin |
| 183 | &1 adımından birden çok koşulsuz kenar çıkıyor |
| 184 | &1 fonksiyonu izin listesinde değil ya da etkin değil |
| 185 | &1 sınıfı izin listesinde değil ya da ZIF_DH_WF_ACTION uygulamıyor |
| 186 | &2 adımında zorunlu parametre eşlenmedi: &1 |
| 187 | &1 adımı hatada dallanıyor ama hata kenarı yok |
| 188 | SAP ya da kod adımı içeren akışı yalnız yönetici yayınlayabilir |
| 189 | Sistem adımı başarısız: &1 |
| 190 | Sistem adımı hata ya da bekleme durumunda değil |
| 191 | Adımı atlamak için gerekçe zorunlu |
| 192 | &1 değişkenine uygun olmayan değer: &2 |
| 193 | Bilinmeyen fonksiyon: &1 |

## Review Focus

1. **İfadede tırnak içinde işleç ya da tırnak kaçışı.** Örnekler `'A AND B'` ve `'O''Neil'`. Metin tek parça kalmalı; `''` tek tırnağa dönüşmeli. Test: `ltcl_expr` `string_with_operator_and_quote`.
2. **İki örnek aynı anda kuyruğa düşüyor, iş iki kez paralel başlıyor.** Aynı satır iki kez çalışmamalı: satır ENQUEUE ile kilitlenir, R'ye çekilirken `STATUS = 'W'` koşullu UPDATE yapılır ve `sy-dbcnt = 0` ise atlanır. Test: `ltcl_runner` `claim_is_conditional`.
3. **BAPI RETURN'ü tablo değil yapı (BAPIRET2) ya da hiç RETURN yok.** Her iki biçim okunmalı; RETURN yoksa yalnız istisna başarısızlık sayılmalı. Test: `ltcl_fcall` `return_struct_and_table`.
4. **Geri dönüşle (ROUND+1) aynı sistem adımına tekrar girilmesi.** `rerun` yoksa adım atlanıp normal kenardan geçilmeli. Kuyrukta eski turun E satırı yeni turu engellememeli. Test: `ltcl_engine_sys` `round_back_skips_done_step`.
5. **Tasarımcıda sap adımı olan taslağı yönetici olmayan kullanıcı yayınlamaya çalışıyor (buton atlatılıp doğrudan OData ile).** Arka uç 188 döndürmeli. Test: `ltcl_design` `publish_sap_needs_admin`.

---

### Task 1: Değişken tabloları, alan tipleri ve grafik JSON'unda `vars`

**Files:**
- Modify `tools/spec/t18_wf.py`:
  - Domainler:
    - `ZDH_WF_VTYPE` CHAR 1, değerler S/N/D/B;
    - `ZDH_WF_VNAME` CHAR 30;
    - `ZDH_WF_VVALUE` STRING.
  - Tablolar:
    - `ZDH_WF_VARDEF`: CLIENT, FLOW_ID, VER, NAME (anahtar), VTYPE, INIT (ZDH_WF_VVALUE), DESCR (ZDH_TEXT);
    - `ZDH_WF_VAR`: CLIENT, INST_ID, NAME (anahtar), VALUE.
  - `ZDH_WF_KIND` domainine `assign` ve `code` değerleri.
  - `ZDH_WF_EVENT` domainine `VARSET`, `SYSQUEUE`, `SYSOK`, `SYSERR`, `SYSSKIP`, `SYSRETRY`.
  - `ZDH_WF_EDGE`'e alanlar:
    - `C_EXPR` (STRING);
    - `IS_ERROR` (ABAP_BOOLEAN).
- Modify `tools/spec/t02_common.py`: iletiler 178–193.
- Modify `abap/src/wf/zcl_dh_wf_graph.clas.abap` + testclasses: `vars`, `cond.expr` ve `err` alanlarını okur ve yazar.
- Modify `abap/src/wf/zcl_dh_wf_design.clas.abap`: `save_graph` VARDEF satırlarını sürüm için siler ve yeniden yazar; `copy` VARDEF'i kopyalar.

**Interfaces:**
- Produces:
  - `zcl_dh_wf_graph` içinde:
    - `TYPES ty_var: name TYPE zdh_wf_vname, vtype TYPE zdh_wf_vtype, init TYPE string, descr TYPE string`, `tt_var`;
    - `DATA mt_vars TYPE tt_var READ-ONLY`.
  - JSON:
    - kök: `vars:[{name,type,init,descr}]`;
    - kenar: `cond:{field,op,low,high,expr}` ve `err:true|false`.
  - `zcl_dh_wf_graph=>load` VARDEF'i okur.

- [ ] **Step 1: Failing test** — `zcl_dh_wf_graph.clas.testclasses.abap` dosyasına `roundtrip_vars_and_expr` testi: `{"vars":[{"name":"TUTAR","type":"N","init":"0"}],"edges":[{"src":"a","tgt":"b","cond":{"expr":"TUTAR > 1000"},"err":true}]}` ayrıştırılınca `mt_vars[ 1 ]-name = 'TUTAR'`, kenar `c_expr = 'TUTAR > 1000'`, `is_error = abap_true` olur; `to_json` aynı alanları geri yazar.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: `mt_vars`/`c_expr` bilinmediği için hata.
- [ ] **Step 3:** Spec'leri ekle ve `python3 tools/abapgit_gen.py` çalıştır. Graph ve design'ı güncelle.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit: `tools/spec/t18_wf.py tools/spec/t02_common.py abap/src/wf abap/src/core/zdh.msag.xml`.

### Task 2: İfade dili `ZCL_DH_WF_EXPR`

**Files:**
- Create `abap/src/wf/zcl_dh_wf_expr.clas.abap` + `.testclasses.abap` + `.xml`.

**Interfaces:**
- Produces:
  - `TYPES ty_val: kind TYPE c LENGTH 1 (S/N/D/B), s TYPE string, n TYPE decfloat34, b TYPE abap_bool`.
  - `INTERFACE zif_dh_wf_expr_env` (aynı dosyada değil; `abap/src/wf/zif_dh_wf_expr_env.intf.abap`):
    - `get_var( iv_name ) RETURNING ty_val RAISING zcx_dh` → 179;
    - `doc( iv_field ) RETURNING ty_val`;
    - `idx( iv_field ) RETURNING ty_val`.
  - `CLASS-METHODS eval IMPORTING iv_expr TYPE string io_env TYPE REF TO zif_dh_wf_expr_env RETURNING VALUE(rs) TYPE ty_val RAISING zcx_dh`.
  - `CLASS-METHODS eval_bool` (aynı imza, `RETURNING abap_bool`): B değilse metin/sayı doğruluğu yanlış sayılır, `zcx_dh` 178.
  - `CLASS-METHODS check IMPORTING iv_expr it_vars TYPE zcl_dh_wf_graph=>tt_var RETURNING VALUE(rt_err) TYPE string_table`: sözdizimi + bilinmeyen değişken + bilinmeyen fonksiyon, değerlendirmeden.
  - `CLASS-METHODS to_text IMPORTING is_val RETURNING string`: N için ondalık nokta, sondaki sıfır yok; D için YYYYMMDD; B için TRUE/FALSE.

**Kurallar (spec 6.2):**
- **Değerler:**
  - sayı (`12`, `3.5`);
  - `'metin'`, içinde `''` kaçış;
  - `TRUE`/`FALSE`;
  - değişken;
  - `DOC.DOCTYPE|SECTOR|UNIT|DECISION|TITLE|BOTYPE|BOKEY`;
  - `IDX.<alan>`.
- **İşleç önceliği**, düşükten yükseğe:
  1. `OR`
  2. `AND`
  3. `NOT`
  4. `= <> < <= > >=`
  5. `&`
  6. `+ -`
  7. `* /`
  8. tekli `-`
  9. `()`
- **Karşılaştırma:** iki taraf sayıya dönüşürse sayısal, değilse büyük/küçük harf duyarsız metin. Bu, `zcl_dh_wf_cond=>compare` ile aynı kuraldır.
- **Fonksiyonlar:** `UPPER LOWER TRIM LEN SUBSTR(s,start1,len) CONTAINS STARTS TODAY NOW ADDDAYS(d,n) NUM STR ISEMPTY IF(c,a,b) ROUND(n,dec)`.
  - `IF` yalnız seçilen dalı değerlendirir.
  - Bilinmeyen ad 193 verir.
  - `TODAY` ve `NOW` motorun `now( )` test dikişini kullanır.

- [ ] **Step 1: Failing tests** — `ltcl_expr` (sahte `zif_dh_wf_expr_env`, değişkenler TUTAR=1500 N, AD='Ali' S):
  - `arithmetic_precedence`: `1 + 2 * 3` → N 7; `(1+2)*3` → 9.
  - `compare_numeric_vs_text`: `'10' > '9'` → TRUE (sayısal); `'b' > 'A'` → TRUE.
  - `logic_and_not`: `TUTAR > 1000 AND NOT ISEMPTY(AD)` → TRUE.
  - `string_with_operator_and_quote`: `'A AND B' & 'O''Neil'` → S `A AND BO'Neil`.
  - `if_short_circuit`: `IF(TRUE, 1, 1/0)` → 1, istisna yok.
  - `div_by_zero`: `1/0` → zcx_dh 181.
  - `unknown_var`: `X + 1` → 179; `check( )` aynı ifade için 1 hata döner.
  - `limits`: 1001 karakter → 182; 21 iç içe parantez → 182.
  - `substr_adddays`: `SUBSTR('ABCDEF',2,3)` → `BCD`; `ADDDAYS('20261230',3)` → D `20270102`.
  - `syntax_error_position`: `1 +` → 178, `&1` = 4.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: sınıf yok hatası.
- [ ] **Step 3:** Uygula: elle yazılmış tokenizer, özyinelemeli iniş ayrıştırıcı ve AST düğüm tablosu (düğüm indeksleri, REF yok), ardından eval. Derinlik sayacı ayrıştırma sırasında tutulur.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 3: İfadeli koşullar ve değişken ortamı

**Files:**
- Create:
  - `abap/src/wf/zcl_dh_wf_vars.clas.abap` + testclasses: örnek değişken deposu ve `zif_dh_wf_expr_env` uygulaması.
- Modify:
  - `zcl_dh_wf_cond.clas.abap` + testclasses;
  - `zcl_dh_wf_validate.clas.abap` + testclasses.

**Interfaces:**
- Consumes: Task 2 `eval_bool`, `check`; Task 1 `mt_vars`.
- Produces:
  - `zcl_dh_wf_vars`:
    - `CREATE PUBLIC`, `constructor( iv_inst, it_defs TYPE zcl_dh_wf_graph=>tt_var, is_ctx TYPE zcl_dh_wf_cond=>ty_ctx, is_doc TYPE zdh_doc OPTIONAL )`;
    - `init( )` yalnız henüz VAR satırı olmayan adlara INIT yazar;
    - `set( iv_name, is_val ) RAISING zcx_dh`: 192 tip uyumsuzluğu verir, 179 tanımsız ad verir;
    - `get_all( ) RETURNING tt_name_value`;
    - DB yazımı `ZDH_WF_VAR` MODIFY ile yapılır, COMMIT yok.
  - `zcl_dh_wf_cond=>eval( is_edge, is_ctx, io_env TYPE REF TO zif_dh_wf_expr_env OPTIONAL )`:
    - `c_expr` doluysa `eval_bool` çağırır.
    - İstisnada `abap_false` döner. Çağıran ERROR loglar: motor `log( iv_event = 'ERROR' iv_detail = msg )`.
  - `zcl_dh_wf_validate=>check` yeni denetimleri:
    - 178/179/193: ifade `check` hataları, severity E;
    - 180: geçersiz ya da ayrılmış değişken adı;
    - 183: birden çok koşulsuz kenar (`is_return` ve `is_error` hariç).

- [ ] **Step 1: Failing tests:**
  - `ltcl_cond` `expr_overrides_field`: `c_field='DOCTYPE' c_low='X'` ve `c_expr='TRUE'` → TRUE.
  - `ltcl_cond` `expr_error_is_false`: `c_expr='1/0'` → FALSE.
  - `ltcl_validate`:
    - `two_unconditional_edges` → 183;
    - `bad_var_name` (`1ABC`, `AND`) → 180;
    - `expr_unknown_var` → 179.
  - `ltcl_vars` (`cl_osql_test_environment`, ZDH_WF_VAR):
    - `init_once`: ikinci `init` mevcut değeri ezmez;
    - `set_type_check`: N'ye `'abc'` → 192.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 4: Motor — atama adımı, değişken ortamı, sistem adımı kuyruğu

**Files:**
- Modify `tools/spec/t18_wf.py`: `ZDH_WF_QUEUE` tablosu.
  - Alanlar: CLIENT, QUEUE_ID (UUID, anahtar), INST_ID, STEP_ID, ROUND, KIND, STATUS (`ZDH_WF_QSTATUS` domaini W/R/D/E/S), ATTEMPTS INT1, NEXT_AT TIMESTAMPL, LAST_ERROR (CHAR 220), CREATED_AT, FINISHED_AT.
  - Kilit nesnesi `EZDH_WF_QUEUE` (QUEUE_ID).
- Modify `abap/src/wf/zcl_dh_wf_engine.clas.abap` + testclasses (yeni yerel test sınıfı `ltcl_engine_sys`).

**Interfaces:**
- Consumes: Task 3 `zcl_dh_wf_vars`, `cond=>eval( ..., io_env )`.
- Produces:
  - `enter` kind dalları:
    - `assign`: `settings.lines` (`["VAR = ifade", ...]`) sırayla `zcl_dh_wf_vars->set` ile çalışır. Her satır VARSET loglanır (yalnız ad, değer yok). Ardından `proceed`. Hata `fail_error` olur.
    - `sap` (`func` dolu) ve `code`:
      - Örnek turunda bu adım için D satırı varsa ve `rerun` yoksa SKIP loglanır ve `proceed` çağrılır.
      - Yoksa `ZDH_WF_QUEUE` satırı yazılır (W, NEXT_AT=now). SYSQUEUE loglanır. Motor durur; örnek R kalır.
    - `sap` (`func` boş): eskisi gibi SKIP.
  - `CLASS-METHODS resume_system_step IMPORTING iv_inst TYPE zdh_uuid iv_step TYPE zdh_wf_step_id iv_ok TYPE abap_bool iv_error TYPE string OPTIONAL RAISING zcx_dh`:
    - `iv_ok = abap_true`: SYSOK loglanır, `proceed( decision = space )`.
    - `iv_ok = abap_false` ise `onError`'a göre:
      - `stop`: `fail( 189 )` → örnek X olur;
      - `branch`: `is_error` kenarına gidilir;
      - `wait`: hiçbir şey yapılmaz (kuyruk E kalır, yönetici karar verir).
  - `CLASS-METHODS settings_sys IMPORTING iv_json TYPE string RETURNING VALUE(rs) TYPE ty_sys_settings`:
    - `ty_sys_settings`: func, class, retry, wait_min, on_error, commit, rerun, in, out.
    - Eski eşleme: `onError` `r` → `retry 3` + `wait`; `s` → `stop`.
  - `proceed` koşul değerlendirmesine `io_env` verir. `is_error` kenarları normal seçimde atlanır.

- [ ] **Step 1: Failing tests** — `ltcl_engine_sys`; double'lar ZDH_WF_* ve ZDH_DOC:
  - `assign_sets_vars_and_proceeds`: start → assign(`TUTAR = 5 * 2`) → end. VAR TUTAR=10, örnek C.
  - `expr_edge_routes_else`: gateway'den `TUTAR > 100` ve koşulsuz iki kenar. TUTAR=10 olduğundan koşulsuz kenar hedefi.
  - `sap_step_queues_and_waits`: start → sap(func=`BAPI_X`) → end. Kuyrukta 1 W satırı, örnek R.
  - `resume_ok_proceeds`: kuyruktan sonra `resume_system_step( ok = true )` → örnek C.
  - `resume_fail_branch`: `onError:'branch'` + `is_error` kenarı → hata hedefine gider.
  - `resume_fail_stop`: örnek X, log ERROR 189.
  - `round_back_skips_done_step`: D satırı olan adıma yeni turda girilince SKIP, kuyruğa yeni satır yok. `rerun:true` ile yeni W satırı.
  - `legacy_onerror_mapping`: `settings_sys( '{"onError":"r"}' )` → retry 3, on_error `wait`.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Spec'i ekle, üretici koş, motoru uygula.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 5: İzin listeleri (fonksiyon ve sınıf), arayüz okuyucu

**Files:**
- Modify `tools/spec/t18_wf.py`:
  - Tablo `ZDH_WF_FUNC`: CLIENT, FUNCNAME (RS38L_FNAM, anahtar), ACTIVE, DESCR, CHANGED_BY, CHANGED_AT.
  - Tablo `ZDH_WF_ACTION`: CLIENT, CLASSNAME (SEOCLSNAME, anahtar), ACTIVE, DESCR, CHANGED_BY, CHANGED_AT.
  - BO'lar `WfFunc` ve `WfAction`:
    - managed;
    - zui_dh_wf'ye eklenir;
    - global yetki: oku herkese, değiştir yalnız `zcl_dh_auth=>get( )->is_admin( )`;
    - kaydetmede doğrulama: FM `FUNCTION_EXISTS` / sınıf `cl_abap_classdescr` + arayüz kontrolü → 184/185.
  - Salt okunur özel varlık `WfFuncParam`: unmanaged query, `ZCL_DH_WF_FUNC_Q`, FuncName ya da ClassName filtresi zorunlu (ClassName verilince `class_params` sonucu döner; Kind I/O). Alanlar: Param, Kind (I/E/C/T), Type, Optional, Fields (JSON: tablo/yapı alanları).
- Create:
  - `abap/src/wf/zcl_dh_wf_iface.clas.abap` + testclasses;
  - `zcl_dh_wf_func_q.clas.abap`.

**Interfaces:**
- Produces:
  - `zcl_dh_wf_iface=>func_params( iv_func ) RETURNING tt_param RAISING zcx_dh`:
    - `RPY_FUNCTIONMODULE_READ_NEW` ile okunur.
    - Yapı/tablo alanları `DDIF_FIELDINFO_GET` ile gelir.
    - `ty_param`: name, kind, typename, optional, fields TYPE string_table.
  - `zcl_dh_wf_iface=>is_allowed_func( iv_func ) RETURNING abap_bool`.
  - `zcl_dh_wf_iface=>is_allowed_class( iv_class ) RETURNING abap_bool`: ACTIVE ve `ZIF_DH_WF_ACTION` uygulaması kontrol edilir.
  - `zcl_dh_wf_iface=>class_params( iv_class ) RETURNING zif_dh_wf_action=>tt_param`: Task 6'nın arayüzü. Sınıf oluşturulur ve `params( )` çağrılır.
  - Arayüz okuyucu bir test dikişi (`set_test_reader`) ile değiştirilebilir.

- [ ] **Step 1: Failing tests** — `ltcl_iface`:
  - `allow_list_active_only`: ACTIVE boş satır → false.
  - `unknown_func_rejected`.
  - `struct_fields_listed`: dikişle `IMPORTING DOCUMENTHEADER TYPE BAPIACHE09` → fields dolu.
  - `ltcl_func_save` (BDEF yerel): yönetici değilse yaratma reddedilir.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Uygula ve üretici koş.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu; `check-dcl`, `check-mock-contract` temiz. Mock servis metadata ve veri, `ui/zdh.main/webapp/localService/wf` altında yeni varlıklar için güncellenir.
- [ ] **Step 5:** Commit.

### Task 6: Kod adımı arayüzü ve bağlam

**Files:**
- Create:
  - `abap/src/wf/zif_dh_wf_action.intf.abap`;
  - `zif_dh_wf_ctx.intf.abap`;
  - `zcl_dh_wf_ctx.clas.abap` + testclasses;
  - `zcl_dh_wf_act_sample.clas.abap` + testclasses.

**Interfaces:**
- Produces:
  - `zif_dh_wf_action`:
    - `TYPES ty_param: name TYPE zdh_wf_vname, direction TYPE c LENGTH 1 (I/O), vtype TYPE zdh_wf_vtype, mandatory TYPE abap_bool, descr TYPE string`, `tt_param`;
    - `METHODS params RETURNING VALUE(rt) TYPE tt_param`;
    - `METHODS execute IMPORTING io_ctx TYPE REF TO zif_dh_wf_ctx RAISING zcx_dh`.
  - `zif_dh_wf_ctx`:
    - `get( iv_name ) RETURNING zcl_dh_wf_expr=>ty_val RAISING zcx_dh`: sınıf parametresi adı;
    - `set( iv_name, is_val ) RAISING zcx_dh`: yalnız O yönlü parametre;
    - `doc( ) RETURNING zdh_doc`;
    - `index( ) RETURNING zcl_dh_wf_cond=>tt_index`;
    - `log( iv_text )`: ZDH_WF_LOG DETAIL, 220 karakterde kesilir.
  - `zcl_dh_wf_ctx`: `constructor( io_vars TYPE REF TO zcl_dh_wf_vars, it_in TYPE tt_map, it_out TYPE tt_map, is_doc, it_index )`.
    - `tt_map`: param ve expr/var.
    - Girdiler oluşturulurken ifadelerle hesaplanır.
    - Çıktılar `out_values( )` ile alınır, `apply_out( )` ile değişkenlere yazılır.
  - `zcl_dh_wf_act_sample`: params A (I,N,zorunlu), B (I,N,zorunlu), SUM (O,N); `execute` SUM = A + B.

- [ ] **Step 1: Failing tests:**
  - `ltcl_ctx` `in_mapped_from_expr`: in `A = TUTAR * 2` → `get('A')` = 20.
  - `ltcl_ctx` `set_input_param_rejected`.
  - `ltcl_sample` `adds_two_numbers`: 2 + 3 → SUM 5.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 7: Dinamik fonksiyon çağrısı

**Files:**
- Create `abap/src/wf/zcl_dh_wf_fcall.clas.abap` + testclasses.

**Interfaces:**
- Consumes: Task 5 `func_params`, `is_allowed_func`; Task 3 vars; Task 2 eval.
- Produces: `zcl_dh_wf_fcall=>call( is_set TYPE zcl_dh_wf_engine=>ty_sys_settings io_vars TYPE REF TO zcl_dh_wf_vars io_env TYPE REF TO zif_dh_wf_expr_env ) RETURNING VALUE(rs) TYPE ty_result`.
  - `ty_result`: ok TYPE abap_bool, message TYPE string.
  - **Girdi eşlemesi** (`in:[{param,field?,row?,expr}]`):
    - basit parametre;
    - yapının alanı;
    - tablonun `row` (1 tabanlı) satırının alanı.
  - **Veri oluşturma:** parametre verisi `CREATE DATA TYPE (typename)` ile oluşturulur. `PARAMETER-TABLE` ve `EXCEPTION-TABLE` (OTHERS = 99) kullanılır.
  - **Çıktı eşlemesi** (`out:[{param,field?,row?,var}|{param,count:true,var}]`).
  - **RETURN okuma:** yapı ya da tablo olarak okunur; TYPE E/A satırı varsa ok = false, message = ilk E/A satırının MESSAGE'ı. `returnVar` varsa ilk iletinin metni değişkene yazılır.
  - **İstisna:** ok = false, message = istisna adı.
  - **COMMIT:** `call` COMMIT etmez. Karar `ZCL_DH_WF_RUNNER`'dadır (Task 8).
  - **Yasak:** izin listesinde olmayan FM 184 ile reddedilir; çağrı yapılmaz.

- [ ] **Step 1: Failing tests** — `ltcl_fcall`; test için izin listesine standart, yan etkisiz FM'ler eklenir: `CONVERSION_EXIT_ALPHA_INPUT`, `BAPI_CURRENCY_GETLIST` ya da test dikişi:
  - `alpha_input_roundtrip`: in INPUT=`'123'` → out OUTPUT var `X` = `0000000123` (CHAR10 hedefli çağrı).
  - `not_allowed_rejected` → 184.
  - `return_struct_and_table`: dikişle RETURN yapı E → ok false. Tablo içinde W + E → ok false, ilk E iletisi. RETURN yok + istisna yok → ok true.
  - `table_row_field_mapping`: `row:2, field:'X'` ikinci satırı doldurur.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 8: Kuyruk koşucusu `ZCL_DH_WF_RUNNER` ve rapor `ZDH_WF_RUN`

**Files:**
- Create:
  - `abap/src/wf/zcl_dh_wf_runner.clas.abap` + testclasses;
  - `zdh_wf_run.prog.abap` + `.prog.xml` (seçim: `P_MAX` varsayılan 50, `P_TEST`).
- Modify `docs/kurulum` kurulum belgesi (mevcut dosya: `grep -l ZDH_WF_JOB docs -r` ile bul):
  - SM36 `ZDH_WF_RUN` dakikada bir;
  - sistem kullanıcısı `ZDH_WF_BATCH`: tip B, roller ZDH_ADMIN değil; yalnız izin listesi FM'lerinin yetkileri ve DocHub akış yetkisi;
  - parolası kullanıcı tarafından SU01'de verilir.

**Interfaces:**
- Consumes: Task 4 `resume_system_step`, `settings_sys`; Task 6 ctx; Task 7 `call`.
- Produces:
  - `zcl_dh_wf_runner=>run( iv_max TYPE i DEFAULT 50 iv_test TYPE abap_bool DEFAULT abap_false ) RETURNING VALUE(rv_done) TYPE i`.
  - **Satır seçimi:** `STATUS = 'W' AND NEXT_AT <= now` olan satırlar okunur. Her satır için:
    1. `ENQUEUE_EZDH_WF_QUEUE`; başarısızsa satır atlanır.
    2. `UPDATE ... SET status = 'R' WHERE queue_id = ... AND status = 'W'`; `sy-dbcnt = 0` ise atlanır. COMMIT.
  - **Çalıştırma:**
    - `sap` → `zcl_dh_wf_fcall=>call`.
    - `code` → `is_allowed_class`, ardından `CREATE OBJECT (class)` → `execute`. `zcx_dh` ve `cx_root` yakalanır.
  - **Başarı:**
    - `commit:auto` ise `BAPI_TRANSACTION_COMMIT` (WAIT='X').
    - Çıktılar değişkenlere yazılır.
    - `resume_system_step( ok )` çağrılır.
    - Satır D, FINISHED_AT doldurulur. COMMIT.
  - **Hata:**
    - `BAPI_TRANSACTION_ROLLBACK` (commit:auto ise), yoksa `ROLLBACK WORK`.
    - ATTEMPTS+1. `ATTEMPTS <= retry` ise W olur, NEXT_AT = now + wait_min; SYSRETRY loglanır.
    - Değilse E olur, LAST_ERROR (220) yazılır, `resume_system_step( ok = false )` çağrılır. COMMIT.
  - **Kilit:** DEQUEUE.
  - **Test modu:** `iv_test` her satırdan sonra ROLLBACK yapar.
  - **Durum dışı örnek:** örnek R değilse satır S olur, kod çalışmaz.

- [ ] **Step 1: Failing tests** — `ltcl_runner`, dikişle sahte çağrıcı ve ok/hata sırası:
  - `claim_is_conditional`: satır önceden R ise atlanır, çağrı sayısı 0.
  - `success_resumes_and_marks_done`.
  - `retry_then_error`: retry 1 → ilk hata W + ATTEMPTS 1 + NEXT_AT ileri; ikinci hata E + resume ok=false.
  - `cancelled_instance_skipped`: örnek X → satır S.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 9: İzleme eylemleri ve yalnız yönetici yayını

**Files:**
- Modify `tools/spec/t18_wf.py`:
  - `ZR_DH_FlowInstance`'a eylemler:
    - `retrySystemStep`;
    - `skipSystemStep parameter ZA_DH_WfSkip { Reason : abap.char(120) }`.
  - Yeni salt okunur varlıklar:
    - `ZC_DH_WfQueue`: QueueId, InstId, StepId, Round, Status, Attempts, NextAt, LastError, FinishedAt;
    - `ZC_DH_WfVar`: InstId, Name, Value.
  - Her ikisinin DCL'i örneğin görünürlüğünü izler (ZC_DH_FlowInstance DCL kalıbı).
  - Kurulum belgesi: `ZC_DH_WfVar` yalnız yönetici ve akış sahibine görünür. Değişken değerinde iş verisi olabilir.
- Modify:
  - `zbp_r_dh_flowinstance` locals + testclasses;
  - `zcl_dh_wf_design.clas.abap` + testclasses.

**Interfaces:**
- Produces:
  - `zcl_dh_wf_engine=>retry_system_step( iv_inst, iv_actor )`:
    - Son E satırı W olur, ATTEMPTS = 0, NEXT_AT = now. SYSRETRY loglanır.
    - E satırı yoksa 190.
  - `zcl_dh_wf_engine=>skip_system_step( iv_inst, iv_reason, iv_actor )`:
    - Gerekçe boşsa 191.
    - Satır S olur. SYSSKIP loglanır (gerekçe DETAIL'e yazılır). Normal kenarla `proceed`; çıktılar korunur.
  - **Eylem yetkisi:** `remind`/`reassign` kalıbı (yönetici ya da akış sahibi).
  - **Yayın:** `zcl_dh_wf_design=>publish` grafikte `sap` (func dolu) ya da `code` adımı varsa ve `zcl_dh_auth=>get( )->is_admin( ) = abap_false` ise 188 verir.
  - **Kontrol yöntemi:** `zcl_dh_wf_design=>needs_admin( iv_flow ) RETURNING abap_bool`. Flow projeksiyonunda `NeedsAdmin` sanal alanı olarak UI'ya da açılır; hesaplama bir `ZCL_DH_WF_FLOW_CALC` alanıyla yapılır (mevcut `zcl_dh_wf_calc` kalıbı).

- [ ] **Step 1: Failing tests:**
  - `ltcl_design`:
    - `publish_sap_needs_admin`: yetki dikişi yönetici değil → 188;
    - `publish_assign_only_ok`.
  - `ltcl_engine_sys`:
    - `retry_resets_attempts`;
    - `skip_requires_reason` → 191;
    - `skip_proceeds_normal_edge`.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Uygula, üretici koş, mock metadata ve veriyi güncelle.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu (DCL, mock contract dahil).
- [ ] **Step 5:** Commit.

### Task 10: Doğrulama — sistem adımları

**Files:**
- Modify `abap/src/wf/zcl_dh_wf_validate.clas.abap` + testclasses.

**Interfaces:**
- Consumes: Task 5 `is_allowed_func`, `func_params`, `is_allowed_class`, `class_params`; Task 2 `check`.
- Produces: yeni `check` bulguları (severity E):
  - **184:** FM izin listesinde değil.
  - **185:** sınıf izin listesinde değil.
  - **186:** zorunlu girdi eşlenmemiş. Kapsam:
    - FM'de `optional = false` olan IMPORTING parametreler;
    - sınıfta `mandatory` olan I parametreler.
  - **187:** `onError:'branch'` ama `is_error` kenarı yok.
  - **178/179:** in/out ifadeleri ve atama satırları için `check` hataları.
  - **Out hedefi:** out hedefi tanımsız değişken ise 179.
  - **Sınır:** doğrulama yalnız tasarımı denetler; FM çağrılmaz.

- [ ] **Step 1: Failing tests** — `ltcl_validate`, dikişle izin listesi:
  - `func_not_allowed` → 184;
  - `mandatory_param_unmapped` → 186 (`&1` = param);
  - `branch_without_error_edge` → 187;
  - `assign_line_syntax` → 178.
- [ ] **Step 2:** `npm run -s lint:abap` çalıştır. Beklenen: hata.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** `npm run -s lint:abap` çalıştır. Beklenen: 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 11: Tasarımcı UI — palet, paneller, değişkenler, ifade düzenleyici

**Files:**
- Modify `ui/zdh.main/webapp/screens/designer/`:
  - `FlowGraph.js`:
    - `KINDS`'a `assign` (sap-icon://edit-outside, shape rect) ve `code` (sap-icon://syntax);
    - `SETTINGS`:
      - `sap:{func:"",in:[],out:[],returnVar:"",commit:"auto",retry:0,waitMin:5,onError:"stop",rerun:false}`;
      - `code:{class:"",in:[],out:[],commit:"none",retry:0,waitMin:5,onError:"stop",rerun:false}`;
      - `assign:{lines:[]}`;
    - `SKIPPED_KINDS` = `["mail","timer","sub"]`;
    - `normalizeSettings(kind, o)`: eski `onError:"r"|"s"` eşlemesi ve `op` alanının silinmesi;
    - graf JSON'unda `vars`, `cond.expr`, `err`.
  - `Designer.view.xml` ve `Designer.controller.js`:
    - **"Değişkenler" sekmesi:** tablo (ad, tip, başlangıç, açıklama). Ad kuralı istemcide de denetlenir.
    - **Kenar paneli:** "Basit koşul / İfade" seçimi, ifade TextArea ve "Değilse" işareti (koşulsuz).
    - **"Hata kenarı" onay kutusu.**
    - **SAP paneli:**
      - FM seçimi (`WfFunc` aktifler);
      - parametre tablosu `WfFuncParam`'dan gelir;
      - her girdi için ifade, her çıktı için değişken;
      - RETURN değişkeni, commit, retry, bekleme, onError, rerun.
    - **Kod paneli:** sınıf seçimi (`WfAction`); parametreler `WfFuncParam`'dan `ClassName` filtresiyle gelir (Task 5).
    - **Atama paneli:** satır listesi `VAR = ifade`.
    - **"Dene" butonu:** ifadeyi simülasyon değerleriyle istemcide değerlendirir.
  - Create `ui/zdh.main/webapp/screens/designer/Expr.js`:
    - Task 2'nin istemci kopyası: aynı dil, aynı öncelik, aynı fonksiyonlar.
    - Yalnız "Dene" ve simülasyon için; güvenlik sayılmaz.
  - `Simulate.fragment.xml`:
    - sistem adımları çağrılmaz, "çalışır, sonuç varsayılır: başarı/hata" seçimiyle ilerler;
    - atama ve ifade değerlendirilir.
  - **Yayınla butonu:** `NeedsAdmin && !isAdmin` ise disabled olur; tooltip ileti 188 metni.
- Modify `ui/scripts/main-i18n-keys.mjs`, ardından `node ui/scripts/main-i18n.mjs` çalıştırılır (4 dil).
- Test:
  - `ui/zdh.main/webapp/test/unit/FlowGraph.qunit.js`;
  - yeni `Expr.qunit.js`;
  - `WfMock.qunit.js`;
  - `test/integration/` tasarımcı OPA'sı (mevcutsa genişletilir).

**Interfaces:**
- Consumes: Task 1 JSON, Task 5 `WfFunc`/`WfAction`/`WfFuncParam`, Task 9 `NeedsAdmin`.
- Produces: `Expr.evaluate(sExpr, oEnv) → {kind, value}`, hatada `Error` atar; `.position` alanı taşır.

- [ ] **Step 1: Failing tests:**
  - `Expr.qunit.js`, Task 2 ile aynı durumlar:
    - `1 + 2 * 3` = 7;
    - `'A AND B' & 'O''Neil'`;
    - `IF(TRUE,1,1/0)` = 1;
    - `1/0` hata;
    - `'10' > '9'` true.
  - `FlowGraph.qunit.js`:
    - `normalizeSettings("sap",{onError:"r"})` → `{retry:3,onError:"wait"}`, `op` yok;
    - JSON yuvarlama `vars` + `cond.expr` + `err`.
  - OPA: assign adımı eklenir, satır girilir, kaydedilir; mock'ta `saveGraph` gövdesinde `"assign"` görülür.
- [ ] **Step 2:** `cd ui/zdh.main && npm test` çalıştır. Beklenen: yeni testler FAIL.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** Doğrula:
  - `cd ui/zdh.main && npm test` → hepsi PASS;
  - `npx ui5lint` temiz;
  - kökte `npm run -s lint:abap` 0 bulgu.
- [ ] **Step 5:** Commit.

### Task 12: İzin listesi ekranı ve örnek izleme

**Files:**
- Create:
  - `ui/zdh.main/webapp/screens/flows/FlowFuncs.view.xml` + `.controller.js`: iki sekme, "SAP fonksiyonları" ve "Kod sınıfları"; ekle, etkin/pasif, sil.
  - Yalnız yönetici görür: menü maddesi `isAdmin` ile; arka uç zaten kısıtlar.
- Modify:
  - `manifest.json`: rota `flowfuncs`;
  - menü tanımı (Menu.qunit.js'nin test ettiği dosya);
  - `screens/flows/Flows.view.xml` + controller + `FlowsModel.js`: örnek detayında
    - "Sistem adımları" tablosu (ZC_DH_WfQueue): durum, deneme, hata;
    - "Değişkenler" tablosu (ZC_DH_WfVar);
    - "Yeniden dene" ve "Atla (gerekçe)" eylemleri.
  - i18n anahtarları ve `node ui/scripts/main-i18n.mjs`.
- Test:
  - `FlowsModel.qunit.js`;
  - `Menu.qunit.js`;
  - OPA `opaFlows` (mevcut dosya adıyla).

**Interfaces:**
- Consumes: Task 5 BO'ları, Task 9 eylem ve varlıkları.

- [ ] **Step 1: Failing tests:**
  - `FlowsModel.qunit.js`: `queueRows` E satırını "Hata" durum metni ve `canRetry=true` ile eşler; D satırı `canRetry=false`.
  - `Menu.qunit.js`: `flowfuncs` maddesi yalnız admin için görünür.
  - OPA: atla gerekçesiz → ileti 191 kutusu; gerekçeli → mock'a `skipSystemStep` POST.
- [ ] **Step 2:** `npm test` çalıştır. Beklenen: FAIL.
- [ ] **Step 3:** Uygula.
- [ ] **Step 4:** Doğrula: `npm test` PASS, `npx ui5lint` temiz, `npm run -s lint:abap` 0 bulgu.
- [ ] **Step 5:** Commit ve push: `git push -q origin claude/asama1-cekirdek`, ardından `git ls-remote` ile doğrula.
