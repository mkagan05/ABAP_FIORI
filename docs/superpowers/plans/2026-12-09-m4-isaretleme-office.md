# M4 — Belge işaretleme, tarayıcıda Office (OnlyOffice), Belge inceleme — Uygulama Planı

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** PDF ve görsellerin üstüne kişi/zamanla ayrı katmanda işaret (vurgu, not, serbest çizim, damga) ve “İşaretli PDF indir”; DOCX/XLSX/PPTX'in kurum içi OnlyOffice ile tarayıcıda düzenlenmesi (JWT, ICF dosya ve geri çağırma, kaydedince yeni sürüm); prototipteki “Belge inceleme” ekranı (adım çubuğu, editör, değişiklik listesi + kabul/ret, sürümler + karşılaştır, nihai sürüm kuralları) ve akışta inceleme turu, ara sürüm (v0.x), nihai sürüm (v1.0, kilitli).

**Architecture:** Kurallar `ZDOCHUB_COLLAB` içinde saf sınıflarda (`ZCL_DH_MARKUP`, `ZCL_DH_JWT`, `ZCL_DH_OO`, `ZCL_DH_DOCX`, `ZCL_DH_FINAL`), ABAP Unit'li. `ZUI_DH_COLLAB`'a `Markup` (yönetilen BO), `DocWork` (belge başına eylemler: `editOnline`, `forceSave`, `decideChanges`, `logMarkedPdf`), `DocChange`, `DocText`, `CollabVersion` eklenir. OnlyOffice'in eriştiği ICF düğümü `/sap/bc/zdh_oo` (`ZCL_DH_OO_HTTP`). Akış motoru `final` adımını ve inceleme turunu çalıştırır; geçit koşuluna `PENDING_CHANGES` alanı eklenir. Arayüzde `zdh.lib` yeni parçalar: `MarkupLayer` (SVG), `markupGeom`, `markupPdf` (pdf-lib), `OfficeEditor`, `textDiff`; gezgin belge sayfasına “İşaretle” ve “Tarayıcıda düzenle”; `zdh.main`'e “Belge inceleme” ekranı.

**Tech Stack:** ABAP 7.57 + RAP + CDS; `cl_abap_hmac` (HS256), `cl_abap_zip`, `cl_http_client` (SM59 `ZDH_ONLYOFFICE`), SSF (`SSF_KRN_ENVELOPE`/`SSF_KRN_DEVELOPE`); SAPUI5 1.108, OData V4, FE V4 uzantıları; pdf.js 4.10 (mevcut), UTIF (mevcut), pdf-lib 1.17.1 (yeni, `copy-thirdparty.mjs`); OnlyOffice Docs (kurum içi, kurucu); karma-ui5 QUnit + OPA, sap-fe-mockserver.

**Spec:** `docs/superpowers/specs/2026-12-09-dochub-prototip-ekranlari-design.md` (§2 hedef 4–5, §4, §5, §6.5, §6.6, §7 `ZDH_DOC_VER`/`ZDH_MARKUP`/`ZDH_OO_SESS`, §8 `ZUI_DH_COLLAB` `editOnline`, `ZCL_DH_OO_HTTP`, §9 `MarkupLayer`/`OfficeEditor`, §9.1 Belge inceleme, §9.2, §12 JWT ve OnlyOffice erişimi, §13 M4). Prototip: `docs/prototip-envanteri.md` bölümleri `review`, `doc` (Önizleme, Sürümler), `tasks` (“İncelemeyi aç”), `designer` (review düğümü ayarları, WF02).

## Global Constraints

- M1–M3 planlarının Global Constraints maddeleri aynen geçerli (önekler, üretici `python3 tools/abapgit_gen.py`, abaplint 0, dört dil tr/en/ru/uz, commit kuralı ve eki, doğrulama `npm run -s lint:abap`, `cd ui && npm run -s lint && npm test`).
- **OnlyOffice JWT anahtarı depoya yazılmaz, kullanıcıdan istenmez** (spec §4, §6.6). Kurucu anahtarı OnlyOffice `local.json`'a ve SAP'de rapor `ZDH_OO_SECRET` ile (SSF ile şifreli) girer; depoda yalnız yer adları (SM59 `ZDH_ONLYOFFICE`, SSF uygulaması `ZDHOO`) durur.
- Asıl dosya işaretle değişmez; işaretler `ZDH_MARKUP`'ta, koordinatlar sayfaya göre 0–1 oranı (spec §6.5).
- İşareti görme/ekleme belgeyi görme yetkisine bağlı; başkasının işaretini yalnız sahibi ya da yönetici siler (spec §6.5).
- Çalışma anında internetten bir şey yüklenmez; OnlyOffice `api.js` kurum içindeki Document Server'dan (`ZDH_CONFIG` `OO_URL`) yüklenir (spec §5).
- OnlyOffice indirme jetonu yalnız SHA-256 özetiyle saklanır, tek kullanımlık ve oturum süresiyle sınırlı (spec §6.6 adım 4).
- Metinler prototipten birebir (Türkçe), dört dile çevrilir.

## Kapsam kararları (spec'e göre)

