# M7d — Belge gezgini, Kabinetler, Belge yükle — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prototipin "Belge gezgini", "Kabinetler" ve "Belge yükle" ekranlarını birebir ve çalışır yapmak:
- Gezgin: indeks koşulu satırları, kayıtlı aramalar, toplu indirme, akış başlatma, Excel.
- Kabinetler: şablondan klasör açma, kabinet izinlerinin (V/C/U/A/X) uygulanması, klasör kapsam türü, otomatik bağlantı kuralı.
- Belge detayı: "Yetki analizinde aç" bağlantısı.

**Architecture:**
- Gezgin listesi ve Kabinetler, `zdh.main/webapp/screens/content/` altında serbest görünüm olur. M7a–c ekranlarıyla aynı kalıptır: `AuthBase`, `PageHeader`, JSON modeli, `ODataHttp`.
- Belge detayı Fiori Elements nesne sayfası olarak `zdh.explorer`'da kalır; liste satırı `AppNav.toDocument` ile açar.
- Belge yükle `zdh.upload` bileşeninde kalır. Görünümü prototip düzenine göre yeniden kurulur; modülleri (UploadFlow, IndexForm, DupDialog) korunur.
- Arka uç değişiklikleri:
  - Arama: `ZCL_DH_SEARCH` ve `ZC_DH_SearchResult` yeni alan, süzgeç ve işleçlerle genişler.
  - Kayıtlı arama: yeni `SavedSearch` iş nesnesi (`ZUI_DH_COLLAB`).
  - Klasör: `ZDH_FOLDER` + düzey, üst veri ve devralma alanları; kullanıcıya açık `ZC_DH_CabFolder`; yeni `ZCL_DH_CAB_AUTH` ve `ZCL_DH_CAB_OPEN`.
  - Belge: taslak durumu `D` ve `archive` eylemi; yeni `ZCL_DH_SAP_FILL`.

**Tech Stack:** ABAP 7.57 RAP + CDS; SAPUI5 1.108, OData V4; `zdh.lib` (PageHeader, StatusPill, ShareDialog, ODataHttp, AppNav); `sap/ui/thirdparty/jszip` (2.x API); `sap.ui.export.Spreadsheet`; sap-fe-mockserver; karma QUnit + OPA.

**Spec:** `docs/superpowers/specs/2026-12-09-dochub-prototip-ekranlari-design.md`:
- §7: `ZDH_SAVED_SRCH`, `ZDH_CAB_LVL`, `ZDH_USER_ROLE` kapsam türü.
- §9.2: Kimler erişebilir.
- §9.3: Belge gezgini, Kabinetler, Belge yükle.
- §13 M7.

Prototip: `docs/prototip-envanteri.md` bölümleri `explorer`, `doc` (Kimler erişebilir), `upload`, `cabinets`, "Cross-screen behaviors"; veri `ui/prototype/data.js` `D.docs`, `ui/prototype/screens3.js` `D.cabinets`.

Önceki kararlar:
- `docs/bekleyen-kararlar.md` C4: kabinet izinleri M7d'de zorlanır.
- `docs/kararlar.md` M7a satır 535: klasör izinleri kapsam türünü kullanmalı.
- `docs/kararlar.md` M7c "Son inceleme": klasör açılışı şablon denetimini yeniden çalıştırır.

## Global Constraints

- M1–M7c Global Constraints aynen geçerli:
  - Önekler; üretici `python3 tools/abapgit_gen.py` ve RAP üreticisi `python3 tools/rap/gen.py`; abaplint 0.
  - Dört dil tr/en/ru/uz: `ui/scripts/main-i18n-keys.mjs`, ardından `node ui/scripts/main-i18n.mjs`. `zdh.upload` kendi i18n dosyalarında, dört dil.
  - Commit eki.
  - Doğrulama: `npm run -s lint:abap`, `cd ui && npm run -s lint`, zdh.lib, zdh.main, zdh.upload ve zdh.explorer karma.
- Metinler prototipten birebir (Türkçe), dört dile çevrilir.
- Parola, anahtar, sunucu adresi istenmez, depoya yazılmaz.
- Görünürlük arka uçta: kullanıcı yalnız görebildiği belgeyi ve klasörü alır; istemci süzmesi güvenlik sayılmaz.

## Kapsam kararları

**Ruling 1 — Ekranlar ve rotalar**

| Ekran | Rota | Yer |
|---|---|---|
| Belge gezgini | `explorer:?query:` | `screens/content/Explorer` |
| Kabinetler | `cabinets:?query:` | `screens/content/Cabinets` |
| Belge yükle | mevcut `upload` | `zdh.upload` yeniden düzen |

- Menü `explorer` → `explorer`, `cabinets` → `cabinets`.
- Gösterge paneli "DOCS" KPI'sı ve üst çubuk araması `explorer` rotasına gider. Arama metni `?q=` sorgusuyla taşınır (bellek içi `AppNav.setListSearch` yerine). Eski FE liste raporu (`docs`) yer imleri için kalır; belge karması `docs&/d/Document(...)` değişmez.
- `zdh.cabinet` menüden çıkar; dosyaları temizlik aşamasına kadar durur.
- Kabinetler'de "Klasörde ara" + Enter, prototipteki gibi gezgine `?q=` ile gider.
- Yanlışsa maliyeti: FE liste raporundaki faset paneli menüden erişilmez olur. Prototipte faset yoktur; FE liste `#…&/docs` ile açılmaya devam eder.

**Ruling 2 — Belge durumu**

- `ZDH_DOC_STATUS` alanına `D` (Taslak) eklenir.
- Belge yükle'de "Taslak kaydet" belgeyi `D` ile oluşturur. `D` belgede akış otomatik başlamaz.
- Belge nesne sayfasına `archive` eylemi ("Arşivle") eklenir:
  - `D` → `A`.
  - Türün akışı `WF_START = 'A'` ise başlatır.
  - Yalnız `D` durumunda görünür.