- **Ruling 1 — İşaret modeli:** `ZDH_MARKUP` (MARK_ID uuid; DOC_ID; VER_NO INT4; PAGE INT4 ≥ 1; KIND CHAR1 `H` vurgu / `N` not / `D` çizim / `S` damga; GEOM STRING JSON; COLOR CHAR7 `#RRGGBB`; TEXT STRING ≤ 500; STAMP CHAR10 `APPROVED REJECTED SEEN DRAFT`; CREATED_BY; CREATED_AT). Geometri: H `{"x","y","w","h"}`, N ve S `{"x","y"}`, D `{"pts":[[x,y],…]}` (2–500 nokta); tüm değerler 0–1, w,h > 0. Sayfa başına en çok 200 işaret. İşaret sürüme bağlıdır; yeni sürümde eski işaretler o sürümle birlikte görünür (sürüm seçilince). Güncelleme yalnız sahibinde (metin ve geometri). Renkler: `#FFD400` sarı, `#E9730C` turuncu, `#00A3A3` camgöbeği, `#5D36FF` mor, `#BB0000` kırmızı. Damga metni: “ONAYLANDI / REDDEDİLDİ / GÖRÜLDÜ / TASLAK” + tarih + kişi adı (istemcide dilde kurulur, arka uç kodu saklar).
- **Ruling 2 — İşaretli PDF:** İstemcide pdf-lib ile. PDF: asıl dosyanın kopyasına vektör çizilir (y ekseni çevrilir). JPG/PNG: görsel bir PDF sayfasına konur; TIFF: UTIF ile her sayfa kanvasa çözülüp PNG olarak konur. **Metin içeren işaretler (not, damga) kanvasta 3× çözünürlükte çizilip PNG olarak gömülür** — pdf-lib standart yazı tipleri Türkçe/Kiril harfleri yazamaz, yazı tipi gömmek ~600 KB ekler. İndirme `DocWork.logMarkedPdf(VerNo)` ile erişim günlüğüne `MPDF` eylemiyle yazılır (raporlarda indirme sayılır). Yanlışsa: işaretli PDF'te not metni seçilemez/aranamaz.
- **Ruling 3 — JWT anahtarı:** SM59 hedefindeki parola standart API ile okunamadığından (spec §12 risk satırı, seçenek 2) anahtar `ZDH_SECRET` tablosunda (SECRET_KEY CHAR30, VALUE RAWSTRING) SSF zarfıyla şifreli durur; SSF uygulaması `ZDHOO` (SSFA, sistem PSE'si). Giriş yalnız rapor `ZDH_OO_SECRET` ile (gizli giriş alanı, `ZDH_APP` ACTVT 02); tablonun yetki grubu `ZDHS`, SE16 bakımı kapalı. Okuma arayüzü `ZIF_DH_SECRET` (`get( iv_key ) RETURNING xstring`), birim testlerinde dublör. Sistemde ilk kez doğrulanır; SSF yoksa kurulum durur (kurulum.md'ye yazılır). Yanlışsa: SSF ayarı olmadan OnlyOffice açılmaz (ileti 127).
- **Ruling 4 — OnlyOffice oturumu:** `ZDH_OO_SESS` (SESS_ID uuid; DOC_ID; VER_NO; DOC_KEY CHAR128; UNAME; MODE CHAR1 `E` düzenle / `T` izleyerek / `S` öneri / `V` salt okunur; TOKEN_HASH RAW32; TOKEN_USED; EXPIRES_AT; STATUS CHAR1 `O` açık / `S` kaydedildi / `C` kapandı değişiksiz / `X` hata; CREATED_AT). Süre `OO_SESSION_HOURS` (8). Belge anahtarı `<doc_id 32 hane>-<ver_no>-<10 rastgele hex>`; aynı sürüm için açık (`O`) oturum varsa yeni gelen düzenleyici **aynı anahtarı** alır (ortak düzenleme). Düzenleme kipleri (`E T S`) belgeyi teslim alır: ilk açan `CO_BY` olur; açık OnlyOffice oturumu olan diğer kişiler de düzenleyebilir; açık oturumu olmayan başkası 098/097 alır. `V` teslim almaz ve yalnız RD ister; `E T S` belgede CH ister.
- **Ruling 5 — Kip eşlemesi:** belge sayfasından açılış `T`; inceleme adımının `mode` ayarı `track → T`, `suggest → S`, `ro → V`. OnlyOffice: `T` → `mode=edit`, `permissions {edit:true, review:true, comment:true}`, `editorConfig.customization.review.trackChanges=true`; `S` → `permissions {edit:false, review:true, comment:true}`; `E` (yönetici, inceleme dışı “izlemesiz”) kullanılmaz — M4'te dışarıya sunulmaz, kip alanında saklı; `V` → `mode=view`, `permissions {edit:false, comment:true}`. Kullanıcı adı `editorConfig.user {id: SAP kullanıcısı, name: tam ad}`; dil kullanıcının dili.
- **Ruling 6 — ICF `/sap/bc/zdh_oo`:** `GET /file?token=<jeton>` (jeton özetiyle aranır, oturum `O` ve süresi geçmemiş, ilk kullanımdan sonra `TOKEN_USED`; ikinci istek 410) ve `POST /callback`. Her ikisi de Document Server'ın JWT'sini ister (`Authorization: Bearer`, geri çağırmada gövdedeki `token` da kabul): imza HS256, `alg` başka ise ret, `exp` geçmişse ret. Geri çağırma: durum 2 (kaydet, herkes kapattı) → dosyayı indir, yeni sürüm, oturumlar `S`, kilit kalkar; 6 (zorla kaydet) → yeni sürüm, kilit kalır; 4 (değişiklik yok) → `C`, kilit kalkar; 3/7 (hata) → `X`, kilit kalır (yönetici bırakır), denetime `OO_ERR`. **Dosyanın indirildiği `url`'nin şeması+sunucusu `OO_URL`'ninkiyle aynı olmalı** (SSRF); indirme SM59 `ZDH_ONLYOFFICE` üzerinden. Yanıt her zaman `{"error":0}` ya da `{"error":1}`. Anonim düğüm, ayrı sistem kullanıcısı (parolası yalnız SICF'te), yalnız HTTPS, dışarı açılmaz (yalnız Document Server'ın ağından).
- **Ruling 7 — Sürüm etiketi:** `ZDH_DOC_VER`'e `VER_LABEL CHAR10`, `IS_INTERIM`, `IS_LOCKED`, `NOTE CHAR255`. Belgenin açık akış örneğinin grafiğinde `final` adımı varsa yeni sürüm ara sürümdür: `v<ana>.<ara+1>` (ilk `v0.1`); yoksa ana sürüm `v<ana+1>.0`. Eski satırlarda etiket boş → arayüz `v<VerNo>` gösterir. `final` adımı `v1.0` (ya da sonraki ana) oluşturur, kilitler. Ara sürümleri yalnız belgede `CH` hakkı olanlar görür (okuyucular yalnız ana sürümleri; `ZC_DH_DocVersion` DCL'i yeni `ZI_DH_DocEditor` görünümüyle). Kilitli belgeye yeni sürüm/indeks değişikliği 129 ile reddedilir.
- **Ruling 8 — Değişiklik izleme:** Yalnız DOCX. `ZCL_DH_DOCX` `word/document.xml`'deki `w:ins` / `w:del` öğelerini okur (kimlik `w:id`, `w:author`, `w:date`, metin, paragraf sırası), kabul/ret uygular: ekleme kabul → sarmalayıcı kalkar; ekleme ret → öğe silinir; silme kabul → öğe silinir; silme ret → sarmalayıcı kalkar ve `w:delText` → `w:t`. Biçim değişiklikleri (`w:rPrChange`, `w:pPrChange`) kabulde silinir, retten etkilenmez (M4'te listelenmez). Kabul/ret yeni ara sürüm yazar; açık OnlyOffice oturumu varsa 128. XLSX/PPTX'te liste boş, sayaç 0.
- **Ruling 9 — Karşılaştır:** OnlyOffice belge karşılaştırma özelliği ücretsiz sürümde yok. Karşılaştırma iki sürümün paragraf metinleri (kabul edilmiş görünüm: eklemeler var, silmeler yok) üzerinden istemcide sözcük düzeyinde (`zdh.lib.textDiff`, LCS) yapılır ve iletişim kutusunda eklenen yeşil altı çizili, silinen kırmızı üstü çizili gösterilir. Yanlışsa: biçim farkları görünmez.
- **Ruling 10 — İnceleme turu ve nihai sürüm:** Prototipteki “Turu tamamla” inceleme görevinin `A` kararıdır (M2 `decide`). Geçit koşullarında yeni özel alan `PENDING_CHANGES` (güncel sürümdeki bekleyen değişiklik sayısı; yalnız kenar koşulunda geçiyorsa hesaplanır). Açık düzenleyici oturumu varken tur tamamlanamaz (128): ekran önce editörü kapatır, oturum `O`'dan çıkana dek (en çok 30 s) bekler. `final` adımı: bekleyen değişiklik varsa örnek hata iletisiyle durur (132); yoksa `ZDH_FINAL_REQ`'e satır yazar ve bekler; iş `ZDH_FINAL_JOB` (5 dakikada bir) DOCX'i OnlyOffice dönüştürme servisiyle (`ConvertService.ashx`, JWT, `outputtype pdf`, `pdf.pdfa true`) PDF'e çevirir, `v1.0` kilitli sürüm olarak yazar, belgeyi kilitler (`ZDH_DOC.FINAL_LOCK`), motoru `resume` ile sürdürür. OnlyOffice tanımlı değilse son dosya kopyalanıp kilitlenir (PDF/A yok, denetime `FINAL_NOCONV`). “Ara sürüm kaydet” açık oturumda OnlyOffice komut servisine `forcesave` gönderir (geri çağırma 6 → ara sürüm). “Word'de aç” = teslim al + indir (M3 teslim et ile geri yüklenir). Zeyilname (değişiklik için yeni akış) M4'te yok: kilitli belgede 129 iletisi bunu söyler.
- **Ruling 11 — Ekranlar:** Belge inceleme `zdh.main` rotası `review:?query:` (`?d=<DocId>&t=<TaskId>`); menüdeki “Belge inceleme” bu rotaya bağlanır; `d` yoksa “İnceleme bekleyen görevlerim” listesi (inceleme türündeki açık görevler) gösterilir. Görevlerim'deki “İncelemeyi aç” `review?d=…&t=…` açar. Gezgin belge sayfası: başlık eylemleri “Tarayıcıda düzenle” (DOCX/XLSX/PPTX ve CH; tam ekran iletişim kutusunda `OfficeEditor`) ve “İşaretle” (PDF/görsel; önizlemede araç çubuğu açılır); Sürümler bölümünde “Değişiklikleri incele” ve satırda “Karşılaştır” → inceleme ekranı. İnceleme ekranındaki adım çubuğu örneğin grafiğindeki adımları sırayla (başlangıç ve bitiş hariç) gösterir; geçmiş adımlar ✓, güncel numaralı.

## Review Focus

1. **Sahte ya da imzasız OnlyOffice geri çağırması:** imzası yanlış, `alg=none`, süresi dolmuş JWT ya da başka sunucuya işaret eden `url` ile gelen geri çağırma yeni sürüm yazmaz, `{"error":1}` döner ve denetime yazılır. → Task 5 `callback_bad_signature_rejected`, `callback_alg_none_rejected`, `callback_foreign_url_rejected`.
2. **İndirme jetonunun yeniden kullanılması:** ikinci `GET /file` ve süresi geçmiş oturumun jetonu 410 alır. → Task 5 `file_token_single_use`, `file_token_expired`.
3. **Oran dışı ya da bozuk işaret geometrisi:** 0–1 dışı, eksik alan, 500'den fazla nokta, bozuk JSON, sayfa 0 → 130; başkasının işaretini silme 131. → Task 2 `geom_out_of_range_130`, `draw_too_many_points_130`, `bad_json_130`, `delete_other_131`.
4. **Bozuk ya da izleme içermeyen DOCX:** zip olmayan içerik, `document.xml`'i olmayan zip ve değişiklik içermeyen DOCX hata vermeden boş liste/0 döner; bilinmeyen değişiklik kimliği 133. → Task 4 `not_a_zip_empty`, `no_revisions_zero`, `unknown_id_133`.
5. **Düzenleme sürerken kilitli işlemler:** açık OnlyOffice oturumu varken değişiklik kabulü ve tur tamamlama 128; nihai sürümden sonra yeni sürüm 129. → Task 4 `decide_while_editing_128`, Task 6 `complete_round_while_editing_128`, `locked_after_final_129`.