- Görünürlük değişmez: taslak, kapsamı olan herkese görünür.
- Görüntü durumu `DispStatus` (SearchResult'ta hesaplanır), öncelik sırasıyla:
  1. `D` Taslak
  2. `F` Akışta (çalışan örnek, `ZDH_WF_INST.STATUS = 'R'`)
  3. `J` Reddedildi (son örnek `J`)
  4. `A` Arşivlendi
- "İmzalı" seçeneği süzgeçte durur, belge eşleşmez (e-imza planlı). Yanlışsa: süzgeç boş döner.
- Belge no (`DOC-2026-…`) yoktur. Alt satır `<BİÇİM> · <boyut> MB` gösterir; sayfa sayısı gösterilmez (sunucuda tutulmuyor).

**Ruling 3 — Arama genişlemesi (`ZC_DH_SearchResult`)**

Yeni alanlar:

| Alan | Kaynak |
|---|---|
| `RepoId` | güncel sürümün `REPO_ID` |
| `SapObj`, `ObjKey` | ilk `ZDH_DOC_OBJ` satırı (BO_TYPE, BO_KEY) |
| `SectorId`, `OrgPath` | birimin üst düzeyi ve `"<sektör> / <birim>"` |
| `FileFormat` | dosya adı uzantısı, büyük harf |
| `FileSize` | INT8, bayt |
| `DispStatus` | Ruling 2 |
| `CreatedAt` | |
| `Source` | `S` SAP (belgenin `ZDH_DOC_OBJ` satırı var) / `H` DocHub |
| `FolderText` | FolderId süzgeci varken eşleşen klasörün adı |

- Yeni süzgeçler: `RepoId eq`, `SectorId eq`, `DispStatus eq`.
- `IndexFilter` işleçleri `EQ|NE|GT|LT|GE|LE|CP|BT` olur. Prototip eşlemesi: `=`→EQ, `≠`→NE, `>`→GT, `<`→LT, `içerir`→CP, `arasında`→BT (`low;high` ekranda iki değer kutusu).
- Sayısal alan `VALUE_N`, tarih alanı `VALUE_D`. Kullanıcı biçimi:
  - sayı: `.` binlik, `,` ondalık;
  - tarih: `GG.AA.YYYY`.
  - Çeviri istemcide yapılır, sunucu `YYYYMMDD` ve noktalı ondalık alır.
- Koşullar VE ile birleşir.

**Ruling 4 — Kayıtlı arama**

- Tablo `ZDH_SAVED_SRCH`: `SRCH_ID` RAW16, `UNAME`, `NAME` CHAR60, `CRITERIA` STRING (JSON), `SHARED` bool, `CREATED_AT`.
- İş nesnesi `SavedSearch` `ZUI_DH_COLLAB`'da, `t19_collab.py` `_own_bo` kalıbıyla:
  - kişi yalnız kendi satırını ekler ve siler;
  - DCL `Uname = aspect user or Shared = 'X'`.
- Ölçüt JSON biçimi: `{q, repo, type, sector, status, conds:[{field, op, low, high}]}`.
- "Aramayı kaydet" penceresi: Ad, "Herkesle paylaş".
- Çipler: kendi ve paylaşılan aramalar. Kendi çipinde sil (x) vardır (prototipte yok).
- Sahte veride prototipin dört araması paylaşılan olarak gelir.

**Ruling 5 — Toplu işlemler (gezgin)**

- Seçim sütunu vardır (`MultiSelect`).
- "Toplu indir" yeni `zdh.lib/ZipDownload.js` ile çalışır:
  - Seçili belgelerin güncel sürümünü `VersionContent(…,Download=true)/Content` ile tek tek okur (indirme günlüğü yazılır), JSZip ile paketler, `DocHub-<tarih>.zip` kaydeder.
  - Sınır: en çok 50 belge ya da 200 MB. Aşılırsa ileti verir, indirmez.
- "Akış başlat" seçili belgelerin her biri için mevcut `startFlow` eylemidir. Sonuç iletisi `n başlatıldı, m atlandı` biçimindedir; atlanan = türünün akışı yok ya da açık örnek var.
- "Excel" görünen satırları `sap.ui.export.Spreadsheet` ile verir.

**Ruling 6 — Klasör veri modeli**

- `ZDH_FOLDER` yeni alanlar:
  - `LVL_SEQ` INT4: 0 = kabinet kökü, n = şablon düzeyi, şablon düzey sayısı+1 = alt klasör.
  - `META` STRING: JSON nesnesi `{"Sözleşme no":"SZL-2026-0141",…}`.
  - `NO_INHERIT` bool: "Üst klasörden devral" kapalı.
- `ZCL_DH_FOLDER_ACL_CALC`: `NO_INHERIT = 'X'` klasör, üstten gelen kısıtları almaz.
- Kullanıcıya açık salt okunur görünüm `ZC_DH_CabFolder` (`ZUI_DH_MAIN`): `FolderId, ParentId, TplId, LvlSeq, Name (kullanıcı dili, yoksa tr), Meta, NoInherit, OrgId, DocCount (doğrudan), RootId, Perms`.
  - `Perms`: kullanıcının kökteki V/C/U/A/X bitleri; yönetici 31.
  - Rollerin bit VEYA'sı CDS'te yapılamaz. Bu yüzden `ZC_DH_CabFolder` özel varlıktır (`ZCL_DH_Q_CABFOLDER`). Sağlayıcı satırları `ZCL_DH_CAB_AUTH=>bits` ve `ZCL_DH_FOLDER_ACL_CALC=>is_blocked` ile süzer: yönetici hepsini, diğerleri V biti olan ve engelli olmayan klasörleri görür.
  - Sayfalama okunur (check-query-paging).
- Mevcut yönetici `Folder` iş nesnesi kalır. Kullanıcı eylemleri Ruling 7'deki eylemlerdir.

**Ruling 7 — Kabinet izinleri (V/C/U/A/X)**

- Yeni `ZCL_DH_CAB_AUTH`:
  - `root_of( iv_folder ) RETURNING rv_root`
  - `bits( iv_root, iv_uname DEFAULT sy-uname ) RETURNING rv_bits`
  - `allowed( iv_folder, iv_code, iv_uname DEFAULT sy-uname ) RETURNING rv`
  - Bitler: kişinin geçerli rolleri (`ZI_DH_RoleCover`'da en az bir satırı olan roller) için `ZDH_ROLE_APP` `AREA='CAB'`, `CODE`=kök kimliği (tiresiz, büyük harf), `VALUE` bitlerinin VEYA'sı. Yönetici 31.
- Uygulama yerleri:

| Harf | Nerede |
|---|---|
| V | `ZC_DH_CabFolder` DCL'si |
| C | `openChild` eylemi |
| U | Belge oluştururken `_Folders` satırı (Document `validateFolders`, ileti 166) |
| A | `grantFolder` / `revokeFolder` eylemleri (klasör yetkileri "Ekle" ve "Paylaş") |
| X | `removeFolder` eylemi (boş klasör) |

- Taşı yönetici işi olarak kalır (mevcut `move`).
- Kök klasörü ("Yeni kabinet") yalnız yönetici açar.

**Ruling 8 — Klasör kapsam türü (M7a satır 535)**

- `ZI_DH_FolderUserRule` rol kolu `ZDH_USER_ROLE` yerine `ZI_DH_RoleCover` ile birleşir: geçerlilik, kilit ve kapsam uygulanır.
- Klasörün `ORG_ID`'si doluysa rol kuralı yalnız o birimi kapsayan rol atamasına uygulanır.
- Boş `ORG_ID`: rolü taşıyan herkes.

**Ruling 9 — Şablondan klasör açma (`ZCL_DH_CAB_OPEN`)**

- `new_cabinet( iv_tpl_id, iv_name ) RETURNING rv_folder`:
  - yalnız yayınlanmış şablon (`PUBLISHED_AT` dolu), yoksa ileti 167;
  - `LVL_SEQ = 0`, `META = {"Şablon": <şablon adı>}`.
- `open_child( iv_parent, it_meta, iv_name ) RETURNING rv_folder`:
  - Düzey = ebeveyn `LVL_SEQ` + 1.
  - Şablonun etkin düzeyleri üzerinde `ZCL_DH_CAB_TPL=>check` yeniden çalışır; sorun varsa ilk sorunun iletisiyle hata (M7c Final Ruling).
  - Ad: düzeyin `NAME_PATTERN`'i, `{Alan}` yer tutucuları `it_meta` değerleriyle dolar. Eksik zorunlu üst veri ileti 168.
  - Düzeyin `AUTO_SUB` listesindeki alt klasörler `LVL_SEQ = düzey sayısı + 1` ile açılır.
  - `DYN_AUTH` düzeyinde üst verideki "Sorumlu birim" kodu `ORG_ID`'ye yazılır (`ZDH_ORG.CODE` ile eşleşir).
  - Ebeveyn zaten alt klasör düzeyindeyse ya da şablon bittiyse `iv_name` ile serbest alt klasör açılır, üst veri yoktur.
- RAP: `Folder` üzerinde statik eylemler, `ZCL_DH_CAB_AUTH` ile korunur:
  - `newCabinet( TplId, Name )`
  - `openChild( ParentId, Meta, Name )`
  - `grantFolder( FolderId, PrincipalKind, Principal )`
  - `revokeFolder( FolderId, PrincipalKind, Principal )`
  - `removeFolder( FolderId )`
- Global yetki bu eylemlerde açık; denetim eylemin içinde yapılır.
- `OPEN_MODE = 'S'` (SAP kaydında otomatik açılış) bu aşamada yoktur; elle açılır. Kurulum belgesine yazılır. Yanlışsa: SAP'de sözleşme açılınca klasör kendiliğinden açılmaz.

**Ruling 10 — Otomatik bağlantı kuralı**

- `SAP_MATCH` düzeyindeki klasör, üst verisinin ilk alanının değerini indekste taşıyan belgeleri de listeler. Belge tek kopyadır; `ZDH_FOLDER_DOC` satırı yazılmaz.
  - Alan eşlemesi: düzey `META` listesinin ilk adı, `ZDH_DTFLDT.TEXT` (herhangi bir dil) ya da `ZDH_DTFLD.FIELDNAME` ile eşleşen indeks alanları.
  - Değer `VALUE_S = normalize_for_search( meta değeri )`.
- `ZCL_DH_SEARCH` FolderId süzgecinde alt ağaçtaki doğrudan bağlı belgelere bu eşleşenleri ekler.
- `FolderText` eşleşen klasörün adıdır.

**Ruling 11 — Klasör eylemleri (Kabinetler)**

| Düğme | Davranış |
|---|---|
| Buraya yükle | `upload?folder=<id>`; yükleme ekranı hedef klasörü seçili açar (U yoksa düğme kapalı) |
| Alt klasör | sıradaki düzeyin üst veri alanları ya da serbest ad penceresi → `openChild` (C) |
| Paylaş | "Kişi ile paylaş" penceresi (kişi, izin "Görüntüle"); `grantFolder` U/A satırı (A). Bitiş tarihi yok: klasör kuralı süresiz. Belge paylaşım penceresi kullanılmaz. Yanlışsa: süreli klasör paylaşımı yok |
| Takip et | `Follow { ObjKind: 'F', ObjId }`, ikinci basışta siler ("Takibi bırak") |
| İndir | klasördeki görünür belgeler (alt klasörler dahil) `ZipDownload` ile |
| Taşı | yöneticiye görünür; ağaç seçimli pencere → mevcut `move` |
| Yeni kabinet | yöneticiye görünür; şablon (yayınlanmış) + ad → `newCabinet` |
| Şablonlar | yöneticiye görünür; `cabtpl` |

- Klasör izlemenin bildirimi: belge bir klasöre bağlanınca (Document `_Folders` oluşturma) o klasörü ve üstlerini takip edenlere `FOLLOW` bildirimi gider (`ZCL_DH_NOTIF=>folder_doc`).

**Ruling 12 — Klasör yetkileri kartı**

Satırlar:
1. kökün CAB rol satırları: Kim = rol adı, Tür "Rol", izin çipleri, Kaynak "Kabinetten devralındı";
2. bu klasörün ve üstlerinin `ZDH_FOLDER_ACL` satırları: Tür Kişi/Rol, izin "Görüntüle" (izin) ya da "Engelli" (D), Kaynak "Bu klasörde tanımlı" / "Üst klasörden devralındı";
3. `DYN_AUTH` düzeyinde "Sözleşmenin sorumlu birimi": Tür "Dinamik", izin "Görüntüle, Belge ekle", Kaynak "Şablondan".

- Veri: yeni özel varlıklar `ZC_DH_CabFolderAcl` ve `ZC_DH_CabRolePerm`; yalnız görünür klasörlerin satırları.
- "Üst klasörden devral" onay kutusu `NO_INHERIT` alanıdır; yalnız A ile değişir (`setInherit( FolderId, Inherit )` eylemi).

**Ruling 13 — Belge yükle**

- 4 adım göstergesi kullanıcının ilerlemesini izler:
  - Dosya: dosya seçilince ✓;
  - Belge türü ve indeks: zorunlular doluysa ✓;
  - SAP bağlantısı: nesne anahtarı girildiyse ya da tür SAP nesnesizse ✓;
  - Akış ve erişim: her zaman açık.
- İçerik deposu salt okunur: `DocType.RepoId · Repo.Descr`.
- "SAP nesnesi (<SapObj>)" + "SAP'den doldur":
  - yeni fonksiyon `DocType/fillFromSap(Doctype, ObjKey)` → `[{Fieldname, ValueC}]`;
  - `ZCL_DH_SAP_FILL` `SAP_SRC` = `TABLO-ALAN` alanlarını okur. Anahtar: `ObjKey` boşlukla bölünür, tablonun anahtar alanlarına (MANDT hariç, DD03L sırasıyla) eşlenir. Okunamayan alan boş kalır.
  - Nesne anahtarı belge oluştururken `_Objects { BoType: SapObj, BoKey: ObjKey }` olarak yazılır.
- Gizlilik: Genel 1 / Kuruma özel 2 / Gizli 3 / Çok gizli 4. Varsayılan türün `ConfDefault`'u. `ConfLevel` gönderilir.
- "Yükledikten sonra akışı başlat: <akış adı>":
  - türün `WfId`'si yoksa gizli;
  - `WF_START='A'` ise işaretli ve kapalı (zaten otomatik);
  - `M` ise işaretliyse oluşturduktan sonra `startFlow` çağrılır.
- Düğmeler "Taslak kaydet" (Ruling 2, `Status:'D'`) ve "Arşivle". Footer'daki eski "Yükle" kalkar.
- "Barkodlu toplu tarama" kartı görünür. Düğmeleri bilgi penceresi açar: "Geç arşivleme (barkod) ikinci aşamada; SAP OAC0/OAM1 yapılandırması gerekir." Yanlışsa: kartın düğmeleri iş yapmaz.
- Sektör / birim seçimi birim yolu (`Enerji / Muhasebe`) ile gösterilir.
- Hedef klasör `?folder=`'dan gelir, ayrıca seçilebilir.

**Ruling 14 — "Yetki analizinde aç"**

- `Access.fragment.xml`'e düğme eklenir: `effective?doc=<DocId>`.
- Yetki analizi `?doc=`'u test kutusuna yazar ve testi çalıştırır. `DocNo` belge kimliğini de kabul eder: `ZC_DH_AuthStep` bunu zaten yapıyor. Doğrulanmazsa Task 9'da `ZCL_DH_AUTH_EXPLAIN` belge kimliğini UUID olarak da arar.

**Ruling 15 — Sahte veri:** yeni `ui/scripts/content-mock.mjs` (`merge-main-mock.mjs` çağırır) prototipten üretir:
- 56 belge (`D.docs`: SearchResult + Document + DocIndex + DocObject);
- kabinet ağacı (`D.cabinets`: CabFolder + DocFolder);
- dört paylaşılan kayıtlı arama;
- CAB rol satırları.

Sahte SearchResult işleyicisi süzgeçleri, koşulları, alt klasör özyinelemesini ve otomatik bağlantıyı uygular. Mantığı `ui/scripts/search-logic.mjs`'de durur, ayrıca birim testlidir.

## Review Focus

1. Koşul değerinde kullanıcı biçimi (`2.840.000`, `1,5`, `01.12.2026`) ve boş değer: boş koşul yok sayılır, sayı ve tarih doğru çevrilir, geçersiz sayı/tarih satırı kırmızı işaretlenir ve arama yapılmaz. Test: `ExplorerModel.qunit.js` "koşul değeri çevrilir / geçersiz değer".
2. Kabinette V izni olmayan kök: kullanıcıya hiç görünmez, belge listesinde o kabinetin belgeleri klasör görünürlüğüne göre gelmez. Test: `ZCL_DH_CAB_AUTH` `bits_union_of_roles`, `admin_all_bits` ve `ZCL_DH_Q_CABFOLDER` `hidden_without_v`.
3. Şablon sonradan bozulmuşsa (`PUBLISHED_AT` dolu ama düzey kalıbı geçersiz) klasör açılmaz. Test: `ltcl_cab_open` `open_child_rechecks_template`.
4. Toplu indirmede sınır aşımı ve tek belgenin okunamaması: sınırda indirmez; okunamayan belge atlanır, ZIP'e `HATALAR.txt` eklenir. Test: `ZipDownload.qunit.js` "sınır aşımı" / "okunamayan belge".
5. Ad kalıbında eksik yer tutucu değeri (`{Karşı taraf}` boş): ileti 168, klasör açılmaz. Test: `ltcl_cab_open` `missing_meta_fails`.

---

### Task 1: Klasör veri modeli, kabinet izinleri ve kapsam türü (arka uç)

**Files:**
- Modify: `tools/spec/*.py` (klasör tabloları ve `Folder` iş nesnesi hangi spec dosyasındaysa), `abap/src/doc/zdh_folder.tabl.xml` (üretici), `abap/src/doc/zcl_dh_folder_acl_calc.clas.abap` + testclasses, `abap/src/doc/zi_dh_folderuserrule.ddls.asddls`.
- Create: `abap/src/doc/zcl_dh_cab_auth.clas.abap` + testclasses + xml, `abap/src/doc/zc_dh_cabfolder.ddls.asddls`, `zc_dh_cabfolderacl.ddls.asddls`, `zc_dh_cabroleperm.ddls.asddls` (özel varlıklar), `zcl_dh_q_cabfolder.clas.abap` + testclasses; servis tanımı `ZUI_DH_MAIN` ekleri.

**Interfaces:**
- Produces:
  - `ZCL_DH_CAB_AUTH=>root_of( iv_folder TYPE zdh_uuid ) RETURNING rv_root TYPE zdh_uuid`
  - `ZCL_DH_CAB_AUTH=>bits( iv_root TYPE zdh_uuid, iv_uname TYPE syuname DEFAULT sy-uname ) RETURNING rv_bits TYPE i`
  - `ZCL_DH_CAB_AUTH=>allowed( iv_folder TYPE zdh_uuid, iv_code TYPE char1, iv_uname … ) RETURNING rv TYPE abap_bool`
  - `ZCL_DH_CAB_AUTH=>set_bits_double( iv_bits ) / clear_double( )` (test)
  - Varlıklar:
    - `CabFolder { FolderId, ParentId, TplId, LvlSeq, Name, Meta, NoInherit, OrgId, DocCount, RootId, Perms }`
    - `CabFolderAcl { FolderId, PrincipalKind, Principal, PrincipalText, Effect }`
    - `CabRolePerm { RootId, RoleId, RoleText, Bits }`

- [ ] **Step 1: ABAP Unit testlerini yaz** (`zcl_dh_cab_auth` testclasses, OSQL test ortamı `ZDH_FOLDER`, `ZDH_ROLE_APP`, `ZDH_USER_ROLE`, `ZDH_ROLE`, `ZDH_USER`, `ZDH_ORG_FLAT`):
  - `root_of_walks_up`: f3→f2→f1, `root_of( f3 ) = f1`.
  - `bits_union_of_roles`: iki rol 1 ve 4 → 5.
  - `expired_role_ignored`: VALID_TO dün → 0.
  - `admin_all_bits`: `zcl_dh_auth=>set_admin_double( abap_true )` → 31.
  - `allowed_checks_letter`: bit 4, `allowed( f3, 'U' )` doğru, `'C'` yanlış.
  - `zcl_dh_q_cabfolder` testclasses `hidden_without_v`: bit 0 → satır yok; bit 1 → kök ve çocuklar; f2'de U ALICE D → f2 yok.
  - `zcl_dh_folder_acl_calc` testclasses'a `no_inherit_stops_parent_deny`: f1'de U ALICE D, f2 `NO_INHERIT='X'` → f2 için ALICE engelli değil, f1 için engelli.
- [ ] **Step 2: `npm run -s lint:abap` RED** — Expected: `ZCL_DH_CAB_AUTH` bulunamadı ve `NO_INHERIT` bilinmiyor.
- [ ] **Step 3: Uygula**:
  - tablo alanları (`LVL_SEQ` INT4, `META` STRING, `NO_INHERIT` ABAP_BOOLEAN);
  - `ZR_DH_Folder` eşlemesine `LvlSeq, Meta, NoInherit`;
  - `ZCL_DH_CAB_AUTH`;
  - hesap sınıfında `NO_INHERIT`;
  - `ZI_DH_FolderUserRule` rol kolu `ZI_DH_RoleCover` + klasör `ORG_ID` kapsamı (Ruling 8);
  - üç görünüm ve DCL'leri.
  - Üç varlık özel varlıktır, sağlayıcıları `ZCL_DH_Q_CABFOLDER` (varlık adına göre dallanır). `CabFolderAcl` ve `CabRolePerm` yalnız görünür klasörlerin ve köklerin satırlarını verir.
- [ ] **Step 4: `npm run -s lint:abap` GREEN** — Expected: 0 issue, check-mock-services ve check-query-paging OK.
- [ ] **Step 5: Commit** — `M7d: klasör düzeyi/üst verisi, kabinet izinleri, klasör kapsam türü`.

### Task 2: Şablondan klasör açma ve klasör eylemleri (arka uç)

**Files:**
- Create: `abap/src/doc/zcl_dh_cab_open.clas.abap` + testclasses + xml; eylem parametreleri `ZA_DH_NewCabinet { TplId, Name }`, `ZA_DH_OpenChild { ParentId, Meta, Name }`, `ZA_DH_FolderGrant { FolderId, PrincipalKind, Principal }`, `ZA_DH_FolderRef { FolderId }`, `ZA_DH_FolderInherit { FolderId, Inherit }`.
- Modify: `Folder` BDEF ve havuzu (statik eylemler), Document havuzu (`validateFolders` U izni; `folder_doc` bildirimi), `zcl_dh_notif.clas.abap` (`folder_doc`), ileti sınıfı (166 "Bu klasöre belge ekleme izniniz yok", 167 "Şablon yayınlanmamış", 168 "&1 alanı boş: klasör adı oluşturulamadı", 169 "Klasör boş değil").

**Interfaces:**
- Consumes: Task 1 `ZCL_DH_CAB_AUTH`; M7c `ZCL_DH_CAB_TPL=>check( tt_level )`, `CabinetLevel` alanları.
- Produces:
  - `ZCL_DH_CAB_OPEN=>new_cabinet( iv_tpl_id, iv_name ) RETURNING rv_folder RAISING zcx_dh`
  - `ZCL_DH_CAB_OPEN=>open_child( iv_parent, iv_meta TYPE string (JSON), iv_name TYPE string ) RETURNING rv_folder RAISING zcx_dh`
  - `ZCL_DH_CAB_OPEN=>fill_pattern( iv_pattern, iv_meta ) RETURNING rv RAISING zcx_dh`
  - OData statik eylemleri `Folder/newCabinet`, `openChild`, `grantFolder`, `revokeFolder`, `removeFolder`, `setInherit`; sonuç `[1] ZA_DH_FolderRef`.

- [ ] **Step 1: ABAP Unit** (`ltcl_cab_open`, OSQL ortamı klasör, şablon, düzey ve metin tabloları; `ZCL_DH_CAB_AUTH` çifti):
  - `fill_pattern_replaces`: `{Sözleşme no} · {Karşı taraf}` + meta → `SZL-1 · ACME`.
  - `missing_meta_fails`: boş `Karşı taraf` → zcx_dh 168.
  - `new_cabinet_needs_published`: yayınsız → 167; yayınlı → kök `LVL_SEQ 0`.
  - `open_child_creates_auto_subs`: düzey 1'de `AUTO_SUB` iki ad → çocuk + 2 alt klasör (`LVL_SEQ = düzey sayısı + 1`).
  - `open_child_rechecks_template`: yayınlı şablonun düzey 1 kalıbı boş → `check`'in ilk iletisiyle hata.
  - `open_child_needs_c`: bit 1 (yalnız V) → 040.
  - `free_subfolder_after_last_level`: ebeveyn alt klasör düzeyinde → `iv_name` ile çocuk, meta boş.
  - `dyn_auth_sets_org`: `DYN_AUTH` düzeyi, meta `Sorumlu birim = EN-SA` → çocuğun `ORG_ID` = `EN-SA` biriminin kimliği.
  - Document havuzu testclasses `folder_link_needs_u`: bit 1 ile `_Folders` oluşturma → 166.
  - `zcl_dh_notif` `folder_doc_notifies_followers`: f1 takipçisi, f2'ye bağlanan belge → bildirim 1.
- [ ] **Step 2: lint RED** — Expected: `ZCL_DH_CAB_OPEN` yok.
- [ ] **Step 3: Uygula.**
  - Klasör yazımı mevcut `Folder` unmanaged save'inin tablo yazımıyla aynıdır: `ZDH_FOLDER` + `ZDH_FOLDERT` (kullanıcı dili), ardından `ZCL_DH_FOLDER_ACL_CALC=>rebuild( )`.
  - `removeFolder` çocuklu ya da belgeli klasörde 169.
- [ ] **Step 4: lint GREEN.**
- [ ] **Step 5: Commit** — `M7d: şablondan klasör açma, klasör eylemleri ve izin denetimi`.

### Task 3: Arama genişlemesi, taslak durumu ve kayıtlı arama (arka uç)

**Files:**
- Modify:
  - `abap/src/doc/zc_dh_searchresult.ddls.asddls`, `zcl_dh_search.clas.abap` + testclasses, `zcl_dh_q_search.clas.abap`;
  - `zdh_doc_status.doma.xml` (+D);
  - Document BDEF/havuz: `Status` `readonly : update`, oluştururken yalnız A/D, `validateStatus`; `archive` eylemi; `setDefaults` A; otomatik akış D'de başlamaz;
  - `tools/spec/t19_collab.py` (SavedSearch);
  - ileti 170 "Belge durumu yalnız A ya da D olabilir".
- Create: `zdh_saved_srch` tablosu (üretici), SavedSearch RAP nesneleri (üretici).

**Interfaces:**
- Consumes: Task 1 `LVL_SEQ`, `META`; M7c `ZDH_CAB_LVL.SAP_MATCH`, `META`.
- Produces:
  - SearchResult yeni alanları ve süzgeçleri (Ruling 3);
  - `IndexFilter` işleçleri;
  - `Document/archive`;
  - `SavedSearch { SrchId, Uname, Name, Criteria, Shared, CreatedAt }` (collab).

- [ ] **Step 1: ABAP Unit** (`zcl_dh_search` testclasses'a):
  - `filter_ne_gt_lt`: VALUE_N 100/200 → GT 150 bir, LT 150 bir, NE `100` bir.
  - `filter_bt_dates`: VALUE_D 20261201 / 20261215, BT `20261205;20261231` → bir.
  - `disp_status_order`: D belge → D; çalışan örnek → F; son örnek J → J; diğer → A.
  - `filter_repo_sector`: iki birim, iki sektör → SectorId süzgeci bir.
  - `auto_link_by_meta`: `SAP_MATCH` düzeyi, klasör meta `{"Sözleşme no":"SZL-1"}`, belge indeksi `Sözleşme no` = `szl-1` → klasör süzgecinde gelir; `FolderText` klasör adı.
  - `source_sap_or_hub`: `ZDH_DOC_OBJ` satırlı belge S, diğeri H.
  - Document havuzu: `create_draft_no_autostart` (WF_START A türü, Status D → örnek yok); `archive_starts_flow` (D → A, örnek 1); `status_x_rejected` (Status X → 170).
- [ ] **Step 2: lint RED** — Expected: bilinmeyen alanlar.
- [ ] **Step 3: Uygula** Ruling 2, 3, 4 ve 10. `ZC_DH_SavedSearch` DCL'si `Uname = aspect user or Shared = 'X'`; `CRITERIA` en çok 4000 karakter (doğrulama, ileti 011).
- [ ] **Step 4: lint GREEN.**
- [ ] **Step 5: Commit** — `M7d: arama alanları ve işleçleri, taslak belge, kayıtlı arama`.

### Task 4: Sahte veri ve arama mantığı

**Files:**
- Create: `ui/scripts/content-mock.mjs`, `ui/scripts/search-logic.mjs`, `ui/scripts/test/search-logic.test.mjs` (node:test).
- Modify: `ui/scripts/merge-main-mock.mjs` (çağrı + EXTRA kümeleri `CabFolder`, `CabFolderAcl`, `CabRolePerm`, `DocObject`, `ValueName`), collab sahte servisi (SavedSearch), `zdh.main/webapp/localService/*` (üretilir), check-mock-services uyumu.

**Interfaces:**
- Produces:
  - `search-logic.mjs`: `filterDocs(aDocs, oQuery, oCtx) → aDocs`
    - `oQuery = {q, RepoId, DocType, SectorId, DispStatus, FolderId, IndexFilter}`
    - `oCtx = {folders, folderDocs, levels}`
  - Sahte `SearchResult` işleyicisi bu işlevi çağırır.
  - Sahte `Folder` statik eylemleri `newCabinet`, `openChild`, `grantFolder`, `revokeFolder`, `removeFolder`, `setInherit`; `DocType/fillFromSap` (BKPF/VBAK/PREL için prototip örnek değerleri); `Document/archive`.

- [ ] **Step 1: node testleri yaz** (`search-logic.test.mjs`):
  - "serbest metin indeks değerinde de arar (Navoi → 3 belge)": prototip verisinde beklenen sayı, yazarken prototip süzgeciyle sayılıp sabitlenir.
  - "GT Tutar 100000000".
  - "BT tarih".
  - "alt klasör özyinelemesi: Sözleşmeler kökü 35 belge (prototip ağaç sayacı)".
  - "otomatik bağlantı: SZL-2026-0141 klasörü Faturalar'daki 4 SAP faturasını da verir".
- [ ] **Step 2: `node --test ui/scripts/test/search-logic.test.mjs` RED** — Expected: modül yok.
- [ ] **Step 3: Uygula**; `node ui/scripts/merge-main-mock.mjs` sahte veriyi üretir.
- [ ] **Step 4: node testleri GREEN; `npm run -s lint:abap` (check-mock-services OK).**
- [ ] **Step 5: Commit** — `M7d: prototipten belge ve kabinet sahte verisi, sahte arama mantığı`.

### Task 5: Belge gezgini ekranı

**Files:**
- Create: `zdh.main/webapp/screens/content/Explorer.view.xml`, `Explorer.controller.js`, `ExplorerModel.js`, `SaveSearch.fragment.xml`; `zdh.lib/src/zdh/lib/ZipDownload.js` + `zdh.lib` unit testi; `zdh.main/webapp/test/unit/ExplorerModel.qunit.js`; OPA `test/integration/opaContent.qunit.js` + `pages/Content.js` (testsuite'e kayıt).
- Modify: `manifest.json` (rota `explorer:?query:`), `model/Menu.js` (explorer → `explorer`), `Shell.controller.js` (arama → `explorer?q=`), gösterge paneli DOCS KPI hedefi, `test/unit/Menu.qunit.js`, mevcut `opaTests` gezgin senaryoları (yeni ekrana göre), i18n `ex*`.

**Interfaces:**
- Consumes: Task 3 alanları; Task 4 sahte veri.
- Produces:
  - `ExplorerModel.conditionFilter(aConds, mFieldTypes) → {json: string, errors: [index]}`
    - `aConds = [{field, op: "=|≠|>|<|içerir|arasında", low, high}]`
    - `mFieldTypes = {field: "C|N|D"}`
    - `json`, `IndexFilter` için `[{field, op, low, high}]`
  - `ExplorerModel.criteria(oState) → object` ve `ExplorerModel.applyCriteria(oCriteria) → oState parçası`
  - `ExplorerModel.queryString(oState, sIndexJson) → $filter`
  - `ExplorerModel.fieldOptions(aDocTypeFields) → [{key, text}]`: arananabilir alanlar, tür sırasıyla, teke indirilmiş.
  - `ZipDownload.run({ items: [{name, url, size}], maxCount: 50, maxBytes: 209715200, fileName }) → Promise<{added, failed}>`

- [ ] **Step 1: Birim testleri yaz:**
  - `ExplorerModel.qunit.js`:
    - "koşul değeri çevrilir": `{Tutar,>,"2.840.000"}` N → `{field:"Tutar", op:"GT", low:"2840000"}`.
    - `"1,5"` → `"1.5"`.
    - `"01.12.2026"` D → `"20261201"`.
    - "arasında": iki değer → BT low/high.
    - "geçersiz değer": `"abc"` N → `errors [0]`.
    - "boş koşul yok sayılır".
    - "içerir → CP".
    - "kayıtlı ölçüt gidiş-dönüş eşit".
    - "fieldOptions tekrarsız".
  - `ZipDownload.qunit.js` (sahte `fetch`):
    - "sınır aşımı" (51 öğe → reddedilir, fetch çağrılmaz).
    - "okunamayan belge" (biri 404 → added 1, failed 1, ZIP'te `HATALAR.txt`).
- [ ] **Step 2: karma RED** — Expected: modüller yok.
- [ ] **Step 3: Ekranı uygula** (prototip `explorer` düzeni):
  - PageHeader düğmeleri "Aramayı kaydet", "Belge yükle".
  - Uyarı şeridi "Varsayım…".
  - Süzgeç kartı:
    - metin, Depo, Belge türü, Sektör, Durum, "Ara";
    - açılır "İndeks koşulları" satırları: alan Select, işleç Select, değer Input, "arasında"da ikinci Input, sil düğmesi. Varsayılan satır `Tutar > ""`, "Koşul ekle" `Satıcı = ""`. Son satır silinince varsayılana döner. İpucu metni;
    - "Kayıtlı aramalar:" çipleri.
  - Sonuç kartı:
    - "Bulunan belge: n", "Toplu indir", "Akış başlat", "Excel";
    - tablo sütunları Belge (başlık + `BİÇİM · boyut MB`), Tür (ad + `tür · depo`), SAP nesnesi (SapObj + ObjKey), Sektör / birim (OrgPath), Tarih, Boyut, Durum (StatusPill: A good "Arşivlendi", F warn "Akışta", J bad "Reddedildi", D neutral "Taslak");
    - boş metin prototipten.
  - Davranış:
    - arama yüklenişte, "Ara"da, Enter'da ve dört seçimin değişiminde çalışır;
    - satır → `AppNav.toDocument`;
    - `?q=` metin kutusuna yazılır;
    - büyük sonuçta `$top=200` + "Daha fazla" (growing).
- [ ] **Step 4: OPA yaz ve çalıştır** (`opaContent.qunit.js`, İngilizce metinler):
  - "explorer lists prototype documents": 56 sonuç, ilk satır başlığı.
  - "index condition GT filters": `Amount > 100.000.000` → n.
  - "saved search chip applies type and status".
  - "save search adds chip".
  - "global search opens explorer with text".
  - "row opens document".
  - Expected: hepsi SUCCESS.
- [ ] **Step 5: Birim GREEN; zdh.main tam paket; ui lint 0.**
- [ ] **Step 6: Commit** — `M7d: belge gezgini ekranı (koşul satırları, kayıtlı aramalar, toplu işlemler)`.

### Task 6: Kabinetler ekranı

**Files:**
- Create: `zdh.main/webapp/screens/content/Cabinets.view.xml`, `Cabinets.controller.js`, `CabinetModel.js`, `OpenChild.fragment.xml`, `NewCabinet.fragment.xml`, `FolderGrant.fragment.xml`, `MoveFolder.fragment.xml`; `test/unit/CabinetModel.qunit.js`; OPA senaryoları `opaContent.qunit.js`'e.
- Modify: `manifest.json` (rota `cabinets:?query:`), `Menu.js` (cabinets → `cabinets`), `Menu.qunit.js`, i18n `cb*`, `css/style.css` (ağaç sayacı, alt klasör kartları).

**Interfaces:**
- Consumes: Task 1–2 varlıkları ve eylemleri; Task 5 `ZipDownload`; zdh.lib `StatusPill`.
- Produces:
  - `CabinetModel.tree(aFolders) → [{id, name, level, count (özyinelemeli), nodes}]`
  - `CabinetModel.path(mById, sId) → [{id, name}]`
  - `CabinetModel.nextLevel(oFolder, aLevels) → {mode: "meta"|"free", level?, fields?: [string]}`
  - `CabinetModel.aclRows(oFolder, aAncestors, aAcl, aRolePerms, oLevel) → [{who, kind, perms: [string], source}]`
  - `CabinetModel.can(iPerms, sLetter) → boolean`

- [ ] **Step 1: Birim testleri:**
  - "tree sayaçlar özyinelemeli (Sözleşmeler 35)".
  - "path kökten".
  - "nextLevel düzey 3'te meta alanları; son düzeyden sonra free".
  - "aclRows kaynakları: rol → Kabinetten devralındı, üst ACL → Üst klasörden devralındı, DYN_AUTH → Şablondan".
  - "can bit".
- [ ] **Step 2: karma RED.**
- [ ] **Step 3: Ekranı uygula** (prototip `cabinets` düzeni):
  - Başlık düğmeleri "Şablonlar", "Yeni kabinet" (yönetici).
  - Sol kart: "Klasörde ara" + Enter → `explorer?q=`; ağaç (ikon, ad, sayaç); ilk açılışta ilk kökün yolu.
  - Ayrıntı kartı: kırıntı, ad, düzey çipi (`LvlName`, kök "Kabinet"), "Şablon: <ad>" çipi, araç çubuğu (Ruling 11; izne göre etkin), üst veri anahtar/değer.
  - `SAP_MATCH` düzeyinde "Otomatik bağlantı kuralı" bilgi kutusu.
  - Alt klasör kartları: ad, `<düzey> · <n> belge`.
  - "Belgeler (n)": "Alt klasörler dahil" ipucu; SearchResult `FolderId eq` sütunları Belge, Tür, Klasör (`FolderText`), Kaynak (`SAP · <SapObj>` ya da "DocHub" çipi), Tarih, Durum; boş metin prototipten.
  - "Klasör yetkileri": "Üst klasörden devral" + "Ekle" (A), tablo (Ruling 12).
  - `?folder=` ile açılış seçimi.
- [ ] **Step 4: OPA:**
  - "cabinets tree and contract folder": SZL-2026-0141 seçilir, 7 belge, Kaynak çipleri, 4 yetki satırı.
  - "open child from template": Toshkent altında "Alt klasör" → üst veri penceresi → yeni klasör ağaçta.
  - "follow toggles".
  - "upload here opens upload with folder".
  - Expected: SUCCESS.
- [ ] **Step 5: Birim GREEN; zdh.main tam paket; ui lint 0.**
- [ ] **Step 6: Commit** — `M7d: kabinetler ekranı (şablondan klasör, izinler, otomatik bağlantı)`.

### Task 7: Belge yükle yeniden düzeni ve SAP'den doldurma

**Files:**
- Modify: `zdh.upload/webapp/view/Upload.view.xml`, `controller/Upload.controller.js`, `model/DocService.js` (ConfLevel, Status, `_Objects`, `startFlow`, `fillFromSap`), `model/IndexForm.js` (dolu değer yazma `setValues(mValues)`), `i18n/*.properties`; testler `test/unit/DocService.qunit.js`, `IndexForm.qunit.js`, yeni `test/unit/UploadSteps.qunit.js`.
- Create: `zdh.upload/webapp/model/UploadSteps.js`; arka uç `abap/src/doc/zcl_dh_sap_fill.clas.abap` + testclasses, `DocType` fonksiyonu `fillFromSap` (BDEF/havuz, sonuç `ZA_DH_IndexValue { Fieldname, ValueC }`).

**Interfaces:**
- Consumes: Task 3 `Status:'D'`, Document `_Objects`; Task 2 `validateFolders`.
- Produces:
  - `ZCL_DH_SAP_FILL=>key_where( iv_table, iv_key ) RETURNING rv_where RAISING zcx_dh`
  - `ZCL_DH_SAP_FILL=>fill( iv_doctype, iv_key ) RETURNING rt TYPE tt_value`
  - `UploadSteps.state({files, requiredOk, needsSap, objKey}) → [{key, done, current}]`
  - `DocService.createDocument(oArgs)` yeni alanları `ConfLevel`, `Status`, `ObjKey`, `SapObj`.

- [ ] **Step 1: Testler:**
  - ABAP `key_where_splits_by_dd03l`: DD03L test çifti BKPF (BUKRS, BELNR, GJAHR), `"2000 5100014756 2026"` → `BUKRS = '2000' AND BELNR = '5100014756' AND GJAHR = '2026'`.
  - `key_where_too_many_parts` → zcx_dh 011.
  - `fill_skips_unknown_table` → boş.
  - JS `UploadSteps.qunit.js`: "dosya yok → 1 current", "zorunlular dolu → 2 done, 3 current", "SAP nesnesiz tür → 3 done".
  - `DocService.qunit.js`: "taslak Status D gönderir", "nesne anahtarı _Objects olur", "gizlilik gönderilir".
- [ ] **Step 2: RED** (lint ve `KARMA_TEST` zdh.upload).
- [ ] **Step 3: Uygula** Ruling 13 (prototip `upload` düzeni: adım çubuğu, sol bırakma kartı + dosya listesi ilerlemeyle, barkod kartı, sağ form, alt düğmeler).
- [ ] **Step 4: GREEN; zdh.upload tam paket; zdh.main OPA "upload here" senaryosu.**
- [ ] **Step 5: Commit** — `M7d: belge yükle prototip düzeni, SAP'den doldurma, taslak ve gizlilik`.

### Task 8: Belge detayı — "Yetki analizinde aç", "Arşivle"

**Files:**
- Modify: `zdh.explorer/webapp/ext/fragment/Access.fragment.xml`, `ext/controller/DocActions.js` (`onOpenEffective`, `onArchive`), `manifest.json` (archive başlık eylemi, `visible` `Status eq 'D'`), explorer i18n; `zdh.main/webapp/screens/auth/Effective.controller.js` (`?doc=`); testler `zdh.explorer` `DocActions` unit (yeni `test/unit/DocActions.qunit.js`) ve explorer OPA.

**Interfaces:**
- Consumes: Task 3 `archive`; `AppNav.navigate("effective", {doc})`.
- Produces: `DocActions.effectiveHash(sDocId) → "#DocHub-manage&/effective?doc=<id>"`.

- [ ] **Step 1: Testler:**
  - `DocActions.qunit.js` "effectiveHash".
  - zdh.main OPA "effective opens with doc and runs test" (`effective?doc=<d1>` → sonuç kutusu görünür).
  - Explorer OPA "access section has open-in-analysis button".
- [ ] **Step 2: RED.**
- [ ] **Step 3: Uygula** Ruling 14 ve "Arşivle".
- [ ] **Step 4: GREEN; zdh.explorer ve zdh.main tam paket.**
- [ ] **Step 5: Commit** — `M7d: belge detayından yetki analizine geçiş ve taslak arşivleme`.

### Task 9: Belgeler

**Files:** `docs/kurulum.md` §21, `docs/kararlar.md` "M7d", `docs/ozellikler.md`, `docs/bekleyen-kararlar.md` C4.

- [ ] **Step 1:** `kurulum.md` §21:
  - etkinleştirme sırası (tablolar, görünümler, servis bağlamaları `ZUI_DH_MAIN` / `ZUI_DH_COLLAB` yeniden yayın);
  - kabinet izinlerinin rol ekranında verilmesi;
  - ilk kabinetin açılışı;
  - `OPEN_MODE 'S'` yok;
  - barkodlu geç arşivleme ikinci aşama;
  - denetimler: V'siz kullanıcı kabineti görmez, C'siz "Alt klasör" kapalı, U'suz yükleme 166.
- [ ] **Step 2:** `kararlar.md` M7d bölümü (bu planın Ruling'leri ve ledger Ruling'leri); `ozellikler.md` Belge gezgini, Kabinetler, Belge yükle, Kayıtlı aramalar, Koşullu arama, Klasör yetkisi → ✅ M7d; `bekleyen-kararlar.md` C4 "M7d'de uygulandı".
- [ ] **Step 3: `npm run -s lint:abap`** — Expected: 0.
- [ ] **Step 4: Commit** — `M7d: kurulum, kararlar ve özellik listesi`.