---

## Dosya yapısı

```
tools/spec/t19_collab.py                    (değişir) ZDH_MARKUP, ZDH_OO_SESS, ZDH_SECRET, ZDH_FINAL_REQ
tools/spec/t10_doc.py                       (değişir) ZDH_DOC_VER etiket alanları, ZDH_DOC.FINAL_LOCK
tools/spec/t02_common.py                    (değişir) iletiler 125–135
abap/src/collab/
  zcl_dh_markup, zcl_dh_jwt, zcl_dh_docx, zcl_dh_oo, zcl_dh_final (+tests)     kurallar
  zif_dh_secret, zcl_dh_secret, zdh_oo_secret (rapor)                         anahtar
  zcl_dh_oo_http                                                             ICF
  zr/zc_dh_markup, zr/zc_dh_docwork, zc_dh_docchange, zc_dh_doctext,
  zc_dh_collabversion, za_dh_ooconfig, za_dh_decidechanges                    servis parçaları
  zdh_final_job (rapor)                                                       iş
abap/src/doc/zi_dh_doceditor.ddls.asddls    CH hakkı olanlar (ara sürüm görünürlüğü)
abap/src/doc/zc_dh_docversion.dcls          (değişir)
abap/src/doc/zbp_r_dh_document…            (değişir) etiket, kilit (129)
abap/src/wf/zcl_dh_wf_engine, zcl_dh_wf_cond (değişir) final, resume, PENDING_CHANGES
ui/scripts/copy-thirdparty.mjs              (değişir) pdf-lib
ui/zdh.lib/src/zdh/lib/ MarkupLayer.js, markupGeom.js, markupPdf.js, OfficeEditor.js, textDiff.js; DocPreview.js (değişir)
ui/scripts/collab-mock.mjs                  (değişir) Markup, DocWork, DocChange, DocText, CollabVersion
ui/zdh.explorer/webapp/ext/…                 İşaretle, Tarayıcıda düzenle, Sürümler düğmeleri
ui/zdh.main/webapp/screens/review/          Belge inceleme
ui/zdh.main/webapp/test/fakeOnlyOffice/api.js  sahte DocsAPI (testler ve yerel çalışma)
```

---

### Task 1: Veri modeli, iletiler, yapılandırma

**Files:** `tools/spec/t19_collab.py`, `tools/spec/t10_doc.py`, `tools/spec/t02_common.py`; üretilen XML.

**Interfaces — Produces:**
- Tablolar Ruling 1, 3, 4, 7 alanlarıyla; `ZDH_FINAL_REQ` (INST_ID anahtar; DOC_ID; STEP_ID; REQ_AT; STATUS CHAR1 `W` bekliyor / `D` bitti / `X` hata; MSG CHAR255); `ZDH_DOC`: `FINAL_LOCK` (abap_bool).
- İletiler: 125 “Bu dosya türü tarayıcıda düzenlenemez”, 126 “OnlyOffice adresi tanımlı değil (OO_URL)”, 127 “OnlyOffice gizli anahtarı tanımlı değil”, 128 “Belge şu an tarayıcıda düzenleniyor”, 129 “Nihai sürüm kilitli; değişiklik için yeni akış (zeyilname) gerekir”, 130 “İşaret geçersiz: &1”, 131 “Yalnız işareti ekleyen ya da yönetici silebilir”, 132 “Açık değişiklik var: &1”, 133 “Değişiklik bulunamadı: &1”, 134 “Bu dosyada değişiklik izleme yok”, 135 “İşaret sınırı: sayfa başına &1”.
- `ZDH_CONFIG` anahtarları (kurulumda girilir): `OO_URL` (tarayıcı ve SAP'nin gördüğü Document Server adresi), `OO_SAP_URL` (Document Server'ın gördüğü `…/sap/bc/zdh_oo`), `OO_SESSION_HOURS` (8).

- [ ] **Step 1:** Tanımları yaz. Run: `python3 tools/abapgit_gen.py && npm run -s lint:abap` · Expected: 0 sorun.
- [ ] **Step 2:** Commit `collab: işaret, OnlyOffice ve nihai sürüm tabloları`.

### Task 2: İşaret kuralları ve servis — `ZCL_DH_MARKUP`, `ZR_DH_Markup`

**Interfaces — Produces:** `zcl_dh_markup=>validate( is_mark TYPE zdh_markup ) RAISING zcx_dh` (130 alan adıyla; 135 sayfa sınırı); `=>can_delete( is_mark, iv_user, iv_admin ) RETURNING abap_bool`. `ZR_DH_Markup`/`ZC_DH_Markup` (yönetilen; create/update/delete; DCL `_Document._Visible`; create'te `can_read` yoksa 040; update/delete'te `can_delete` yoksa 131). Alanlar: MarkId, DocId, VerNo, Page, Kind, Geom, Color, Text, Stamp, CreatedBy, CreatedByName, CreatedAt.

- [ ] **Step 1: Test** (`zcl_dh_markup`, `zbp_r_dh_markup`): `highlight_ok`, `geom_out_of_range_130`, `draw_too_many_points_130`, `bad_json_130`, `page_zero_130`, `bad_color_130`, `page_limit_135`, `invisible_doc_create_040`, `delete_other_131`, `admin_deletes_other`, `owner_updates_text`.
- [ ] **Step 2:** Run `npm run -s lint:abap` · Expected: bilinmeyen sınıf (RED).
- [ ] **Step 3:** Sınıfı, CDS'i, davranışı yaz; `ZUI_DH_COLLAB`'a `Markup` ekle.
- [ ] **Step 4:** Run `npm run -s lint:abap` · Expected: 0. Commit `collab: belge işaretleri`.

### Task 3: Sürüm etiketi ve kilit — belge BO, `ZI_DH_DocEditor`

**Interfaces — Produces:** `zcl_dh_version=>next_label( iv_doc TYPE zdh_uuid ) RETURNING VALUE(rs) TYPE ty_label` (`label`, `interim`) — Ruling 7; `uploadNewVersion`, OnlyOffice kaydı ve `decideChanges` bunu kullanır; belge yazma denetimi `FINAL_LOCK` → 129; `ZC_DH_DocVersion` (+ `VerLabel`, `IsInterim`, `IsLocked`, `Note`) DCL'i: `IsInterim = ''` ya da `_Document._Editor.Uname = aspect user`.

- [ ] **Step 1: Test:** `major_when_no_final_flow` (`v3.0` ← `v2.0`), `first_interim_v0_1`, `interim_increments` (`v0.5` ← `v0.4`), `legacy_rows_without_label` (etiket boş eski sürüm 2 → sonraki `v3.0`), `locked_upload_129`, `locked_index_129`.
- [ ] **Step 2–4:** RED → yaz → 0. Commit `doc: sürüm etiketi ve nihai kilit`.

### Task 4: DOCX değişiklikleri — `ZCL_DH_DOCX`, `DocChange`, `DocText`, `decideChanges`

**Interfaces — Produces:**
- `zcl_dh_docx=>revisions( iv_file TYPE xstring ) RETURNING tt_rev` (`id string, kind char1 I/D, author string, date timestampl, text string, para i`); `=>decide( iv_file, it_ids TYPE string_table, iv_accept TYPE abap_bool ) RETURNING xstring` (boş tablo = tümü; bilinmeyen kimlik 133); `=>paragraphs( iv_file ) RETURNING string_table` (kabul edilmiş görünüm); `=>count( iv_file ) RETURNING i`.
- `ZC_DH_DocChange` (özel varlık; DocId, VerNo, ChangeId, Kind, Author, ChangedAt, Text, Para; `VerNo` verilmezse güncel sürüm), `ZC_DH_DocText` (DocId, VerNo, ParaNo, Text), `ZC_DH_CollabVersion` (sürüm listesi, `ZC_DH_DocVersion` DCL'iyle aynı kural).
- `ZR_DH_DocWork` (zdh_doc üstünde, anahtar DocId; alanlar CurVer, VerLabel, CheckedOutBy, FinalLocked, EditSession (açık oturum var mı), FileKind `DOCX XLSX PPTX PDF IMAGE OTHER`); eylem `decideChanges` parametre `ZA_DH_DecideChanges { Ids: string (virgüllü; boş = tümü), Accept: bool, Note: string }` sonuç `$self`: belgede CH (yoksa 040), DOCX değilse 134, açık oturum 128, kilitli 129; yeni ara sürüm yazar (`zcl_dh_version=>next_label`, Task 3; NOTE “<n> değişiklik kabul edildi/reddedildi”).

- [ ] **Step 1: Test** (`zcl_dh_docx`, sabit XML parçaları ve küçük bir DOCX `cl_abap_zip` ile testte kurulur): `lists_ins_and_del_in_order` (prototipteki c1–c6 metinleriyle: “30 (otuz)” silme, “45 (kırk beş)” ekleme…), `accept_insert_unwraps`, `reject_insert_removes`, `accept_delete_removes`, `reject_delete_restores_text` (`w:delText` → `w:t`), `accept_all_clears_tracks`, `unknown_id_133`, `not_a_zip_empty`, `no_revisions_zero`, `paragraphs_accepted_view`; BO: `decide_while_editing_128`, `decide_writes_interim_version` (etiket `v0.5` önceki `v0.4` iken), `decide_xlsx_134`.
- [ ] **Step 2–4:** RED → yaz → 0. Commit `collab: DOCX değişiklik izleme, kabul ve ret`.

### Task 5: OnlyOffice çekirdeği — `ZCL_DH_JWT`, `ZCL_DH_SECRET`, `ZCL_DH_OO`, `ZCL_DH_OO_HTTP`

**Interfaces — Produces:**
- `zcl_dh_jwt=>sign( iv_payload TYPE string, iv_key TYPE xstring ) RETURNING string`; `=>verify( iv_token TYPE string, iv_key TYPE xstring, iv_now TYPE timestampl ) RETURNING VALUE(rv_payload) TYPE string RAISING zcx_dh` (alg HS256 dışı, imza, `exp`; sabit süreli karşılaştırma).
- `zif_dh_secret~get( iv_key TYPE zdh_secret-secret_key ) RETURNING xstring RAISING zcx_dh` (127); `zcl_dh_secret` (SSF), `zcl_dh_oo=>set_secret_double( io )`.
- `zcl_dh_oo=>open( iv_doc TYPE zdh_uuid, iv_mode TYPE char1, iv_user TYPE syuname, iv_now TYPE timestampl ) RETURNING ty_open` (`config string` imzalı JSON — `document {fileType, key, title, url, permissions}`, `documentType word|cell|slide`, `editorConfig {mode, lang, user, callbackUrl, customization}`, `token`; `api_url string`); kurallar 125, 126, 127, 040/CH, 098/097 (Ruling 4), 129.
- `=>file( iv_token, iv_now ) RETURNING ty_file` (410 durumu `found=false, gone=true`); `=>callback( iv_body TYPE string, iv_auth TYPE string, iv_now ) RETURNING string` (`{"error":0}`/`1`; durumlar Ruling 6; indirme `zif_dh_oo_fetch~get( iv_url ) RETURNING xstring` arayüzüyle, testte dublör); `=>force_save( iv_doc )` (komut servisi); `=>convert_pdf( iv_file, iv_ext ) RETURNING xstring` (Task 6 kullanır).
- `zcl_dh_oo_http` (ICF; yönlendirme saf `route( iv_method, iv_path, iv_query, iv_body, iv_auth )`).
- `ZR_DH_DocWork` eylemleri `editOnline( Mode )` sonuç `ZA_DH_OoConfig { Config, ApiUrl, SessionId }`, `forceSave`, `logMarkedPdf( VerNo )`.

- [ ] **Step 1: Test:** JWT jwt.io örneği (başlık `{"alg":"HS256","typ":"JWT"}`, yük `{"sub":"1234567890","name":"John Doe","iat":1516239022}`, anahtar `your-256-bit-secret` → imza `SflKxwRJSMeKKF2QT4fwpMeJf36POk6yJV_adQssw5c`), `verify_wrong_signature`, `verify_alg_none`, `verify_expired`; `open_docx_track_config` (permissions.review true, trackChanges true, callbackUrl `OO_SAP_URL/callback`), `open_pdf_125`, `open_no_url_126`, `open_no_secret_127`, `open_view_needs_rd_only`, `second_editor_shares_key`, `other_without_session_098`, `open_locked_129`; `file_token_single_use`, `file_token_expired`; `callback_save_new_version_releases_lock`, `callback_forcesave_keeps_lock`, `callback_nochange_closes`, `callback_error_audited`, `callback_bad_signature_rejected`, `callback_alg_none_rejected`, `callback_foreign_url_rejected`.
- [ ] **Step 2–4:** RED → yaz → 0. Commit `collab: OnlyOffice oturumu, JWT, dosya ve geri çağırma`.

### Task 6: Akış: inceleme turu, `PENDING_CHANGES`, nihai sürüm — `ZCL_DH_FINAL`, `ZDH_FINAL_JOB`

**Interfaces — Consumes:** `zcl_dh_docx=>count`, `zcl_dh_oo=>convert_pdf`, `zcl_dh_version`. **Produces:** `zcl_dh_wf_cond` özel alan `PENDING_CHANGES` (`ty_ctx-pending_changes TYPE i`); motor `final` adımı (Ruling 10), `zcl_dh_wf_engine=>resume( iv_inst TYPE zdh_uuid )`; inceleme görevinin `A` kararında açık OnlyOffice oturumu varsa 128; `zcl_dh_final=>run( iv_now )` (bekleyen istekleri işler; `P_TEST` raporda); `ZDH_FINAL_JOB` raporu.

- [ ] **Step 1: Test:** `gateway_pending_changes_returns` (WF02 s4: bekleyen 1 → s2'ye yeni tur, tur no +1), `gateway_no_pending_goes_approval`, `complete_round_while_editing_128`, `final_with_pending_fails_132`, `final_waits_then_resume_ends` (iş sonrası örnek tamamlanır, `v1.0` kilitli, `FINAL_LOCK`), `final_without_oo_copies_and_audits`, `locked_after_final_129`.
- [ ] **Step 2–4:** RED → yaz → 0. Commit `wf: inceleme turu ve nihai sürüm`.

### Task 7: Sahte servisler

**Files:** `ui/scripts/collab-mock.mjs` (Markup — D1 PDF'inde 3 işaret: sarı vurgu, not “KDV tutarı kontrol edilsin”, GÖRÜLDÜ damgası; DocWork; DocChange — prototipteki c1–c6 (yazarlar Zeynep Koç, Murat Aydın, Buxoro Invest (dış), turlar “Hukuk turu 2”/“Karşı taraf”, notlar); DocText v0.3/v0.4 paragrafları (Madde 1, 4, 7, 11, 12); CollabVersion VERS (v0.1–v0.4, durum metinleri); `editOnline` → `ApiUrl` `test/fakeOnlyOffice/api.js`; `decideChanges` listeyi günceller); `ui/zdh.main/webapp/test/fakeOnlyOffice/api.js` (`window.DocsAPI.DocEditor(id, config)` kapta “OnlyOffice · <title> · <mode>” yazar, `destroyEditor`); gezgin için aynı dosya `ui5.yaml` yoluyla; wf sahtesine WF02 ve `SZL-2026-0219` belgesiyle “Hukuk turu 2” inceleme görevi.

- [ ] **Step 1:** Run `cd ui && node scripts/collab-mock.mjs && npm test` · Expected: mevcut testler yeşil. Commit `mock: işaret, OnlyOffice ve inceleme sahte verisi`.

### Task 8: `zdh.lib`: işaret katmanı ve işaretli PDF

**Interfaces — Produces:**
- `markupGeom`: `toRatio(oPt, oBox) → {x,y}`, `fromRatio(oPt, oBox) → {x,y}` (piksel), `rect(oA, oB) → {x,y,w,h}` (negatif sürüklemeyi düzeltir, 0–1'e kırpar), `simplify(aPts, fTol) → aPts` (Ramer–Douglas–Peucker, en çok 500 nokta), `stampText(sCode, sDate, sName, fnText) → string`.
- `MarkupLayer` (Control; özellikler `marks` (dizi), `tool` `select|highlight|note|draw|stamp|none`, `color`, `stamp`, `page`, `editable`; olaylar `create {mark}`, `remove {markId}`, `select {markId}`); DocPreview'a `pageRendered {page, width, height}` olayı ve kap (katman sayfanın üstüne oturur).
- `markupPdf.build({bytes, kind 'pdf'|'image'|'tiff', marks, pageSize?, fnText}) → Promise<Uint8Array>`; pdf-lib `thirdparty/pdflib/pdf-lib.min.js` (`copy-thirdparty.mjs`, `VERSIONS.json`).

- [ ] **Step 1: Test** (QUnit): `markupGeom` dönüşümleri (yakınlaştırma 1.25 ve 2'de aynı oran), `rect` ters sürükleme ve kırpma, `simplify` 1000 nokta → ≤ 500, `stampText` dört dilde; `MarkupLayer` dört aracın her biri `create` olayını doğru `Kind`/`Geom` ile atar, `editable=false` iken araç çubuğu yok; `markupPdf` 1 sayfalık test PDF'ine vurgu çizer (çıktı pdf-lib ile yeniden açılır, sayfa sayısı 1, içerik akışı vurgu rengini içerir), PNG kaynaktan 1 sayfalık PDF üretir.
- [ ] **Step 2:** Run `cd ui/zdh.lib && npx karma start karma.conf.js --single-run` · Expected: yeni testler FAIL.
- [ ] **Step 3:** Yaz; `npm run thirdparty` ile pdf-lib'i kopyala.
- [ ] **Step 4:** Run aynı komut + `cd ui && npm run -s lint` · Expected: PASS, “No findings”. Commit `lib: işaret katmanı ve işaretli PDF`.

### Task 9: `zdh.lib`: `OfficeEditor` ve `textDiff`

**Interfaces — Produces:** `OfficeEditor` (Control; `apiUrl`, `config` (nesne); `open()` → Promise (betik bir kez yüklenir, `DocsAPI` yoksa hata olayı), `close()` → `destroyEditor`; olaylar `ready`, `error {message}`, `requestClose`); `textDiff.words(sA, sB) → [{t:'=',s}|{t:'+',s}|{t:'-',s}]`, `textDiff.paragraphs(aA, aB) → [{para, parts}]`.

- [ ] **Step 1: Test:** sahte `DocsAPI` ile `open` yapılandırmayı aynen geçirir, iki kez `open` betiği bir kez yükler, betik 404 → `error`; `close` `destroyEditor`'ı çağırır; `textDiff.words("30 (otuz) gün", "45 (kırk beş) gün")` → `-30 (otuz) +45 (kırk beş) =gün`, boş girdiler.
- [ ] **Step 2–4:** RED → yaz → PASS. Commit `lib: OfficeEditor ve metin karşılaştırma`.

### Task 10: Gezgin belge sayfası — İşaretle, Tarayıcıda düzenle, Sürümler

**Files:** `ui/zdh.explorer/webapp/ext/controller/DocMarkup.js`, `DocOffice.js`, `DocActions.js`, `ObjectPageExt.controller.js`, `fragment/Preview.fragment.xml` (+ katman, araç çubuğu: Seç, Vurgula, Not, Çiz, Damga; renk; “İşaretleri göster”; “İşaretli PDF indir”), `manifest.json` (başlık eylemleri `editOnline`, `markup`; Sürümler bölümünde “Değişiklikleri incele”, satırda “Karşılaştır”, `VerLabel` sütunu), i18n.

- [ ] **Step 1: Test** (QUnit `DocMarkup` model yardımcıları: işaret → OData yükü, sahip olmayan işarette sil düğmesi kapalı; OPA): D1'de “İşaretle” → araç çubuğu ve 3 işaret; vurgu çizilir → işaret sayısı 4; “İşaretli PDF indir” `logMarkedPdf` çağırır; DOCX belgede “Tarayıcıda düzenle” → sahte editör “OnlyOffice · … · T”; PDF belgede düğme görünmez; “Değişiklikleri incele” `#DocHub-manage&/review?d=…` adresine gider.
- [ ] **Step 2–4:** RED → yaz → PASS (gezgin karma), lint “No findings”. Commit `zdh.explorer: işaretleme ve tarayıcıda düzenleme`.

### Task 11: `zdh.main` “Belge inceleme” ekranı

**Files:** `ui/zdh.main/webapp/screens/review/Review.view.xml`, `Review.controller.js`, `ReviewModel.js`; `manifest.json` (rota `review:?query:`, hedef), `model/Menu.js` (`route: "review"`), Görevlerim `onOpenReview` (`review?d=&t=`), i18n (`main-i18n-keys.mjs`).

**Interfaces — Produces:** `ReviewModel.steps(oGraph, aLog, sCurrent) → [{label, state 'done'|'current'|'todo', no}]` (start/end hariç); `ReviewModel.changes(aRows, mUsers) → [{id, kindText, author, color, text, meta, pending}]` (yazar rengi sırası `#5D36FF`, `#00A3A3`, `#E9730C`, sonra döngü); `ReviewModel.versions(aRows, fnText) → [{label, author, note, at, stateText, state}]` (Taslak / Ara sürüm / Düzenleniyor (açık oturum) / Nihai; ilk sürüm Taslak); `ReviewModel.finalRules(fnText)` (prototipteki beş madde).

- [ ] **Step 1: Test** (QUnit + OPA): adım çubuğu WF02 için 6 adım (Hukuk incelemesi, Karşı taraf görüşü, Açık değişiklik var mı?, Hukuk müdürü + finans onayı, E-imza, Nihai sürüm) ve güncel “Hukuk incelemesi”; değişiklik listesi 6 satır, chip “Bekleyen değişiklik: 6”; “Kabul et” → satır “Kabul edildi”, sayaç 5; “Tümünü kabul et” → toast “Tüm değişiklikler kabul edildi”; “Karşılaştır” v0.3 ↔ v0.4 iletişim kutusunda “45 (kırk beş)” eklenmiş görünür; “Turu tamamla” açık değişiklik varken toast “Açık değişiklik var: akış yeni inceleme turuna döner”; `d` olmadan liste ekranı; menüden açılır.
- [ ] **Step 2–4:** RED → yaz → PASS (main karma), lint. Commit `zdh.main: belge inceleme ekranı`.

### Task 12: Belgeler, son doğrulama, gönderim

**Files:** `docs/kurulum.md` (§13 M4: etkinleştirme ve ABAP Unit; `ZUI_DH_COLLAB_O4` yeniden yayın; OnlyOffice Document Server kurulumu notu (kurucu), `local.json` JWT ayarı (`services.CoAuthoring.token.enable.browser/request.inbox/request.outbox = true`, anahtarı yalnız orada ve `ZDH_OO_SECRET` raporunda girin); STRUST/SSFA `ZDHOO`; SM59 `ZDH_ONLYOFFICE` (G türü, Document Server, SSL); SICF `/sap/bc/zdh_oo` (anonim sistem kullanıcısı, yalnız HTTPS, yalnız Document Server ağından); `ZDH_CONFIG` `OO_URL`, `OO_SAP_URL`, `OO_SESSION_HOURS`; SM36 `ZDH_FINAL_JOB` 5 dakikada bir; kontrol adımları), `docs/kararlar.md` (M4 kararları).

- [ ] **Step 1:** Run: `npm run -s lint:abap && cd ui && npm run -s lint && npm test` · Expected: 0 sorun; tüm çalışma alanları PASS.
- [ ] **Step 2:** Ekran görüntüleri: inceleme ekranı, belge sayfasında işaretleme, sahte editör ↔ prototip `#review`, `#doc-4756`; farklar `kararlar.md`'ye.
- [ ] **Step 3:** Commit + push `docs: M4 kurulum ve kararlar`.
- [ ] **Kontrol noktası (kullanıcı, sistemde — tüm aşamalar bitince toplu):** OnlyOffice kur, anahtarı iki yere gir; SICF/SM59/SSFA; bir DOCX'i tarayıcıda aç, değişiklik yap, kapat → yeni sürüm; WF02 benzeri akışta tur tamamla ve nihai sürüm; bir PDF'i işaretle ve işaretli PDF indir.
