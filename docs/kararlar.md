# DocHub Aşama 1 — uygulama sırasında verilen kararlar

Plan yürütme defterinden (ledger) aynen aktarıldı. Her satır: karar — gerekçe — yanlışsa maliyeti.

## Kararlar (Ruling)

- T2→T6: T6 uses domain ZDH_ACTION_LOG not listed in T2. Ruling: define ZDH_ACTION_LOG in T6 with its table — local to that table — none if wrong.
- Task 1: Ruling: abapGit FOLDER_LOGIC=PREFIX (plan) with subfolders core/doc/admin → ZDOCHUB_CORE/DOC/ADMIN; abaplint xml_bom off and root package name ignored (abaplint cannot know root name) — cost if wrong: package naming check weaker at root only
- Task 1: Ruling: style-only abaplint rules disabled; correctness rules (syntax, check_syntax, parser, unknown objects within Z namespace) kept at Error; audit insert-only check implemented as scripts/check-audit-insert-only.mjs instead of abaplint forbidden_identifier — cost: style inconsistencies not flagged
- Task 2: Ruling: ZCX_DH API = zcx_dh=>create( iv_msgno iv_v1..iv_v4 ) RETURNING ref (raise via RAISE EXCEPTION zcx_dh=>create( ... )) instead of textid/attr1 literal in plan — attr names must point to IF_T100_DYN_MSG~MSGVn; cost if wrong: call sites rewrite. Messages 042/043 added now (plan T7/T16). tools/abapgit_gen.py + tools/spec/*.py generate abapGit XML (not in plan) — cost: generator bugs show at abapGit import (checkpoint A).
- Task 3: Ruling: ZCL_DH_LANGUAGE=>get_user_language got extra param iv_logon_lang (DEFAULT sy-langu) so tests can vary logon language — cost: none. get_instance returns a fresh instance (no cache) to keep tests isolated. More abaplint style rules disabled (only correctness/semantic kept).
- Task 5: Ruling: Content Server impl uses KPro HTTP FMs SCMS_HTTP_CREATE/GET/DELETE (CREATE_TABLE replaced in ATC round 3: it needs the COMPS table) (caller-generated UUID doc id, comp 'data') instead of SCMS_DOC_* named in plan; factory test hook named set_test_double/clear_test_doubles (plan: inject) — cost if wrong: FM parameter names must be verified at checkpoint/acceptance with a real Content Server. Test method names capped at 30 chars (ABAP limit) — plan names shortened where needed.
- Task 6: Ruling: test name log_inserts_row_with_user_and_ts is 32 chars (>30 limit) — renamed log_inserts_row, asserts uname/ts unchanged — none.
- Task 6: Ruling: insert-only rule enforced by scripts/check-audit-insert-only.mjs (in lint:abap) instead of abaplint forbidden_identifier — regex over source is the same check, verified RED on a planted UPDATE — none.
- Task 6: Ruling: log_id via cl_system_uuid, uuid error leaves id initial (logging must not abort the save) — a duplicate-key insert could dump in an extreme edge case.
- Task 7: Ruling: kind CHAR1 via new domain ZDH_ORG_KIND (S/U); ZDH_ORGT/ZDH_ROLET text = ZDH_TEXT; ZDH_ROLE_PERM key includes doctype+action — plan listed columns only — cost: none.
- Task 7: Ruling: parent pointing to a missing org ends the chain silently (no row for the dangling id) — admin UI validates parents — cost: orphan subtree visible only from its own root.
- Task 8: Ruling: column names FIELD/LENGTH/VALUE renamed FIELDNAME/FLEN/VAL_CODE (DDIC/SQL reserved-word risk); ZIF_DH_TYPES keeps field/value as in plan — cost: later tasks must use new column names.
- Task 8: Ruling: new domains ZDH_FTYPE (C/N/D), ZDH_VERSION_MODE (A/M), dtel ZDH_VLIST CHAR20, ZDH_VLIST_VALUE CHAR60 — none.
- Task 8: Ruling: number = ^-?digits([.,]digits)?$; date = YYYY-MM-DD and calendar-valid; values not defined for the doctype are ignored; extra test valid_values_ok added — cost: thousands separators rejected.
- Task 9: Ruling: role principal = ZDH_ROLE-CODE (CHAR20, joinable in DCL), user principal = uname — cost: renaming a role code orphans its ACL rows until rules are re-saved.
- Task 9: Ruling: ZDH_FOLDER_EFF stores both blocked=X and blocked='' rows for every determined principal (allow rows needed so a user/role allow overrides); ACL key includes effect so D and A may coexist; across different roles an explicit allow wins (brief) — cost: a role allow can lift another role's deny.
- Task 9: Ruling: test names shortened to 30 chars (allow_on_child_overrides_deny, deny_and_allow_same_folder, no_inherit_stops_at_folder); extra test no_rules_not_blocked — none.
- Task 10: Ruling: columns renamed SIZE→FILE_SIZE (ZDH_DOC_VER), FIELD→FIELDNAME (ZDH_INDEX) per T8 reserved-word ruling; new domain ZDH_DOC_STATUS (A/T); secondary indexes on doctype/org/sha256/bo key — cost: none.
- Task 10: Ruling: io_visibility not bound → every hit invisible (fail closed); key check skipped when any ZDH_DUPKEY field is missing/empty in input; a doc hit by both H and K appears twice (one per kind) — cost: UI may show two lines for one doc.
- Task 10: Ruling: test names shortened (same_hash_visible_gives_title, same_hash_hidden_no_title, no_dupkey_skips_key_check) for the 30-char limit — none.
- Task 11: Ruling: folder-block logic in CDS needs 3 helper views (ZI_DH_FolderUserRule union → ZI_DH_FolderUserAgg group by → ZI_DH_FolderBlocked) mirroring ZCL_DH_FOLDER_ACL_CALC=>is_blocked; ZI_DH_DocVisible = union of (no folder) and (≥1 unblocked folder) — CDS has no NOT EXISTS — cost: CDS activation errors surface at checkpoint A only (abaplint parses CDS, cannot activate).
- Task 11: Ruling: ZI_DH_UserScope aggregates conf_level with max() over (uname, doctype, action, org); join ON uses OR for '*' doctype — cost: if 7.57 rejects OR in ON, split into union branches.
- Task 11: Ruling: ZCL_DH_AUTH=>get( iv_uname DEFAULT sy-uname ) returns a new instance (testable per user); can_read aliased to ZIF_DH_VISIBILITY; ZDH_APP SUSO xml hand-generated with object class AAAB — cost: if abapGit SUSO import fails, create ZDH_APP in SU21 (ACTVT 02/16).
- Task 11: Ruling: test names shortened (incl_sub_sees_child_unit, no_incl_sub_misses_child, blocked_plus_open_visible, only_blocked_folder_hidden); added ltcl_action (can/check 040) with OSQL double on ZI_DH_USERSCOPE — none.
- Ruling: - Checkpoint A: deferred — user away; continuing T12+, will fix reds when results arrive (plan asks fixes before T12; cost: later tasks may need rework if CDS/RAP activation fails).
- Task 12: Ruling: ZI_DH_UserLang selects from T000 (single-row source) left-joined to ZDH_USER_PREF on $session.user; text views cross join it — CDS has no dual table — cost: if CROSS JOIN / session var in ON is rejected at activation, switch to association with $session.user filter.
- Task 12: Ruling: CDS tests live in carrier class ZCL_DH_TEXT_CDS_TEST (doc); CDS behaviour cannot run locally so RED/GREEN for CDS tests is only observable at checkpoint B — cost: CDS defects found later.
- Task 12: Ruling: text fallbacks use technical code (doctype, fieldname, folder/org/role code, val_code), not UUIDs — none.
- Task 13: Ruling: Version entity uses entity-level 'with unmanaged save' (+ internal update): save_modified calls storage->create and INSERTs ZDH_DOC_VER itself — guarantees storage_id/content are written in the same save, independent of managed/additional save ordering — cost: if 7.57 rejects mixed per-entity save modes, move to BO-level unmanaged save for versions via additional save + UPDATE.
- Task 13: Ruling: storage failure in save phase does not dump/lose data: content stays in ZDH_DOC_VER, storage_id empty, audit 'STORE_PEND' (Task 14 read path must fall back to DB content) — spec says content emptied after save — cost: a CS outage leaves content in DB until reprocessed.
- Task 13: Ruling: tests use cl_osql_test_environment (tables + ZI_DH_USERSCOPE/ZI_DH_DOCVISIBLE doubles) with real EML + COMMIT ENTITIES, not cl_botd_txbufdbl_bo_test_env (that doubles a BO for its consumers, it cannot test the BO's own behaviour); storage via ZCL_DH_STORAGE_FACTORY=>set_test_double (T5 name for 'inject') — none.
- Task 13: Ruling: abaplint cannot show RED for RAP handlers (missing handlers are not a lint error); handler tests are observable only on the system at checkpoint B — cost: defects found later.
- Task 13: Ruling: create permission: global auth requires any UP scope (else 040 in reported), exact unit/type UP check in validation validateAuth (040) — RAP global auth has no instance data at create — none.
- Task 13: Ruling: DCL uses '_Visible.Uname = aspect user' not '?=' (brief): ?= would grant access when no visibility row exists — fail-closed — none. Children projections get DCL via _Document._Visible.
- Task 13: Ruling: no draft for Document in phase 1 (upload is a single deep create with LOB; draft+LOB adds complexity) — cost: object page edits are direct (no draft) in Fiori Elements.
- Task 13: Ruling: ConfLevel '0' (initial) is replaced by doctype default (cannot distinguish explicit 0) — cost: user cannot force level 0 on a type whose default is higher.
- Task 13: Ruling: IndexValue validation only for docs already in DB (new docs validated at document level) to avoid duplicate messages; index deletes are not validated — cost: deleting a required index on an existing doc is not blocked.
- Task 13: Ruling: ZR_DH_DocIndex joins ZDH_DOC to expose Doctype (readonly) for the field-text association; test names shortened to ≤30 chars; abapGit BDEF/DDLX xml headers are best-effort (LCL_OBJECT_BDEF/DDLX) — cost: if import rejects, create BDEF/DDLX in ADT and paste sources.
- Task 14: Ruling: download flag is a third key 'Download' of ZC_DH_VersionContent (VersionContent(DocId,VerNo,Download=true)/Content) instead of an HTTP header — a RAP query provider cannot read request headers — cost: UI builds two URLs.
- Task 14: Ruling: registerView implemented as read of custom entity ZC_DH_DocView (query logs VIEW) instead of a BDEF action — DB inserts in a RAP action handler (interaction phase) are illegal in strict mode and a no-change action may never reach the saver — cost: if the system rolls back DB writes of GET requests, switch log_access to a secondary DB connection with COMMIT CONNECTION.
- Task 14: Ruling: core logic as static read_content/register_view (testable without query request doubles); extra tests kvkk_download_logs_down, pending_content_read_from_db, register_view_non_kvkk_no_log; test names ≤30 chars — none.
- Task 15: Ruling: ZCL_DH_SEARCH is instance-based (constructor(request) → build/find/count/facets) and the dynamic WHERE contains only fixed SQL fragments with host variables (@attributes); user values never enter SQL text (stronger than cl_abap_dyn_prg=>quote in brief); index filters resolved by static SELECTs with range tables (EQ/CP/BT/GE/LE by field type) and intersected — cost: very large doc-id range (IN @mt_doc_range) for broad filters.
- Task 15: Ruling: title search uses upper( d~title ) LIKE with both plain and Turkish-normalized patterns (no normalized title column) — cost: if 7.57 rejects SQL expression left of LIKE, add ZDH_DOC-TITLE_S filled by determination.
- Task 15: Ruling: custom entities carry filter-only fields (FolderId, Status, DocType) and IndexFilter as entity parameter (abap.sstring(1333)); index facet ValueText = normalized value (no value-list text lookup yet); extra tests parse_index_filter_json, injection via search text and unknown operator — cost: facet labels uppercase.
- Task 16: Ruling: admin BOs (DocType, Cabinet, Org, Role, UserRole, VList, Repo, Config, UserPref) have no draft — they are configuration edited by a few admins; draft would double the object count — cost if wrong: admins lose unsaved-edit recovery, add draft in a later phase.
- Task 16: Ruling: Folder and Org BOs use unmanaged save and run zcl_dh_folder_acl_calc=>rebuild / zcl_dh_org_flatten=>rebuild after the DB write — guarantees rebuild sees committed rows — cost if wrong: rebuild cost per save on large trees (full rebuild).
- Task 16: Ruling: no SRVB in the repo; service binding ZUI_DH_MAIN_O4 (OData V4 UI) is created manually in ADT and documented in T23 — abapGit SRVB serialization across 7.57 is fragile — cost if wrong: one manual step per system.
- Task 16: Ruling: folder management (create/move/delete/ACL) is admin-only (global auth via zcl_dh_auth=>is_admin) — spec gives no folder-owner role — cost if wrong: business users must ask admins to create folders.
- Task 16: Ruling: UserRole save does not rebuild ZDH_FOLDER_EFF — eff rows are keyed by role code, user→role resolution happens at read time — cost if wrong: none expected; user-principal ACLs still rebuild on Folder save.
- Task 16: Ruling: admin BOs have no etag — single-admin config edits; Document BO keeps its etag — cost if wrong: last-writer-wins between two concurrent admins.
- Task 16: Ruling: new message ZDH 044 "Value list &1 does not exist" (EN/TR/RU) for DocTypeField.validateVlist — brief named the test but no message — cost if wrong: renumber.
- Task 16: Ruling: service exposes text entities as *Text (e.g. DocTypeText) and ZI text views as *Name — avoids name clash with BO children — cost if wrong: UI tasks rename bindings.
- Task 16: Ruling: SRVD/BDEF/DDLX abapGit XML headers are best-effort (abaplint does not verify them) — cost if wrong: import error at checkpoint B, fixed then.
- Task 16: Ruling: test names shortened to ≤30 chars (folder_delete_nonempty_fails, folder_move_into_child_fails, non_admin_cannot_change_040, db_storage_in_production_022); RED/GREEN runtime verification deferred to checkpoint B like A — abaplint cannot run ABAP Unit — cost if wrong: reds surface at checkpoint B.
- Task 17: Ruling: test framework OpenUI5 1.108.55 (SAP_UI 7.57 ships UI5 1.108) — exact patch to be confirmed from the system's sap-ui-version.json — cost if wrong: an API used here missing on the real patch level, seen at checkpoint C.
- Task 17: Ruling: ui5lint config ignores manifest.json (UI5 2.0 migration rules demand manifest v2 / minUI5Version ≥ 1.136, impossible on 1.108); deprecated 1.108-era APIs (Core.initLibrary, getLibraryResourceBundle, getConfiguration) kept with inline ui5lint-disable comments stating why — cost if wrong: migration work when the front end moves past 1.118.
- Task 17: Ruling: Uppy taken from the `uppy` 4.x global bundle (+ @uppy/locales en/tr/ru/uz) instead of separate @uppy/core/dashboard/xhr-upload — no bundler in the toolchain, and xhr-upload is unneeded because the control never sends files — cost if wrong: bigger bundle (564 KB).
- Task 17: Ruling: pdf.js 4 legacy ESM copied with .js extension and loaded with dynamic import() (no UI5 shim) — the ABAP UI5 repository does not serve .mjs with a JavaScript MIME type — cost if wrong: preview fails on the real server; checkpoint C must open a PDF.
- Task 17: Ruling: pako 2 (inflate) added to thirdparty — UTIF.js needs it for Deflate-compressed TIFFs — cost if wrong: none (45 KB).
- Task 17: Ruling: Uploader hides Uppy's own upload button; the app calls submit() → filesReady. Added API ready()/addFile()/getFiles()/reset(), event fileRejected(name, code, message) and an EMPTY (0-byte) rule beside EXT/SIZE — brief fixed only filesReady — cost if wrong: Task 20 adapts calls.
- Task 17: Ruling: extra public API beyond the brief: EChart.getChartInstance() and width; DocPreview event loaded(kind, ok, pages) and height — needed for tests and app wiring — cost if wrong: none.
- Task 17: Ruling: ECharts TR/RU locales generated by copy-thirdparty.mjs as UI5 modules from echarts/i18n/lang*-obj.js — their UMD wrappers lose the object in global mode — cost if wrong: none.
- Task 17: Ruling: added real two-page PDF and TIFF fixtures and DocPreviewFiles tests (beyond the brief) — proves pdf.js/UTIF load in the browser, not only the 404 path — cost if wrong: none.
- Task 17: Ruling: Uzbek (uz) message texts are my draft — need a native speaker's review before go-live — cost if wrong: awkward wording.
- Task 18: Ruling: prototype i18n.js and index.html copied into ui/prototype/ (source for port-i18n.mjs, not served) — the dictionary is keyed by Turkish text with no keys, so keys are chosen in ui/scripts/i18n-keys.mjs (100 keys over common/doc/cab/upload/admin/msg); apps (T19–22) add their keys there — cost if wrong: none.
- Task 18: Ruling: port-i18n.mjs fails on Turkish source texts with several meanings in the prototype ("Ara" = Search / Dec) and on missing ones; such keys get explicit {tr,en,ru,uz} in the key map (also "Kaydedildi" → Saved, not the prototype's evrak "Registered"; navTrash → Trash) — cost if wrong: none.
- Task 18: Ruling: .properties output escapes non-ASCII as \uXXXX — safe whatever encoding the ABAP repository serves — cost if wrong: less readable files (generated anyway).
- Task 18: Ruling: library CSS turned on (noLibraryCSS false); themes base + sap_horizon + sap_horizon_dark; dark theme binds surface/text/soft backgrounds to Horizon parameters; Space Grotesk/Inter fonts of the prototype not bundled (Horizon "72" font kept) — cost if wrong: look differs slightly from prototype.
- Task 18: Ruling: style.qunit.js added (computed colours of zdhPill variants, card/chip/kpi) and verified RED by stripping the LESS — brief named only the i18n test — cost if wrong: none.
- Task 19: Ruling: IndexFilter, CDS parametresi yerine filtrelenebilir öğe yapıldı (ZC_DH_SEARCHRESULT/ZC_DH_FACETCOUNT, ZCL_DH_SEARCH=>from_query) — FE V4 Liste Raporu parametreli varlığa serbest JSON koşulu veremez — yanlışsa: arama hizmeti imzası checkpoint C'de geri döner; from_query birim testi yok.
- Task 19: Ruling: ORG faset grafiği yalnız gösterim, tıklama filtre eklemez — SearchResult'ta OrgId seçim alanı yok — yanlışsa: kullanıcı örgüt grafiğine tıklayınca bir şey olmaz.
- Task 19: Ruling: Faset paneli DynamicPage başlık içeriğine yerleştirilir; LR→OP gezintisi onBeforeNavigation + navigateToRoute ile elle — SearchResult ile Document ayrı varlık kümeleri — yanlışsa: FE sürüm yükseltmesinde uzantı noktaları değişebilir.
- Task 19: Ruling: OP hedefinde fullContextPath "/Document/" açıkça verilir — FE 1.108 bunu LR'nin navigation anahtarından "/SearchResult/" türetiyor ve sayfa mutlak bağlamaya düşüp sonsuz istek atıyordu — yanlışsa: yok, yalnız manifest ayarı.
- Task 19: Ruling: Önizleme src'si fragment biçimlendiricisi yerine ObjectPageExt.onAfterBinding içinde verilir; DocView bağlam başına bir kez $direct okunur; DocPreview MIME'yi Content-Type'tan seçer — biçimlendiricide `this` denetim değildi ve yönlendirme hedefini bozuyordu.
- Task 19: Ruling: Test düz OPA5 + FLP sandbox iframe (sap.fe.test 1.108'de yok; FE FLP dışında storeInnerAppStateAsync hatası verir); test ara katmanı test-resources yolunu yeniden yazar ve IndexFilter eq '…' koşulunu sahte sunucu ayrıştırıcısı ':' ile bozulduğu için ne '~' yapar; karma zaman aşımları yükseltildi; OP testi Versions bölümüne kaydırır (FE tembel tablo bağlama) — yanlışsa: IndexFilter filtresinin sunucu davranışı yalnız checkpoint C'de doğrulanır.
- Task 19: Ruling: flpSandbox.html ui5lint dışında; 1.108 önyükleyicisi tireli data-sap-ui-* adlarını tanımıyor — yalnız yerel test sayfası.
- Task 19: Ruling: localService/metadata.xml elle yazıldı — checkpoint C'de gerçek $metadata ile karşılaştırılmalı — yanlışsa: alan adı/tip farkları gerçek sistemde LR/OP sütunlarını boş bırakır.
- Task 20: Ruling: Sürüm içeriği ayrı LOB PUT yerine derin oluşturmanın içinde base64 (Edm.Binary) gider; ZR_DH_DocVersion.Content ve ZA_DH_NewVersion.Content üzerinden @Semantics.largeObject kaldırıldı (okuma ZC_DH_VersionContent akışıyla kalır) — planın PUT adımı arka uçla çelişiyor: Version yalnız "internal update", özet/uzantı/boyut doğrulaması create'te; spec "belge + ilk sürüm + indeksler tek işlemde" diyor — yanlışsa: yük %33 büyür, çok büyük dosyalarda Gateway JSON sınırı; checkpoint C'de gerçek yüklemeyle doğrulanmalı.
- Task 20: Ruling: Derin oluşturma ve checkDuplicate V4 modeli yerine fetch ile (CSRF belirteci bir kez alınır, 403 "Required"de bir kez yenilenir) — UI5 1.108 V4 modeli koleksiyon ilişkili deep create'i desteklemiyor — yanlışsa: FLP/Gateway oturum ayrıntıları (sap-client vb.) checkpoint C'de ayarlanmalı.
- Task 20: Ruling: Birden çok dosyada başlık alanı yok sayılır, her belgenin başlığı dosya adından (uzantısız) gelir; tek dosyada boş başlık da dosya adı — tek başlığı N belgeye vermek arama sonuçlarını ayırt edilemez yapar.
- Task 20: Ruling: Mükerrer kutusunda (görünür ya da gizli isabet fark etmeksizin) devam için gerekçe zorunlu; gerekçe sürümün DupReason alanına yazılır; iptal edilen dosya "Atlandı" olur.
- Task 20: Ruling: zdh.lib'e msg.dupFound/msg.dupHidden/msg.dupReason/msg.uploadFailed anahtarları (4 dil) eklendi; Uploader notu uploadRules.note ile üretilir ve ayarlar sonradan gelince güncellenir (boş uzantı listesinde baştaki "·" hatası düzeltildi); uygulama Config gelene kadar ZCL_DH_CONFIG varsayılan uzantılarını kullanır.
- Task 20: Ruling: Uygulama testleri QUnit birim testleri (IndexForm, DupDialog, UploadRunner, DocService, UploadFlow; 16 test); denetleyici/görünüm otomatik test dışında, yalnız tarayıcı duman testiyle denetlendi — sahte V4 hizmeti (DocType/DocTypeField/...) bu görev için kurulmadı; checkpoint C'de elle denenmeli. index.html yalnız yerel geliştirme, ui5lint dışında.
- Task 21: Ruling: Ortak zdh.lib.ODataHttp eklendi (CSRF bir kez/yenileme, hata nesnesinde code+status, 204 boş gövde, dize sabiti kaçışı); zdh.upload DocService buna taşındı — klasör oluşturma da ad (FolderTx) ile derin oluşturma, V4 1.108 modeli yapamıyor; iki uygulamada aynı kod tekrarlanmasın.
- Task 21: Ruling: Ağaç, doluluk ve klasör işlemleri ODataHttp ile, klasördeki belgeler tablosu V4 modeli (/SearchResult, FolderId eq + Status eq 'A') ile — tablo büyüyen liste ve sayım için V4 bağlamasından yararlanır; ağaç tembel yükleme için JSON modeli (yer tutucu çocuk) gerekir.
- Task 21: Ruling: Ağaç haritası her klasörün yalnız doğrudan içeriğini gösterir (FolderUsage alt klasörleri toplamaz), boyutsuz klasör çizilmez, nodeClick kapalı (tıklama seçim içindir) — yanlışsa: üst klasörün toplam doluluğu görünmez; toplu görünüm sonraki aşamada FolderUsage'a hiyerarşi eklenerek yapılabilir.
- Task 21: Ruling: Sunucu ileti kodu ZDH/041 → msg.folderNotEmpty, ZDH/040 → msg.noAuth (kullanıcı dilinde; Özbekçe T100 metni olmayabilir), diğer hatalarda sunucu iletisi — yanlışsa: Gateway kodu "ZDH/041" biçiminde gelmezse sunucu metni gösterilir (yine anlamlı).
- Task 21: Ruling: Yeniden adlandırma kullanıcı dilindeki FolderText satırını PATCH eder, 404'te Folder(..)/_FolderTx ile ekler; kullanıcı dili UserLang'dan; yeni klasör kodu büyük harfe çevrilir. Belge satırı → URLHelper.redirect("#DocHubDocument-display?DocId=…") (FLP içinde uygulamalar arası gezinti; ushell genel adına bağımlılık yok).
- Task 21: Ruling: Uygulama testleri model birim testleri (5 test); denetleyici/görünüm Playwright istek yakalamalı duman testiyle denetlendi (tembel açılış, harita, haritadan seçim) — sahte V4 $batch kurulmadı; belge tablosu checkpoint C'de gerçek sistemde denenmeli.
- Task 22: Ruling: Task 16 "admin BOs have no draft" ruling REVERSED — Fiori elements V4 (UI5 1.108) shows the object-page Edit button only for draft (Common.DraftRoot) or sticky-session entities, so without draft admins could not change an existing record at all; spec §BO table says "Managed + draft". gen.py gained Bo.draft: `with draft`, draft tables <table>_d (CDS element names + SYCH_BDL_DRAFT_ADMIN_INC/%ADMIN), root total etag LocalLastChanged (+ LastChanged) columns added to the 9 root tables via DRAFT_ETAG, Prepare runs root+child on-save validations, Edit authorised like update. Folder stays draftless (cabinet app writes via ODataHttp). — cost if wrong: unverified on a real system (no ABAP compiler here); BDEF/draft-table activation errors surface at abapGit import (checkpoint C).
- Task 22: Ruling: upload app reads DocType/DocTypeField/Config with IsActiveEntity eq true — draft-enabled sets would otherwise also return an admin's open drafts — cost if wrong: duplicate entries in the type/field lists.
- Task 22: Ruling: Org list is a plain table, not a tree table (RAP hierarchy annotations not available on 2022 SP01) — cost if wrong: hierarchy only visible via ParentId column.
- Task 22: Ruling: the brief's "config page warns when DB storage chosen" is implemented on the Repo object page (StorageKind lives on Repo, not Config) as a custom section + MessageStrip bound with %{StorageKind} — cost if wrong: warning not shown on the Config list.
- Task 22: Ruling: zdh.admin mock $metadata is generated from tools/spec/t16_admin.py by tools/mock_admin_csdl.py (types guessed from names, labels from CDS names, draft annotations RAP-style) — cost if wrong: real-service differences found only in the checkpoint C $metadata comparison.
- Task 22: Ruling: DDLX header titles and value helps (DocType.RepoId, DocTypeField.Vlist, UserRole.RoleId/OrgId, RolePerm.Doctype, Org.ParentId) added through the generator (Ent.title / Ent.value_helps) — cost if wrong: none beyond regeneration.
- Task 22: Ruling: DocHubUserPref-manage is the same component with startup parameter page=UserPref; the start page redirects to UserPrefList (not OPA-tested) — cost if wrong: user lands on the card page and taps "My language".
- Task 22: Ruling: object-page targets carry fullContextPath "/<Entity>/" (same FE 1.108 derivation bug as Task 19) — cost if wrong: none observed.
- Task 23: Ruling: test `seed_does_not_create_db_repo_in_production` is named `no_db_repo_in_production` (ABAP method names ≤ 30 chars); added `dev_client_gets_db_repo` and `existing_value_is_kept` — cost if wrong: none.
- Task 23: Ruling: ZDH_SETUP seeds only ZDH_CONFIG defaults (MAX_FILE_MB, ALLOWED_EXTENSIONS, TRASH_DAYS) and the ZD DB repo (non-production only), defaults to a test run (ROLLBACK) and needs ZDH_APP 02; no sample doc types/roles (those are created in the admin UI during acceptance) — cost if wrong: one extra manual step in acceptance prep.
- Task 23: Ruling: PFCG role templates and FLP catalogs are documented step by step in docs/kurulum.md §5/§7 (not as files under abap/src/admin — abapGit does not serialize PFCG roles/FLP catalogs in this setup) — cost if wrong: manual entry instead of import.
- Task 23: Ruling: ui5-deploy.yaml uses Fiori tools' deploy-to-abap with env:DOCHUB_ABAP_URL/CLIENT/TRANSPORT, no credentials in the file (tool prompts); @sap/ux-ui5-tooling is installed by the deployer once (not a repo dependency); /UI5/UI5_REPOSITORY_LOAD documented as the no-tool alternative — cost if wrong: deployer must install the tool.
- Task 23: Ruling: ABAP Unit for ZCL_DH_SETUP verified here only statically (abaplint RED unknown class → GREEN 0 issues); runtime run is in checkpoint C — cost if wrong: test failure surfaces at import.
- Post-23: Ruling: plan gap — spec §11 acceptance includes "yeni sürüm" and the BO has uploadNewVersion, but no task built a UI for it (DDLX only exposes moveToTrash/restore; an FE action dialog cannot take an Edm.Binary file in 1.108). Added an explorer object-page header action "Yeni sürüm" (file picker → NewVersionFlow → POST bound action with base64 via zdh.lib.ODataHttp; ZDH/033 → reason dialog → retry), the preview follows CurVer after refresh, and ODataHttp.base64 is shared with upload. Tests: 5 unit (NewVersionFlow) + 1 OPA, lib +1. — cost if wrong: an extra button; the real action's parameter names (FileName, Mime, Content, DupReason per plan Interfaces) are confirmed in the checkpoint C $metadata comparison.
- Final: Ruling: ABAP fixes I1/I4/I5/I8 and the C1 BO test can only be RED→GREEN at runtime (no ABAP system here); verified statically with abaplint and reasoned RED (old code demonstrably lacks the behaviour) — cost if wrong: a failing ABAP Unit at checkpoint C, fixed there.
- Final: Ruling: I6 not unit-testable (secondary connection bypasses the OSQL double); added set_access_log_inline_for_test seam so the existing log tests still observe the rows — cost if wrong: committed log path verified only in checkpoint C (preview KVKK doc → row in ZDH_ACCESS_LOG).
- Final: Ruling: I7 (DocVersion.Content readable without KVKK log) not fixed — Content must stay on the entity for the upload deep create; stored content is only on the row while storage is pending (normally cleared after Content Server write), the logged path is the VersionContent query — cost if wrong: a KVKK view of pending content without a log row until storage succeeds.
- Final: Ruling: I10 activation risks (Activate optimized, dynamic WHERE, CDS OR in ON, union literals, SUSO XML, SCMS parameter names) are checkpoint items, not code changes — drop "optimized" if activation rejects it — cost if wrong: import-time syntax fixes.
- Final: Ruling: public config entities (doc types, fields, value lists, orgs, roles, repos, config, text views) stay #NOT_REQUIRED as an explicit allowlist in check-dcl.mjs — upload/search screens need them; writes are ZDH_APP 02 in behavior — cost if wrong: role/org structure readable by every DocHub user.
- Final: Ruling: TITLE_S has no backfill — new installation without existing data; a title edit or re-save fills it — cost if wrong: documents created before this change are not found by title until edited.

## Ertelenen küçük bulgular (final inceleme)

- M1 instance auth ignores read visibility.
- M2 checkDuplicate can serve as an existence oracle.
- M3 ACTVT 16 never checked.
- M4 search ignores sorting parameter.
- M5 AT NEW inside LOOP WHERE.
- M6 find_by_filter field type.
- M7 required index values can be deleted after create.
- M8 If-Match: * / HTTP 428 on actions.
- M9 tracked __pycache__ files modified by the generator.
- M10 no reprocessing job for pending storage.

## Final inceleme düzeltmeleri

- C1 stored XSS via client MIME — zcl_dh_file_rules=>mime_for (tests mime_from_known_extension, unknown_ext_is_octet_stream: abaplint RED "method not found" → GREEN) + Version setHash overrides Mime + q_content serves derived MIME; BO test client_mime_is_ignored (runtime RED/GREEN in checkpoint C). Static suite: abaplint 0/464, UI 75/75.
- I1 OrgId/ConfLevel updatable — BDEF readonly : update; the 7.57 compiler rejects such an UPDATE statically, so the runtime test was removed (ATC round 3).
- I2 Folder/FolderAcl/FolderTx without DCL — admin-only DCL (ZDH_APP 02) via gen child_dcl; scripts/check-dcl.mjs RED (3 entities) → GREEN, wired into lint:abap.
- I3 title search not Turkish-safe — ZDH_DOC.TITLE_S + determination setTitleSearch (normalize_for_search), search uses d~title_s; test title_search_turkish_i abaplint RED "title_s does not exist" → GREEN.
- I4 role allow beat block — is_blocked + ZI_DH_FolderBlocked: any blocking role wins; test block_of_one_role_wins (runtime in checkpoint C).
- I5 narrow audit — DupReason in CREATE/NEWVER detail, Title UPDATE, INDEX_ADD/CHG/DEL, FOLDER_ADD/DEL on Document; generator: all admin BOs (except UserPref) log CFG create/update/delete (managed: with additional save; unmanaged: in saver); tests dup_reason_and_title_audited, config_change_is_audited, folder create asserts FolderAcl audit (runtime in checkpoint C).
- I6 KVKK log lost on GET (no COMMIT) — zcl_dh_audit=>log_access_committed on service connection R/3*ZDH_ACCESS_LOG + COMMIT CONNECTION; existing q_content tests use the inline seam.
- I8 client VerNo via association — %assoc-_Versions always unauthorized + validation validateVerNo (DB CurVer+1 or 1, msg ZDH/034); tests version_by_assoc_unauthorized, wrong_first_ver_no_fails_034 (runtime in checkpoint C).
- I9 total etag — generator lock master total etag LastChanged; scripts/check-draft-etag.mjs RED (9 BOs) → GREEN.

## Tek ana uygulama (zdh.main, sol menü)

- Shell: Ruling: one FLP tile (`DocHub-manage`, app `zdh.main`) with a sap.tnt ToolPage left menu; explorer, cabinet, upload and admin open nested as component targets (componentUsages, prefixes d/c/u/a) — cost if wrong: deep links of the old per-app intents still work but are no longer the main entry.
- Shell: Ruling: admin menu groups are shown only when the `AdminCheck` CDS view (T000 row, DCL `ZDH_APP` ACTVT 02) returns a row; real authorization stays in the backend — cost if wrong: a non-admin sees an empty admin group until the check resolves.
- Shell: Ruling: admin screens are opened by deep-link hash (`…&/admin&/a/<EntitySet>`), not `navTo` with componentTargetInfo — on the first load of the FE admin component componentTargetInfo breaks FE routing init (`getHash().indexOf`, `sHash.split`) and in the OPA frame the child router never matched — cost if wrong: an extra hashchange per admin click.
- Shell: Ruling: Recycle bin is the same explorer instance with `Status = T` (a second FE instance of zdh.explorer collides on view ids `zdh.explorer::SearchResultList`); the shell publishes the wanted status via `zdh.lib.AppNav` list-status, the explorer list extension swaps the default `A` for `T` and back (`StatusFilter`) — cost if wrong: a user's own Status filter is replaced when switching between explorer and recycle bin.
- Shell: Ruling: nested apps are declared as lazy `sap.ui5/dependencies/components` so the ABAP app index reports their paths; if not reported, `AppPaths` registers `/sap/bc/ui5_ui5/sap/zdh_<name>` — cost if wrong: renamed BSPs need the app index.
- Shell: Ruling: local mock for the shell merges admin + explorer metadata/data (`ui/scripts/merge-main-mock.mjs`) plus the cabinet/upload sets they need — cost if wrong: mock drift; regenerate after changing either source.
- Shell: minor (deferred): leaving a nested app can leave its stale sub-hash in the URL (e.g. `admin&/a/Org…&/d/…`); harmless for routing.
- Prototype: the full prototype the user sent on 2026-12-09 (7 menu groups, 27 screens) is stored in `ui/prototype/`; the user chose to build all of it now, in Fiori (Horizon) with the prototype's layout.
- Menu: Ruling: the left menu is the prototype's (7 groups, 26 items, same order and keys, texts from `ui/prototype/i18n.js`); screens not built yet open a placeholder page (`soon/<key>`) with the prototype's lead text — cost if wrong: users see menu entries that are not usable yet.
- Menu: Ruling: Phase 1 pages without their own prototype menu entry are placed where the prototype puts them: value lists = tab under "Document types and indexes", personal-data access log = tab under "Audit log", system parameters = "Settings" (ZDH_CONFIG), user language = top-bar language select (saved to ZDH_USER_PREF via draft Edit/Activate, applied to the UI before nested apps load; the avatar opens the user preference page) — cost if wrong: one extra click for value lists and the access log.
- Menu: Ruling: UI5 1.108 has no NavigationListGroup, so the menu is a flat NavigationList with header items styled via `data-zdh-group` (CSS) — cost if wrong: header items are technically selectable; the controller ignores them.
- Shell: global search writes the text into the explorer filter bar's basic search (`$search`) through `AppNav.setListSearch`.
- Shell: minor (deferred): task/notification badges show no counts until the workflow engine exists; the FLP title still shows the nested app's title.

## M1: Gösterge paneli ve raporlar

Plan: `docs/superpowers/plans/2026-12-09-m1-panel-raporlar.md` (Ruling 1–6 orada). Uygulama sırasında verilen ek kararlar:

- Ruling: KPI “Bu ay yüklenen” kutucuğunun alt notu “Geçen ay: n”; eksik indeks kutucuğunun notu “Oran: %n” ve eşiğe göre renk — prototipteki notlar statik metin — yanlışsa: yalnız i18n metni değişir.
- Ruling: “Kullanıcı etkinliği” raporu da (Güvenlik gibi) yalnız yöneticiye görünür — başka kullanıcıların adlarını gösterir — yanlışsa: bölüm yöneticileri bu raporu göremez.
- Ruling: `Dash` ve `ReportSub` taslaksız (draft yok) — tek alanlı kişisel kayıtlar, Düzenle/Kaydet adımı gereksiz — yanlışsa: eşzamanlı iki sekmede son yazan kazanır.
- Ruling: Rapor ekranında dönem “Son 12 ay” süzgeç göndermez (arka uç varsayılanı son 12 ay, içinde bulunulan ay dahil); “Son 6 ay” ve “Bu yıl” FromMonth/ToMonth gönderir — yanlışsa: istemci ile arka uç “12 ay” tanımı ayrışır.
- Ruling: Sahte serviste (mockserver) satırda tutulmayan süzgeç alanları yok sayılır — yalnız yerel deneme için — yanlışsa: yerelde süzgeç sonucu gerçek sistemden farklı görünür.
- Ruling: Boş veri durumu OPA yerine QUnit ile sınanır (`ReportModel` boş satır → boş durum metni) — sahte veriyi boşaltmak diğer senaryoları bozar — yanlışsa: boş durum ekranı yalnız elle görülür.
- Ruling: Abonelik e-postasındaki bağlantı `APP_URL` + `reports?r=<KOD>`; ekran hem UI anahtarını (`stor`) hem rapor kodunu (`REPO`) kabul eder — yanlışsa: bağlantı listedeki ilk rapora düşer.
- Ruling: `STORAGE_CAP_GB` ana servisin `Config` varlığından okunur (rapor servisine ayrıca eklenmedi) — `ZC_DH_Config` zaten herkese okunur listede — yanlışsa: kapasite çizgisi görünmez, rapor yine çalışır.
- Ruling: Planın “kalan” maddeleri taşındı: SLA raporu verisi ve akış kartları M2'ye, içerik sunucusu yanıt süresi M7'ye (bkz. plan Ruling 2).
- Görsel: rapor ızgarasının ikinci sütunu `minmax(0, 1fr)`; `1fr` geniş grafikte sütunu ekrandan taşırıyordu.


### M1 final inceleme

Düzeltilenler (her biri önce kırmızı test):
- Abonelikte sektör süzgeci hiç eşleşmiyordu (tireli Edm.Guid RAW16'ya ilk tirede kesiliyordu) — `sub_filter` tireleri atar; test `filter_hyphen_guid` (çalışma zamanında kontrol noktasında).
- Depo büyümesi `dec(5,1)` alanına sığmayınca rapor HTTP 500 veriyordu — alan `dec(9,1)`, değer `ZCL_DH_REPORT=>growth` ile 99.999.999,9'da kesilir; test `growth_is_capped` (abaplint RED "growth not found" → GREEN).
- Zaman damgası `CAST … AS DEC(15,0)` yuvarlarsa geçersiz saat (…60) oluşabiliyordu — önce `floor( )`. Ruling: HANA'da `floor` dönüş türü kontrol noktasında doğrulanır; çalışma zamanı testi yok (SQL ifadesi) — yanlışsa: etkinleştirmede sözdizimi düzeltmesi.
- Depolama grafiği 500 günden sonra en eski görüntüleri okuyordu — son 12 ay süzgeci ve yeniden eskiye sıralama; QUnit `storage snapshots start 11 months before the current month` RED → GREEN.
- Başkasının aboneliği güncellenebilir/silinebilirdi — `ReportSub` örnek yetkisi (yalnız kendi satırı), `Uname` salt okunur ve oluşturmada `sy-uname` (üreticiye `instance_auth`); testler `owner_set_on_create`, `other_users_sub_not_deleted`, `other_users_sub_not_updated` (çalışma zamanında kontrol noktasında).
- Aynı rapor/gün/saat için ikinci abonelik ikinci e-posta açıyordu — var olan satır güncellenir; OPA `aynı gün ve saate ikinci abonelik yenisini açmaz` RED → GREEN. Ayrıca başarısız oluşturmalar kuyruktan silinir (rapor ve panel).
- Ruling: “Aboneliklerim” listesi (görme/iptal) M3 bildirim/ayar işiyle yapılır — bu turda yalnız çiftlenme önlendi — yanlışsa: kullanıcı aboneliği iptal edemez, yönetici siler.

Ertelenen küçük bulgular:
- KPI işi 02:00'de `sy-datum` için çalışıyor; ayın son görüntüsü son ~22 saati kaçırır (“Geçen ay” notu az gösterir).
- Geçmiş bir bitiş ayıyla depo büyümesi tüm zamanların boyutuna göre hesaplanır; yeni depoda büyüme boş yerine 0 değil, boş.
- Yönetici raporları (etkinlik, güvenlik) sektör/depo/tür süzgecini sessizce yok sayar.
- Abonelik e-postası: boş sonuçta başlıksız tablo; sektör/birim kimliği ad yerine; sütun başlıkları teknik ad; süzgeç özeti yok.
- Abonelikte rapor kodu, gün (1–7), saat (0–23) denetlenmez; yönetici olmayanın yönetici raporuna aboneliği boş e-posta üretir.
- Gönderim saati işin saat diliminde; geç başlayan iş o saati atlar, yeniden çalıştırma çift gönderir (son gönderim izi yok).
- Geçersiz ay girişi (202613) tüm geçmişi okur.
- Sektörü olmayan birimlerin belgeleri sıfır GUID “sektörü”nde toplanır.
- `org_text` satır başına SELECT; `ZC_DH_RecentActivity` zaman sınırı olmadan tüm denetimi tarar.
- Excel: kullanıcı iptal ederse `build()` reddi işlenmez; yüzde sütunları sayı olarak çıkar.

## M2: Onay akışları

Plan: `docs/superpowers/plans/2026-12-09-m2-akis.md`. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Akış motoru ve servis (arka uç)

- Ruling: Akış grafiğinin JSON'unda rol Edm.Guid metni olarak (tireli, küçük harf) döner, her biçim kabul edilir; adım ayarları JSON dizesi alanında — tasarımcı ile servis aynı biçimi kullanır — yanlışsa: tasarımcı ayarları dizeye çevirmek zorunda.
- Ruling: Atama çözümü belge yerine belgenin birimini (`iv_org`) alır — yalnız birim gerekiyor — yanlışsa: maliyet yok.
- Ruling: Prototipteki WF01 doğrulamada 2 uyarı verir (e-imza sağlayıcısı ve M2'de çalışmayan SAP adımı), prototip 1 yazıyor — SAP adımı henüz çalıştırılamıyor — yanlışsa: kullanıcı SAP adımı gelene dek fazladan bir uyarı görür.
- Ruling: Kardeş görevler (örnek, adım, açılış zamanı) ile gruplanır; paralel olmayan adımın birden çok kişisi “herhangi biri” kuralıyla çalışır — yanlışsa: aynı zaman damgasında açılan iki tur birleşir (yalnız dondurulmuş test saatinde olası).
- Ruling: Görev e-postaları `ZCL_DH_WF_NOTIFY`'da kurulur (`ZCL_DH_MAIL` değil); rapor paketi akış tablolarına bağımlı olmaz, gönderim `ZCL_DH_MAIL`'den kullanılır — yanlışsa: işlevsel maliyet yok.
- Ruling: Yeni iletiler 091 hatırlatma, 092 “Belge: &1”, 093 “Son tarih: &1”, 094 akış var, 095 taslak yok, 096 akış yok. Adım e-postası adımın kişisine (yoksa başlatana) gider; bağlantılar `flows?i=<örnek>` ve `tasks?t=<görev>`.
- Ruling: `ZDH_WF_JOB` `P_TEST`'te işlemi yapar, listeler ve `ROLLBACK WORK` ile geri alır — BCS yalnız onayda gönderir — yanlışsa: test çalıştırması e-posta göndermez (istenen bu).
- Ruling: Tasarım işlemleri (oluştur, grafiği kaydet, yayınla, kopyala, başlık, denetim) `ZCL_DH_WF_DESIGN`'da, OSQL ikizleriyle birim testli; davranış katmanı ince bir arabellek — yanlışsa: BO bağlantısı yalnız karar/başlatma EML testleriyle sınanır.
- Ruling: `Flow` adım/kenar bileşimleri yerine `getGraph` işlevini (JSON) sunar; tasarımcı aynı JSON'u okur ve kaydeder — yanlışsa: OData'da adım satırı yok, arayüz için maliyet yok.
- Ruling: Flow/Task/FlowInstance yönetilen + yönetilmeyen kayıt, kilit boş; eşzamanlılığı motor durum denetimleri korur (kapalı görevde 073) — yanlışsa: aynı taslağı aynı anda kaydeden iki yöneticiden son yazan kazanır.
- Ruling: Akış oluşturmada FlowId ve Ver (=1) istemciden gelir; güncelleme adı (tüm sürümler, `ZDH_WFT`) ve belge türlerini (son sürüm) değiştirir; ad yoksa `en` yedek adı da yazılır.
- Ruling: Running/AvgHours/SlaPct (Flow), AgeHours/SlaState (FlowInstance), SlaState (Task) sanal alanlar (`ZCL_DH_WF_CALC`) — sunucuda süzülemez/sıralanamaz; arayüz SLA'yı istemcide süzer.
- Ruling: `reassign` örneğin tüm açık görevlerini devreder; `startFlow` belgenin görünürlüğünü (040) ve motorun başlatma denetimini ister.
- Ruling: `ZC_DH_Flow` ve kullanıcı değer yardımı `ZI_DH_WfUserVH` (UserName) herkese okunur listede — akış adları/türleri ve devir/vekâlet için kişi seçimi gerekli; yazma yalnız yönetici — yanlışsa: kullanıcı adları tüm akış kullanıcılarına görünür (SU01 adres verisi gibi).
- Ruling: BO testleri `ZR_*` görünümlerini OSQL ortamında ikizler; yüklemede otomatik başlatma belge BO testlerinde sınanır (`auto_start_on_upload`, `auto_start_error_keeps_doc` → denetimde WF_ERR).

### Arayüz (zdh.main, zdh.explorer)

- Ruling: Plan “6 akış” diyor, prototipte 4 akış var — sahte veride 4 akış, 6 sürüm satırı — yanlışsa: yalnız sahte veri.
- Ruling: Sahte veri zaman damgaları yüklemede “şimdi”ye kaydırılır; SLA/son tarih metinleri her test gününde aynı kalır.
- Ruling: UI5 1.108'de `invoke()` yok (1.123+); OData V4 `execute()` tek yardımcıda (`WfApi.call`) kullanılır.
- Ruling: `TaskModel.timeline(aLog, oGraph, sCurrent, oFmt)` — kalan adımlar için kenarlar gerekiyor; biçimlendirme saf test için dışarıdan verilir.
- Ruling: Görev önizlemesi `zdh.lib.DocPreview` ile güncel sürümü gösterir; “İncelemeyi aç” yalnız inceleme adımında, M4'e dek yer tutucuya gider.
- Ruling: 1.108'de CSS değişkenleri varsayılan kapalı; kabuk stillerindeki her `var(--sap…)` Horizon yedek değeri alır — yanlışsa: koyu temada bu birkaç kabuk stilinde hafif kontrast farkı.
- Ruling: Menü rozetleri CustomData `writeToDom` (`data-zdh-badge`) + CSS `::after` — 1.108 NavigationListItem'da rozet yok; sayı `Component.refreshTaskCount` ile (olay yolu + 60 sn) tazelenir.
- Ruling: Örnek kısa kimliği GUID'in son 8 hanesi — arka uçta okunur sıra no yok — yanlışsa: kullanıcı aramada kısa kimliği kullanamaz.
- Ruling: Akış satırı son sürümü gösterir; açık/süre/SLA yayındaki sürümden — taslağın istatistiği yok.
- Ruling: Tasarımcıda düğüm ölçüleri daire 44 / eşkenar dörtgen 68 (plan 48/64) — prototip SVG ölçüleri.
- Ruling: Doğrula/Yayınla kaydedilmemiş değişiklikte önce grafiği kaydeder — doğrulama saklı sürümü denetler — yanlışsa: yayındaki akışta Doğrula yeni taslak sürüm açar.
- Ruling: Simülasyonda görevler onaylanır (iade kenarı atlanır), koşul kapısı tüm kenarlara bakar, tekrar gelinen adımda döngü olarak durur.
- Ruling: Bildirim/zamanlayıcı/alt akış/SAP adımlarında yalnız ad, açıklama, SLA ve “atlanır” ipucu — motor bu türleri henüz çalıştırmaz (086).
- Ruling: “Yeni akış” penceresi (kod, ad, belge türleri) `ZC_DH_Flow` oluşturur; akış izlemeden `designer?new=1` ile açılır.
- Ruling: Panel KPI sırası prototipteki gibi (toplam belge, depolama, bu ay yüklenen, bekleyen onay, SLA uyumu, indeksi eksik).
- Ruling: Panelde bekleyen onay ve SLA uyumu canlı akış verisinden (FlowBottleneck toplamı, FlowKpi) gelir ve gece görüntüsünün yerine geçer; akış servisi okunamazsa görüntü kalır — yanlışsa: gün içinde iki kaynak farklı olabilir.
- Ruling: SLA KPI satırı yalnız son 30 günde biten görev varsa yazılır — sahte %0 önlenir — yanlışsa: sakin günlerde SLA eğrisinde nokta yok.
- Ruling: SLA raporunun abonelik kodu boş — `ZCL_DH_MAIL`'de SLA biçimi yok — yanlışsa: SLA raporuna e-posta aboneliği henüz yok.
- Ruling: Belge, türünün akışını (`WfId`, `ZR_DH_DocType` ilişkisiyle) taşır; **Akış başlat** yalnız doluysa görünür, akış servisini HTTP ile çağırır (adres manifestteki `wfService`, `cfg` modeli; FE ExtensionAPI yalnız manifest modellerini verir) ve sunucu iletisini (089) olduğu gibi gösterir.
- Ruling: Paneldeki içerik sunucusu yanıt süresi kartı M7'de (M1 kararı); 3. satır sektör + akış durumu.
- Ruling: ABAP Unit bu ortamda çalıştırılamaz; ABAP değişiklikleri abaplint ile doğrulandı — yanlışsa: birim hataları sistemde görülür (kontrol noktası: `ZCL_DH_WF_*` ABAP Unit).

### M2 son inceleme düzeltmeleri

Bütün dalın bağımsız incelemesinde bulunan kritik ve önemli hatalar tek geçişte düzeltildi; her birine önce başarısız olan bir test yazıldı.

- **Vekâlet:** Görev artık asıl kişiye yazılır; vekil, karar ve görünürlük anında o günün vekâletine göre çözülür. Asıl kişi görevi görmeye ve karar vermeye devam eder, süresi biten vekil göremez. E-posta o günün vekiline gider. (`zcl_dh_wf_engine` testleri `principal_decides_in_subst`, `expired_subst_cannot_decide`)
- **Gecikme işi:** Görev yalnız hâlâ açık ve gecikmesi işlenmemişse yazılır (koşullu `UPDATE`). Böylece “herhangi biri” kuralında kardeş görevin otomatik onayı iptal edilen görevleri yeniden açmaz, akış iki kez ilerlemez. (`escalate_parallel_any_once`)
- **Kullanıcı yardımı:** `UserName` kümesi `ZUI_DH_WF` servisinde açıldı. Yeni `scripts/check-mock-services.mjs` sahte servislerin gerçek servis tanımında olmayan küme sunmasını engeller.
- **Eşzamanlı karar:** Karar, devir ve yeniden atama örnek satırını kilitler (`SELECT … FOR UPDATE`), denetimi kilitten sonra tekrarlar ve görevi yalnız açıksa kapatır. Aynı göreve ikinci karar 073 alır. Günlük numarası (MAX+1) da bu kilidin altında verilir.
- **İade döngüsü:** Kendi iade kenarı olmayan adımın iadesi, grafikte iade olmayan gelen kenarlardan geriye yürür ve bu örnekte karar verilmiş en yakın görev adımına döner. Önceden son karar günlüğüne bakılıyordu; bir iade döngüsünden sonra akış ileri gidiyordu. (`return_after_rework_goes_back`)
- **Akış geçmişi:** Zaman çizelgesi arka ucun ayrıntı biçimini okur: karar `"<karar> <not>"`, devir `"<eski>><yeni>"`, gecikme `"<eylem> <yönetici>"`. Gecikme olayları yeni `tkEsc_n/d/a` metinleriyle gösterilir. Sahte servis de aynı biçimi yazar.
- **Akış izleme sıralaması:** `AgeHours` sanal alandır ve sunucuda sıralanamaz. Sunucu `StartedAt`'e göre okur, en eski önce sıralaması istemcide yapılır.
- **Sayfalama:** `zcl_dh_q_wf` `$skip`/`$top` değerlerini uygular. Yeni `scripts/check-query-paging.mjs` her sorgu sağlayıcısının sayfalamayı okumasını denetler.
- **E-posta hatası:** Adresi olmayan alıcı artık kaydetme aşamasında `MESSAGE` göndermez; `ZDH_AUDIT`'e `WF / MAIL_ERR` olarak yazılır. (`missing_address_audited`)

## M3: Paylaşım ve iş birliği

Plan: `docs/superpowers/plans/2026-12-09-m3-paylasim.md`. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Arka uç

- Ruling: Belge kilidi örnek yetkisinde uygulanır (güncelleme, dizin/klasör/nesne, yeni sürüm, çöpe taşıma → 097) — her işleyicide ayrı denetim gerekmez — yanlışsa: bağımlı varlıkta kaçak yazma.
- Ruling: `CheckedOutByMe` `ZR_DH_Document`'ta `$session.user` ile CASE; kilitleyen adı `ZI_DH_WfUserVH`'den — yanlışsa: etkinleştirmede sanal alana çevrilir; belge paketi akış paketine bağımlı.
- Ruling: Parola alanı olmayan e-posta paylaşımı `SHARE_NOPW_MAX_CONF` üstünde tek kullanımlık kod ister — aynı e-postayla gönderilen parola bir şey korumaz — yanlışsa: alıcıya bir kod adımı fazla.
- Ruling: Onay bekleyen e-posta paylaşımı onaylanınca yeni jeton üretilir — düz jeton saklanmaz — yanlışsa: maliyet yok (ilk jeton hiç gönderilmemişti).
- Ruling: Yönetici (admin) de onaylar/reddeder; birim yöneticisi kendi biriminin belgesini onaysız paylaşır — kuyruk takılmasın — yanlışsa: dört göz ilkesi yöneticide gevşer.
- Ruling: Kod özeti paylaşım kimliğiyle tuzlanır; kişi izninin bitişi `EXPIRES_AT`'in UTC günü — yanlışsa: uzak doğu saat diliminde izin bir gün kayabilir.
- Ruling: Geçerli kişi izni belgeyi engelli klasörde ya da kişinin gizlilik düzeyi üstünde olsa da gösterir — paylaşan `SH` sahibiydi ve kişiyi açıkça seçti — yanlışsa: iç paylaşım klasör engelini aşar. İzin `DL` ve `SH` vermez; “Düzenleme” izni `CH` kadardır.
- Ruling: Takipçi/anma bildirimleri her kullanıcı için görünürlüğü yeniden denetler; görev bildirimi e-postanın alıcısına (vekil varsa vekile) düşer.
- Ruling: `ZC_DH_DocRelated` özel varlık (sorgu sağlayıcı) — klasör başına 20 satır ve satır görünürlüğü birleşim görünümüyle yazılamaz — yanlışsa: `$filter` sunucuya inmez (listeler küçük).
- Ruling: İz bölümünde açılış = ilk başarılı açılış + sayı; engellenen açılış sayılmaz; iç paylaşım ve UPDATE/ASSIGN/TRASH denetim satırları iz olayı değildir.
- Ruling: Erişim bölümündeki yönetici satırları PFCG tablolarından (`AGR_USERS` × `AGR_1251`, `ZDH_APP` ACTVT 02/`*`) okunur — rol dışı elle verilen profil görünmez.
- Ruling: `createShare` sonucu `ZA_DH_ShareResult`; bağlantı adresi yalnız L türünde ve yalnız oluşturma yanıtında döner — jeton saklanmaz — yanlışsa: bağlantıyı kaybeden yeniden paylaşır.
- Ruling: `ZDH_SHARE`'e `HAS_PW` sütunu eklendi — liste parolalıyı ayırsın, özet açığa çıkmasın.
- Ruling: Günlük grafikte “iç” = o gün oluşturulan kişi paylaşımları, “dış” = başarılı açılışlar; KPI “alıcılar” = açılmış farklı paylaşım; e-posta paylaşanın dilinde — yanlışsa: alıcı dili M7'de alan ister.
- Ruling: Yorum en çok 1000 karakter (113), etiket belge başına en çok 20, küçük harf, `#`/boşluk yok (011), ilişki kaynak belgede `CH` ister.
- Ruling: Dış sayfalar `X-Frame-Options: DENY`, içerik yanıtı `SAMEORIGIN` (görüntüleyici gömebilsin); sayfa CSP'si betiksiz, satır içi stile izinli.
- Ruling: Parola + kod birlikte istendiğinde ara durum saklanmaz; parola gizli alanla taşınır ve her istekte yeniden denetlenir. Yanlış adrese kod isteği aynı sayfayı verir (adres sızdırılmaz). Görüntüleme sınırı geçerli 30 dakikalık geçişte yeniden uygulanmaz.
- Ruling: ABAP Unit geliştirme ortamında çalışmadı; testler abaplint ve elle izlemeyle doğrulandı — sistemde 12.1'de çalıştırılmalı.

### Arayüz (zdh.main, zdh.explorer)

- Ruling: “Kişi ile paylaş” yalnız kullanıcı seçer (prototip “kişi, birim veya rol” der) — birim/rol yetkisi rollerle verilir — yanlışsa: birime toplu paylaşım yok.
- Ruling: Bitiş tarihi seçilen günün 23:59:59 UTC'si — gün seçimi saatsiz.
- Ruling: Akış geçmişi `zdh.lib/flowTimeline`'a taşındı; belge sayfasında grafik olmadığından gelecek adımlar listelenmez.
- Ruling: Dolap yolu yalnız yöneticide tam (Folder DCL yönetici); diğerleri klasör adını görür.
- Ruling: Belge sayfası iş birliği bölümleri tek “doc” JSON modeline okunur ve her değişiklikten sonra yeniden okunur — sayfa açılışında ~10 okuma.
- Ruling: “Teslim et” = yeni sürüm yükleme (kilit arka uçta kalkar), “Kilidi bırak” = checkIn. “Değişiklikleri incele” (M4), “Yetki analizinde aç” (M7) ve e-imza bölümü (planlı şerit) sonraki aşamalarda.
- Ruling: Özel başlık eylemleri `position After` zinciriyle sıralanır (FE 1.108 sırasız eylemleri ters dizer).
- Ruling: Klasör paylaşımında `DocTitle` klasör adıdır (`ZI_DH_FolderText`).
- Ruling: Bildirim metni `nt<Kind>` (+ `_<alt tür>` SHARE_APPR/FOLLOW) ve JSON parametrelerden; bilinmeyen tür “Yeni bildirim” gösterir.
- Ruling: “Uzatma istekleri” notu “—” (M3'te uzatma isteği yok); “Rol yetkilerinde düzenle” yalnız yöneticiye görünür.
- Ruling: `toDocument` artık `window.location.hash` ile gider — FE 1.108 RouterProxy, gezgin bileşeni yüklüyken `componentTargetInfo` ile “sHash.split is not a function” atıyordu — yanlışsa: her açılışta bir geçmiş kaydı fazla.
- Ruling: Paylaşımlar tablosu dar kartta Tür/İzin sütunlarını alt satıra alır (`contextualWidth=Auto`, 56rem).
- Ruling: Ekran görüntüleri alındı (paylaşımlar, zil, belge sayfası); prototip `#doc-4756`/`#shares` ile piksel karşılaştırması yapılmadı — görsel küçük farklar kalabilir.

### M3 son inceleme düzeltmeleri

- **Dış sayfa adresleri:** Form, iframe ve indirme adresleri artık mutlak (`/sap/bc/zdh_share/<jeton>/...`). Göreli adresler parola gönderiminden sonra `/jeton/jeton/...` olup 404 veriyordu; parolalı ve kodlu paylaşımlar hiç açılmıyordu. (`urls_absolute_after_post`)
- **Kod deneme sınırı:** Yeni kod istemek deneme sayacını sıfırlamıyor; saatlik pencerede en çok 3 kod (124) ve 5 deneme. Deneme koşullu tek `UPDATE` ile sayılır (eşzamanlı istekler sınırı aşamaz). `ZDH_SHARE_OTP`'ye `ISSUES`, `WINDOW_FROM` sütunları eklendi. (`otp_reissue_keeps_tries`, `otp_three_issues_per_hour`)
- **Paylaşımla yetki yükseltme:** Paylaşan belgeyi görebilmeli (100), kendine paylaşamaz (120), “Düzenleme” iznini yalnız `CH` sahibi ve yalnız kişiye verir (121), tür/izin değeri denetlenir (122), iç alıcı `USR02`'de olmalı (123). (`self_share_rejected_120`, `edit_needs_change_right_121`, `invisible_doc_not_shared_100`, `bad_kind_or_perm_122`, `unknown_user_123`)
- **Çöpteki belge:** Belge çöpteyse ya da gizliliği dış sınırın üstüne çıktıysa bağlantı kapanır (`UNAVAIL`, 410). (`trashed_or_raised_unavailable`)
- **Parola tahmini:** 15 dakikada 10 yanlış paroladan sonra parola denenmez, PBKDF2 çalışmaz (429). (`password_guesses_throttled`, `password_throttle_window`)
- Ruling: Filigran/“yalnız görüntüle” dosyayı korumuyor — M3'te sunucu tarafı PDF filigranı yok; paylaşım penceresi filigran seçiliyken bunu açıkça söyler, `kurulum.md` 12.5 uyarır — yanlışsa: alıcı görüntülenen PDF'i kaydedebilir (M4 PDF yazıcısı gelene dek). PDF için C9'da kapatıldı, aşağıya bakın.

### C9 sunucu filigranı

Karar bekleyen C9 (`bekleyen-kararlar.md`): filigran yalnız ekrandaydı, alıcı PDF'i filigransız kaydedebiliyordu.

- Ruling: Filigranlı dış paylaşımda PDF yanıtı (`/content`) sunucuda damgalanır (`ZCL_DH_PDF_STAMP`, `ZCL_DH_SHARE_HTTP=>protect`). Alıcının tarayıcıdan kaydettiği dosyada filigran sayfa içeriğinin parçasıdır. Metin ekran katmanıyla aynıdır (`mark_text`): alıcı adresi (bağlantıda “DocHub”) · paylaşım kimliğinin başı · bitiş tarihi. İç paylaşım ve filigransız dış paylaşım değişmedi.
- Yöntem (dış kütüphane yok): **artımlı güncelleme**. Özgün baytlar değişmeden önde kalır; sonuna her sayfanın yeni sözlüğü (aynı nesne numarası), sayfanın eski içeriğini `q … Q` ile saran akışlar, yarı saydam (%18, `ExtGState`) çapraz Helvetica yazılı bir form XObject (sayfa boyutu başına bir tane), yeni xref bölümü ve `/Prev`'li trailer eklenir. `/Resources` ve `/MediaBox` sayfa ağacından kalıtılır; `/Resources` dolaylıysa sayfaya açık sözlük olarak yazılır, `XObject` adı çakışırsa `ZdhWm1`, `ZdhWm2` … kullanılır. Damgalı dosya yeniden damgalanabilir (`/Prev` zinciri izlenir).
- Sınırlar:
  - Yalnız **klasik xref tablolu** PDF damgalanır. xref akışlı (PDF 1.5+, nesne akışları; güncel Word, tarayıcı “PDF olarak kaydet”, LaTeX çıktılarının çoğu), karma (`/XRefStm`), şifreli ya da yapısı okunamayan dosyada damga yoktur: `ZDH_AUDIT`'e `WM_SKIP` (ayrıntı: `XREF_STREAM`, `ENCRYPTED`, `NO_XREF`, `NO_PAGES`, `BAD_OBJECT`, `NOT_PDF`) yazılır ve asıl dosya yalnız ekran katmanıyla gider. `ZDH_CONFIG` `SHARE_WM_STRICT = X` ise böyle bir dosya hiç verilmez (403, `WM_BLOCK`): alıcı görüntüleyici sayfasını görür, önizleme boş kalır. xref akışı ve nesne akışı (Flate) çözümü ayrı bir iştir.
  - **Damga kaldırılabilir:** artımlı güncellemede özgün sürüm dosyanın içinde durur; dosyayı eski `%%EOF`'ta kesen ya da eski sürümü çıkaran bir araç filigransız PDF'i geri alır. Damga sıradan “Farklı kaydet”e karşı korur ve sızan kopyayı alıcıya bağlar; teknik kullanıcıya karşı DRM değildir. Gerekirse sonraki adım dosyanın tam yeniden yazımıdır.
  - Resim ve Office dosyaları damgalanmaz: resimde ekran katmanı sürer, Office'te önizleme yoktur; filigranlı paylaşımda indirme zaten kapalıdır (`NODOWN`).
  - Metinde Latin-1 dışı karakterler `?` olur (WinAnsi Helvetica); en çok 120 karakter. Damga her `/content` isteğinde yeniden üretilir (önbellek yok).
- Ruling: Damgalanamayan PDF'te varsayılan, dosyayı yine göstermek ve günlüğe yazmaktır (`SHARE_WM_STRICT` boş). Neden: güncel PDF'lerin çoğu xref akışlı; katı varsayılan çoğu dış paylaşımı önizlemesiz bırakırdı. Yanlışsa: `SHARE_WM_STRICT = X` (yalnız ayar).
- Testler: `ZCL_DH_PDF_STAMP` (`one_page`, `two_pages_inherited`, `stamped_twice_chains_prev`, `xref_stream_not_stamped`, `encrypted_not_stamped`, `not_pdf`, `text_escaped`) elle kurulan küçük PDF'lerle; çıktının özgün baytlarla başladığını, kaplama akışını, yeni xref/trailer'ı (`/Prev`) ve her yeni xref kaydının `num gen obj`'yi gösterdiğini doğrular. `ZCL_DH_SHARE_HTTP` (`watermark_pdf_stamped`, `plain_share_not_stamped`, `unstampable_pdf_logged`). Burada SAP yok: abaplint ve izlemeyle doğrulandı; algoritma ayrıca aynı mantığın Python kopyasıyla ReportLab, LibreOffice ve pypdf çıktısı PDF'lerde denendi (pypdf katı okuma, poppler ile görüntüleme: filigran ve özgün içerik görünür; xref akışlı cairo çıktısı geri dönüş yoluna düştü). Sistemde 12.8'de çalıştırılmalı.

## M4: İşaretleme, tarayıcıda Office düzenleme, belge inceleme

Plan: `docs/superpowers/plans/2026-12-09-m4-isaretleme-office.md`. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Arka uç

- Ruling: OnlyOffice JWT anahtarı `ZDH_SECRET`'te SSF zarfıyla (uygulama `ZDHOO`) durur; yalnız `ZDH_OO_SECRET` raporuyla girilir (gizli alan, `ZDH_APP` 02, en az 32 karakter, denetime yalnız anahtar adı). Tablonun yetki grubu `ZDHS` kurulumda SE54'te verilir (abapGit taşımaz) — yanlışsa: SE16 şifreli veriyi gösterir.
- Ruling: İşareti yalnız sahibi değiştirir; sahibi ya da yönetici siler (131). Ekranın “benim mi” bilgisi CDS'te `IsMine` (`$session.user`) — istemcide kullanıcı kimliği yok.
- Ruling: Sürüm etiketleri son kilitli ana sürümden sayılır (nihai akışa giren v1.0 belge v0.1…v0.n ara sürümleri yazar, nihai adım v1.0'ı yazar; prototip birebir). Etiket tek yerde (`save_modified` → `zcl_dh_version=>next_label`) verilir.
- Ruling: Nihai kilit (`FINAL_LOCK`) güncellemeyi, dizin/klasör/nesneyi, teslim almayı ve yeni sürümü 129 ile kapatır; çöpe taşıma `DL` yetkisine bağlı kalır — spec içeriği kilitler, yaşam döngüsünü değil.
- Ruling: DOCX değişiklik izleme `word/document.xml` üzerinde `w:` önekli düzenli ifadelerle işlenir (iXML DOM yerine); paragraf işareti düzeltmeleri listelenmez, tümünü kabulde kaldırılır — yanlışsa: başka önek kullanan üreticide değişiklik görünmez.
- Ruling: `decideChanges`, `editOnline`, `forceSave`, `logMarkedPdf` mevcut Belge BO'sunun eylemleri; çalışma durumu `ZC_DH_DocWork` salt okunur özel varlık — ikinci bir yönetilen BO ve kilit gerekmez.
- Ruling: Karar sürümü notu Türkçe yazılır (“<n> değişiklik kabul edildi · <not>”) — yanlışsa: diğer dillerde not Türkçe görünür.
- Ruling: Yeni ileti 136 (“OnlyOffice imzası geçersiz: &1”) — planın 125–135 aralığında reddedilen JWT için ileti yoktu.
- Ruling: `editOnline` önce yetkiyi, sonra kilidi (129), sonra dosya türünü (125), OnlyOffice adresini (126) ve anahtarı (127) denetler — yetkisiz kullanıcı kurulum hakkında bir şey öğrenmez.
- Ruling: Oturum satırı eylemin içinden ikinci DB bağlantısıyla (`R/3*ZDH_OO`) yazılır — Document Server dosyayı LUW kaydedilmeden ister; geri çağırma yazımları ICF hizmet kullanıcısıyla doğrudan tablolara (`zcl_dh_version=>write`) gider, sürümü yükleyen imzalı `users` listesindeki ilk düzenleyicidir.
- Ruling: `forceSave` Document Server komut servisini eylemin etkileşim evresinden HTTP ile çağırır — yanlışsa: strict(2) bunu örtük commit sayarsa “Ara sürüm kaydet” arka plana taşınmalı (kurulumda denetleyin).
- Ruling: Koşullu dönüş kenarı (WF02 “Evet: yeni tur”) normal yolda değerlendirilir ve yeni tur açar (round+1); koşulsuz dönüş kenarları yalnız B'de izlenir.
- Ruling: Nihai adım isteği `MODIFY` ile yazar (yeni turdan sonraki ikinci nihai adım öncekinin yerini alır; geçmiş akış günlüğünde). İş açık değişiklikleri yeniden sayar (132 → X); açık düzenleyici isteği sonraki çalışmaya bırakır; hata alan istek X olur ve kendiliğinden yeniden denenmez (kurulum 13.9).
- Ruling: PDF, görsel ve Office dışı dosyalar nihai sürüme olduğu gibi kopyalanır (denetim `FINAL_NOCONV`). PDF/A için `pdf.pdfa=true` gönderilir; Document Server sürümü yok sayarsa çıktı sıradan PDF'tir — kurulumda 13.11 ile denetleyin.
- Ruling: İşaretli PDF indirmesi erişim günlüğüne `MPDF` yazar ve etkinlik raporlarında indirme sayılır.
- Ruling: ABAP Unit geliştirme ortamında çalışmadı; testler abaplint ve elle izlemeyle doğrulandı — sistemde 13.1'de çalıştırılmalı.

### Arayüz (zdh.lib, zdh.explorer, zdh.main)

- Ruling: İşaretli PDF tarayıcıda `pdf-lib` (MIT) ile üretilir; vurgu dikdörtgen, kalem SVG yolu, not ve damga 3× çözünürlükte PNG olarak gömülür. Döndürülmüş PDF sayfaları dikkate alınmaz (ertelenen küçük konu).
- Ruling: Başlık eylemlerinin görünürlüğü manifestte tanımlı “work” modelinden gelir (DocWork: dosya türü, düzenleme yetkisi, nihai kilit).
- Ruling: “Karşılaştır” Sürümler tablosunda tek seçimli tablo eylemi (FE v4 1.108'de satır içi özel düğme özel sütun parçası ister); adres `review?d=…&cmp=<VerNo>`, inceleme ekranı seçilen sürümü bir öncekiyle karşılaştırır.
- Ruling: İnceleme ekranında kararlaştırılan değişiklikler yerel olarak “Kabul edildi / Reddedildi” görünür; sunucu kararlaştırılanları yeni ara sürüme taşımaz, yeniden yüklemede yalnız açıklar listelenir (kararlar sürüm notunda).
- Ruling: “Tümünü kabul et” `Ids` boş gönderir (güncel sürümdeki tüm açık değişiklikler) — tek karardan sonra açık değişiklikler yeni ara sürüme geçer, eski kimlikler 133 verirdi.
- Ruling: “Turu tamamla” inceleme görevini onaylar; akış koşullu kenarla açık değişiklik varsa yeni tura döner. Açık düzenleyici kapatılır ve kayıt 30 sn beklenir (sonra 128).
- Ruling: OnlyOffice testlerde sahte `DocsAPI` (`test/fakeOnlyOffice/api.js`) ile çalışır; gerçek düzenleyici yalnız sistemde denenebilir.

### Prototiple karşılaştırma (M4, `#review`)

Ekran görüntüleri `#review` ile yan yana karşılaştırıldı. Düzen (başlık düğmeleri, adım çubuğu, metin kartı, değişiklik listesi, sürümler + karşılaştırma, nihai sürüm kuralları) aynıdır. Farklar:

- Ruling: Adım çubuğu akış grafiğinin adımlarını gösterir (Hukuk incelemesi, Karşı taraf görüşü, …); prototip turları adım gibi yazar (Taslak, Hukuk turu 1, …) — gerçek akışta adımlar tasarımcıdan gelir; tur numarası sürüm etiketinde görünür.
- Ruling: Yazar renkleri ilk görünme sırasıyla verilir (#5D36FF, #00A3A3, #E9730C); prototipte renkler kişiye sabittir — kalıcı kişi rengi için ayrı veri gerekirdi.
- Ertelenen küçük konu: metin kartındaki yazar renk açıklaması (lejant) ve “v0.4” sürüm çipi yok; değişiklik satırında tur bilgisi (“Hukuk turu 2”) gösterilmez.
- Prototipteki “Varsayım” şeridi (düzenleyici seçimi) kaldırıldı: seçim OnlyOffice olarak yapıldı.

### M4 son inceleme düzeltmeleri

- OnlyOffice kayıt bildirimi (callback) oturumun durumunu, süresini ve nihai kilidi denetler: kaydetme (2/6) yalnız açık bir düzenleme (T/S) oturumuyla yazılır (14.12.2026 gözden geçirmesi: oturum süresi geçmiş olsa da açık oturum kaydeder; süre yalnız dosya jetonunu sınırlar); aynı anahtarın yinelenen 2'si yeniden yazmaz (`{"error":0}`); `ZCL_DH_VERSION=>WRITE` nihai kilitte 129, yazılamazsa 133 verir.
- Ara kaydetme (forcesave) anahtar paylaşımını bozmaz: ortak anahtar sürüme göre değil belgeye göre (açık T/S oturumlar) bulunur.
- Görüntüleme (V) oturumları düzenleme kilidi sayılmaz: kendi anahtarlarını açar, kaydetmez ve teslim almayı bırakmaz.
- Ara sürümler yalnız düzenleme yetkilisine verilir; okuyucu `VersionContent`'te en son yayımlanmış (ara olmayan) sürümü alır, yoksa bulunamadı.
- `decideChanges` `VerNo` alır: ekranın gördüğü sürüm güncel değilse 133 (eski listeye karar verilmez). İnceleme ekranı her karardan sonra güncel sürüme geçer, düzenleyici kapanınca kayıt bitene dek bekleyip yeniden okur.
- İşaretli PDF sayfa dönüşünü (/Rotate 90/180/270) ve kırpma kutusunun başlangıcını hesaba katar.
- `ZDH_OO_SECRET`: varyant kaydetme kapalı (değer varyantta düz metin kalırdı); anahtarın içindeki boşluklar korunur.
- Ruling: Gezgin, okuyucu için nihai akış sırasında güncel ara sürümü göremediğinden Office/işaretleme bayraklarını v1.0'a dek kapalı tutar — okuyucu zaten düzenleyemez; inceleme altındaki sözleşmede yalnız okuyucu işaretleme yapamaz.

## M5: Gelen-giden evrak

Plan: `docs/superpowers/plans/2026-12-09-m5-evrak.md`. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Arka uç

- Ruling: Numara biçimi `REG_IN_FMT` / `REG_OUT_FMT` boşsa `GLN-{YYYY}-{NNNNNN}` / `GDN-{YYYY}-{NNNNNN}`. 138 yalnız sıra yeri (`{N…}`) olmayan biçimde verilir. Neden: yeni kurulmuş sistemde kayıt yapılabilmeli. Yanlışsa maliyeti: yok.
- Ruling: `REG_CALENDAR` bozuk ya da tanımsızsa Pazartesi–Cuma sayılır; iş günü döngüsü 60 günde durur. Neden: yanlış yazılmış takvim kaydı engellememeli. Yanlışsa: takvim düzelene dek tatiller sayılmaz.
- Ruling: Evrak BO'su `ZDH_REG` kalıcı tablolu, `with additional save`. Yönetilen oluşturma/değiştirme/silme ve kilit hazır gelir; eylemler tamponlanır ve `save_modified`'da uygulanır. Neden: yönetilen BO'da kilit kalıcı tablo ister. Yanlışsa: aynı değişiklik kümesinde oluştur+kaydet satır yazılmadan numara alırdı (ekran bunu yapmaz).
- Ruling: Belgeler ve günlük ayrı kümelerdir (`RegDoc`, `RegLog`; DCL `ZI_DH_RegVisible`), gezinme değildir. Birim ve kabinet yolları `ZI_DH_RegPath`'ten gelir. `reply` yeni taslağın anahtarını (`ZA_DH_RegKey`) döndürür. Sorumlu kişi birim izni olmadan da CH eylemlerini yapar. Taslağı kaydeden onu değiştirip silebilir.
- Ruling: Numara, klasör ve durum kayıtta (save) yazılır; eylem sonucu etkileşim evresinde okunur. Ekran her eylemden sonra kaydı yeniden okur.
- Ruling: `ZEV_IN` / `ZEV_OUT` dizin alanları aranabilir ama zorunlu değil. `RTYPE` değer listesi yok, değerleri alan adı taşır. Neden: dosya numara oluşmadan yüklenir; zorunluluğu evrak formu taşır. Yanlışsa: evrak ekranı dışından yüklenen dosyada bu değerler eksik kalabilir.
- Ruling: BO kuralları `ZCL_DH_REG` test sınıflarında sınanır (OSQL test ikizleri, CDS test ortamı). Varsayılan değer belirleme ve DCL elle izlendi. ABAP Unit geliştirme ortamında çalışmadı; testler abaplint ve izlemeyle doğrulandı, sistemde 14.1'de çalıştırılmalı.
- Ruling: `ZUI_DH_REG` ayrıca `ZI_DH_OrgText` (`OrgName`) ve `ZI_DH_FolderText` (`FolderName`) sunar. Neden: ekran yalnız evrak modeliyle çalışsın. Yanlışsa: iki değer yardımı iki serviste yinelenir.
- Ruling: Bildirim bağlantısı `registry?id=<32 hane>`. Ekran bunu tireli GUID'e çevirir; zildeki ortak `linkTarget` bu biçimi açar.
- Ruling: Giden yazının onayı (WF06) belge sayfasından elle başlatılır (`M`). **Gönder** akış sürerken 141, reddedildiyse 142 verir. Akış hiç başlatılmadıysa gönderim serbesttir. Yanlışsa: onaysız giden yazı gönderilebilir — kurum isterse türün başlatmasını `A` yapın.

### Arayüz (zdh.lib, zdh.main)

- Ruling: Gizlilik varsayılanı `ConfLevel` "1" (Kuruma özel). Planın "conf 2" değeri uygulamadaki eşlemeyle çelişiyordu (conf2 = Gizli). "Gizli" etiketi 2 ve üstünde görünür.
- Ruling: Ekran evrak verisini `ODataHttp` ile okur ve yazar (liste, KPI, belgeler, günlük, eylemler). Neden: eylem sonrası yeniden okuma ve dosya yükleme sırası tek yerde. Yanlışsa: V4 model önbelleği kullanılmaz (liste 1000 satırla sınırlı).
- Ruling: Satır seçimi adresi değiştirmez; adres yalnız bildirimden gelen `id`'yi taşır.
- Ruling: Barkod etiketi (Code 128-B, `zdh.lib`) tarayıcının yazdırma penceresinde basılır. Etiket yazıcısı sürücüsü kurulumda seçilir.
- Ruling: **Kapat** onay ister ve notu boş gönderir.
- Ruling: Sahte servis sabit tarihler ve yapay belge kimlikleri kullanır. Sahte servisten açılan dosya ana sahte belgeler arasında bulunmaz.

### Prototiple karşılaştırma (M5, `#evrak`)

Ekran görüntüleri `#evrak` ile yan yana karşılaştırıldı. Düzen aynı: başlık düğmeleri, dört KPI, sekmeli liste + detay kartı + "Havale ve cevap" zaman çizelgesi, kayıt formu. Farklar:

- Ruling: Sekmeler (Gelen / Giden / Tümü) `SegmentedButton` ile gösterilir, prototipte sekme şeridi var. İşlev aynı.
- Ruling: Detay kartında prototipteki 4 düğmeye ek olarak **Dosya ekle** ve **Kapat** var (spec §9.1 eylemleri). Taslakta **Kaydet / Düzenle / Sil** görünür.
- Ruling: İlk satırın rozeti "Havale edildi"dir; prototipte "Kaydedildi" yazar ama zaman çizelgesi havale edilmiş gösterir. Rozet durum alanından gelir.
- Prototipteki "Yayındaki karşılığı" şeridi kaldırıldı.

### M5 son inceleme düzeltmeleri

- **Numara:** yılın ilk numarasını iki oturum aynı anda alırsa ikinci oturum sayaç satırını kilitleyip sıradaki numarayı alır (eskiden 138 verirdi). Numara biçimi **Kaydet** eyleminde (etkileşimde) denetlenir.
- **Kayıt aşaması hataları:** kayıt aşamasında bir kural hatası olursa artık kısa döküm atılır ve tüm değişiklik geri alınır. Eskiden işlem başarılı görünür, evrak numarasız kalırdı. Ayrıntı ST22'de.
- **Gizlilik:** eylemler ve düzenleme/silme yetkisi birim izninin yanında gizlilik seviyesini de arar (`ZCL_DH_REG=>CAN_ACT`). Reddedilen evrak eylem sonucunda dönmez; yerel okuma DCL'i atlar, gizli alanlar böylece sızmaz.
- **Dosya ekleme:** dosya eklemek yükleme (`UP`) iznine bağlıdır; yalnız `UP` taşıyan kayıt memuru taslağına dosya ekleyebilir. **Cevap yaz** birimde giden evrak için `UP` izni ister; izin yoksa 040 verir, tamamlanamayacak taslak açılmaz.
- **Belge dizini:** kayıtta ve kayıtlı evraka dosya eklenirken bağlı belgelerin dizinine evrak no (`REGNO`), gelen evrakta cevap süresi (`DUE`), giden evrakta ilgi sayısı (`REFNO`) yazılır. Belge aramasında evrak numarasıyla bulunur. `REGNO` / `REFNO` uzunluğu 20 (numara alanıyla aynı).
- **Yeniden deneme:** yükleme ya da kayıt adımı hata verirse yeniden deneme aynı taslağı günceller. Bağlanmış dosyalar listeden düşer, yeniden yüklenmez.
- **Liste:** en yeni kayıtlar önce okunur (`CreatedAt` azalan, 1000 satır). Bildirimden açılan kayıt listede yoksa anahtarıyla ayrıca okunur.
- Ruling: Yeniden deneme düzeltmesi (taslak kimliğinin tutulması) OPA'da sınanmadı. Sahte serviste yükleme hatası üretmek için ayrı bir test kancası gerekirdi; kod izlenerek doğrulandı. Yanlışsa: ilk hatadan sonra ikinci bir taslak açılır.
- Ruling: Kayıt aşaması hatasında kısa döküm (RAP: save başarısız olamaz). Kural denetimleri etkileşimde yapıldığından yalnız beklenmeyen veri tutarsızlığında tetiklenir. Yanlışsa: kullanıcı anlaşılır ileti yerine genel bir sunucu hatası görür.
- Ruling: Yalnız eylem içeren isteklerde ek kaydetmenin (`save_modified`) çağrıldığı sistemde 14.7 ile denetlenmeli. Eylemler varlığı EML ile değiştirmez, işlemleri tampona yazar. Çağrılmazsa eylemler etkisiz kalır; düzeltmesi her eylemde `ChangedAt` güncellemesidir.

### Ertelenen küçük konular (M5)

- `ZDH_REG.REG_NO` ve `ZDH_REG_DOC.DOC_ID` üzerinde benzersiz dizin yok (veritabanı düzeyinde güvence).
- Gönderme, ilgili gelen evrakı kilitlemeden "Cevaplandı" yapar. Eşzamanlı havaleyle nadiren çakışabilir; günlük numarası `MAX+1`.
- Yeni ayın ilk eşzamanlı kayıtlarında yıl/ay klasörü yinelenebilir; her yeni klasör etkin klasör tablosunu yeniden kurar.
- Silinen taslağın yüklenmiş belgeleri yetim kalır.
- ~~BO'da ETag yok: eşzamanlı taslak düzenlemesinde son yazan kazanır.~~ Yapıldı: C10 (aşağıda).
- **Kabinete dosyala** durum denetimi yapmaz, hedef klasör yetkisini de aramaz.
- **Cevap yaz** "Cevap bekleniyor" durumunda yinelenebilir; birden çok cevap taslağı açılır.
- ASCII dışı karakterli numara biçiminde barkod etiketi hata verir.
- Etiket yazdırma penceresi tıklamadan sonra açıldığı için açılır pencere engelleyicisine takılabilir; engellenirse bildirim gösterilir.
- "Bugün" KPI'ı sistem tarihini, kayıt tarihi kullanıcının yerel tarihini (`sy-datlo`) kullanır. Gece yarısına yakın saatlerde bir gün kayabilir.

## M6: Kalite doküman yönetimi (ISO 9001)

Plan: `docs/superpowers/plans/2026-12-10-m6-kalite.md`. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Arka uç

- Ruling: `QACK_DAYS` (7) ve `QCR_FMT` (`DDT-{YYYY}-{NNNN}`) koddaki varsayılanlardır, tohum satırı yoktur (M5 `REG_*_FMT` gibi). Yanlışsa maliyeti: yok.
- Ruling: Bağlı talebi olmayan "Nihai sürüm" yayınında `ZDH_QREV` özeti boş kalır. Ekran boş özeti kullanıcının dilinde "Nihai sürüm" gösterir (`QualityModel.revSummary`). Elle yayında özet zorunlu olduğu için (son inceleme 3) boş özet yalnız bu adımdan gelir. Yanlışsa: geçmişte boş özet görünür.
- Ruling: Talep kabul ve reddi ikisinde de talep sahibine bildirim gider (153). Kabul, talebi olmayan `R` dokümana talep kimliğini bağlar. Spec yalnız reddi anar. Yanlışsa: bir fazla bildirim.
- Ruling: Revizyonlar ayrı, salt okunur `QRev` kümesidir (`QdocId` süzgeci); dağıtım `_Dist` bileşimidir. Aynı veri, daha sade izdüşüm.
- Ruling: `QDoc`/`DocPick` belge numarası taşımaz (`ZDH_DOC`'ta numara alanı yok); ekran yalnız başlığı gösterir.
- Ruling: `QDist.Who` rol/birim GUID'ini büyük harfli 32 hane onaltılık (RAW→CHAR) tutar, kişi için kullanıcı adını. `WhoText` `ZI_DH_QWho`'dan (`bintohex`) gelir. Yanlışsa: adlar boş kalır — sistemde 15.7'deki dağıtım adımıyla denetleyin.
- Ruling: `QCr` `with unmanaged save` kullanır (paylaşım örneği): satır, talep no ve yönetici bildirimi `save_modified`'da birlikte yazılır.
- Ruling: `CanEdit`/`CanDecide` `$session.user` ile süzülen [0..1] ilişkilerden gelir (`ZI_DH_QDocCh`, `ZI_DH_QDecider`). Etkinleştirmede ON koşulunda `$session` reddedilirse yol süzgecine geçilir.
- Ruling: Yayın/hatırlatma sayıları etkileşimde hesaplanır, satırlar kayıtta aynı dağıtım listesinden yazılır.
- Ruling: `W` dokümanı görme (CH) `E` izinli doküman yetkisini de sayar (`can_doc` ile aynı).
- Ruling: Kural denetimi `check_doc_action` `update`/`distribute` eylemlerini de kabul eder (W dışında her durumda, CH ile).

### Arayüz (zdh.lib, zdh.main)

- Ruling: Sahte `QDoc` prototipteki toplam onay sayılarını (118/124 …) saklı alan olarak taşır; `QAck` prototipin 8 satırı + TESTUSER'ın 2 satırı (10). Gerçek arka uç sayıları satırlardan hesaplar; ekranlar `AckTotal = QAck satır sayısı` varsaymaz.
- Ruling: Sahte servisin "bugün"ü 2026-12-04 (prototip günü); eylemler gerçek tarihi kullanır. Sahte talep numarası kiracının yıl içindeki en büyük numarası + 1.
- Ruling: `statusState(kod, tür)` tür alır: `R` doküman için Revizyonda (uyarı), talep için Reddedildi (hata).
- Ruling: "Bu yıl" (tamamlanan/reddedilen talep) karar tarihine (`DecAt`, yoksa `CreatedAt`) göre; aylık onay grafiği içinde bulunulan ay dahil son 12 ay.
- Ruling: Okuma onayı rozeti menüde **Kalite paneli** üzerindedir (prototip MENU `qpanel`'e "1" verir); sayı `IsMine` ve `Status P` (gecikenler dahil). Yanlışsa: rozet bir anahtar kayar.
- Ruling: Dört kalite ekranı ortak `QualityBase.js` taban denetleyicisini kullanır.
- Ruling: Doküman eylem düğmeleri yalnız `CanEdit` iken görünür. **Geri çek** `E` ve `R`'de görünür (prototip yalnız `E`); dağıtım listesi `CanEdit` ve durum `W` değilken düzenlenir.
- Ruling: **İncelemeye gönder** belge inceleme ekranını `d=DocId` ile açar (görev kimliği yok).
- Ruling: `ntACK` bildirimi kod ve revizyonu, `ntCR` talep no ve kodu gösterir; kabul/ret ayrımı metinde yoktur.
- Ruling: Yeni talep bildirimindeki numara kayıttan sonra yeniden okunan satırdan alınır (numara kayıtta verilir).
- Ruling: Notsuz **Reddet** sunucuya gitmez; prototipteki uyarı gösterilir ve not alanı hata durumuna geçer (sunucu da 147 ile reddeder).
- Ruling: `qcr?new=1` adresi her eşleşmede yeni talep penceresini açar; adres sonra temizlenmez (sayfa yenilenirse pencere yeniden açılır).
- Ruling: Halka grafik dilimi istenirse renk alır (`chartOptions.donut` öğe `color`); onay durum grafiği Onaylandı yeşil, Bekliyor turuncu, Gecikti kırmızı.
- Ruling (test): Panel yolculuğu inceleme takvimi satır sayısını denetlemez (gerçek yıla bağlı, birim testinde). Talep yolculuğu doküman yolculuklarından sonra çalıştığı için KPI'da yalnız 4 kutu ve Yeni=2 denetlenir; 2/1/1/1 `crKpis` birim testinde. "Yapılmamış ekran" OPA testi `effective`'e taşındı (M7'de yeniden taşınacak).
- Not (süreç): Görev 7 OPA yolculukları koddan önce yazıldı ama uygulamadan önce kırmızı çalıştırılmadı. Sonradan çıkan tek hata gerçek bir kusurdu (bildirimde boş talep no) ve düzeltildi.

### Prototiple karşılaştırma (M6, `#qpanel`, `#qdocs`, `#qcr`, `#qack`)

Ekran görüntüleri 1440 genişlikte prototiple yan yana karşılaştırıldı. Düzen aynı. Düzeltilen farklar: altı KPI kutusu karta sığmıyordu (kutu en küçük genişliği), doküman ve talep tablolarında sütunlar sıkışıp alt satıra düşüyordu (sütun genişlikleri ve alt satıra düşme eşikleri), onay durum halkası renksizdi. Kalan farklar:

- Ruling: Sekmeler (Tümü / Yürürlükte / Taslak-revizyon / Geri çekilmiş; Revizyon geçmişi / Dağıtım listesi) `SegmentedButton`; prototipte sekme şeridi. İşlev aynı.
- Ruling: Doküman tablosunda **Kategori** dar genişlikte satırın altına düşer (1440'ta detay kartıyla birlikte); prototipte sütundur.
- Ruling: Panelde "İncelemesi yaklaşan" 2'dir (prototip sabit 1 yazar); sayı veriden hesaplanır.
- "Dokümana göre" yatay çubuklarda en büyük değer altta (ECharts kategori sırası); prototipte üstte.
- Prototipteki "Yayındaki karşılığı" şeridi ve "Değişiklik talebi" not kutusu kaldırıldı.

### M6 son inceleme düzeltmeleri

- **Eski okuma onayları:** yeni revizyon yayınlanınca eski revizyonların onaylanmamış (`P`) satırları silinir; geri çekmede dokümanın tüm bekleyen onayları silinir. Rozet, "beklediğim dokümanlar" listesi ve eski revizyona onay (artık 140) böylece temizlenir; onaylanan satırlar kayıt olarak kalır. Plandaki "açık onaylar listede kalır" kararı bu yönüyle değişti.
- **Açık kalan talepler:** yayın, dokümanın bağlı olsun olmasın kabul edilmiş (`A`) tüm taleplerini "Tamamlandı" yapar. Geri çekme açık (`N`, `A`) talepleri kaldırma gerekçesiyle "Reddedildi" yapar; talep sahibine ayrıca bildirim gitmez.
- **Değişiklik özeti:** elle **Yürürlüğe al** özet ister (147; pencerede zorunlu alan). Boş özet yalnız "Nihai sürüm" adımından gelir ve "Nihai sürüm" olarak gösterilir.
- Ruling: Eski bekleyen onaylar ayrı bir "geçersiz" durumu yerine silinir. Neden: alan değer listesine yeni durum gerekmez, onaylanmamış satır okuma kaydı değildir. Yanlışsa: eski revizyonda kimin hiç onaylamadığı geçmişte görünmez (denetim günlüğü yayını tutar).
- Ruling: Geri çekmede reddedilen talep sahibine bildirim gönderilmez. Neden: kaldırma zaten dağıtım dışı bir karar; çok sayıda bildirim gürültü olur. Yanlışsa: talep sahibi reddi yalnız ekranda görür. **Değişti (C5):** artık bildirim gider (aşağıda).
- Ruling: ABAP birim testleri (`release_drops_old_pending`, `release_closes_all_accepted`, `withdraw_drops_pending_crs`) burada çalıştırılamadı; abaplint ve izlemeyle doğrulandı, sistemde 15.2'de çalıştırılmalı. Sahte servis ve arayüz testleri kırmızı → yeşil görüldü.

### Ertelenen küçük konular (M6)

- **Hatırlatma gönder** panelde herkese ve `R` dokümanda da görünür; yetkisiz kişi 040, `R` 140 alır.
- Dağıtım satırı onay sorulmadan silinir (plan "silme onaylı" der).
- `startRevision`/`reviewed`/`withdraw` eylem sonucu kayıttan önceki değerleri döndürür (ekran yeniden okuduğu için etkisiz).
- `ZI_DH_QDocCh` gizlilik seviyesini arar, `can_doc('CH')` aramaz: seviyesi düşük CH sahibi eylemi anahtarla çağırabilir.
- Yürürlük tarihi geçmiş ya da ileri olabilir; geçmiş tarih yeni onayları hemen geciktirir.
- Taslak doküman silinince talepleri yetim kalır.
- `tools/spec/__pycache__/*.pyc` depoda izleniyor.
- `qcr?new=1` sayfa yenilenince pencereyi yeniden açar.
- "Dokümana göre" yatay çubuklarda en büyük değer altta.

## Bekleyen kararların uygulanması (C3, C5, C10)

Kaynak: `docs/bekleyen-kararlar.md` bölüm C. Biçim: karar — neden — yanlışsa maliyeti.

### C3 zorlaması

Eski kural (M5): kişi evrakı, havale biriminde (`ZI_DH_UserScope`) evrak türü için `RD` ve evrakın gizlilik seviyesine yeten atamayla görür; sorumlu ve kaydeden her zaman görür.

- Ruling: Yeni görünüm `ZI_DH_UserRegApp` kişi başına tek satır verir: geçerli (`VALID_FROM`/`VALID_TO`), kilitsiz (`ZDH_USER_LOCK`) rol atamalarında `ZDH_ROLE_APP` alan `REG` satırı varsa `SeeConf` (`G`) ve `SeeAll` (`A`) rollerin birleşimi (en büyük). Hiç REG satırı yoksa kişi görünümde yoktur ve `ZI_DH_RegVisible` eski kuralı uygular (Ruling 5 geriye uyum). Satırın varlığı izindir; `VALUE` okunmaz. `zcl_dh_auth`'a dokunulmadı (orada `has_area`/`app_allowed` ayrı işte geliyor); iki yerde aynı kural varsa ileride `ZI_DH_UserRegApp` ortak kullanılabilir. Yanlışsa: REG izni yalnız I/O/H/X için tanımlanmış rolün kişisi gizli evrakı görmez hale gelir (aşağıdaki "gizli" tanımı).
- Ruling: "Gizli" = gizlilik seviyesi 2 ve üstü (ekranda "Gizli" etiketi de 2'den başlar). REG satırı olan kişi `G` olmadan 2+ evrakı birimi kapsamda olsa da görmez; atamanın gizlilik seviyesi de ayrıca aranır (`G` seviyeyi yükseltmez, yalnız kapıyı açar). Yanlışsa: `G`'yi seviye yükseltici bekleyen kurulumda seviyesi düşük atama gizliyi yine görmez.
- Ruling: `A` yalnız birim koşulunu kaldırır: türde `RD` ve atama gizlilik seviyesi yine aranır, gizli için `G` yine gerekir. `ZI_DH_RegVisible`'a ikinci bir birleşim dalı eklendi (birimsiz eşleşme, `SeeAll = 1`). Yanlışsa: `A`'yı "her şeyi görür" bekleyen kurulumda türde okuma izni olmayan kişi evrakı göremez.
- Ruling: Sorumlu kişi ve kaydeden `G`/`A`'dan bağımsız olarak kendi evrakını görmeye devam eder. Neden: havale edilen kişi işini yapabilmeli. Yanlışsa: `G`'siz sorumlu gizli evrakı görür.
- Ruling: Eylem yetkisi (`ZCL_DH_REG=>CAN_ACT`) aynı `G` kapısını uygular: REG satırı olan, `G`'si olmayan kişi 2+ evrakta eylem yapamaz (040), "listede görünmeyen evraka eylem de yapılamaz" ilkesiyle (M5 son inceleme). `A` eylem yetkisi vermez (birimde CH/UP yine gerekir). Sorumlu kişinin CH istisnası sürer. Yanlışsa: `G`'siz birim çalışanı gizli evrakı artık havale edemez.
- Ruling (test): `ltcl_visible` `ZI_DH_UserRegApp`'i ikizler (`cl_cds_test_environment` ilk düzey bağımlılık); `ltcl_reg_app` görünümü tablo ikizleriyle sınar (rollerin birleşimi, başka alan, süresi dolmuş rol, kilitli kişi); `ltcl_flow` `conf_reg_rows_no_g_040`, `conf_reg_rows_with_g_ok`. Burada çalıştırılamadı; abaplint ve izlemeyle doğrulandı (kurulum 17.1).

### C5: geri çekmede talep sahibine bildirim

- Ruling: `apply_withdraw` açık (`N`, `A`) talepleri reddederken her talep sahibine `cr_reject` ile aynı bildirimi (`CR`, ileti 153, e-posta) gönderir. Kapanmış talebe gitmez; geri çeken kişi talep sahibiyse kendine bildirim gitmez (`zcl_dh_notif=>add` kuralı). Sahte servis bildirim üretmediği için değişmedi. Test: `withdraw_notifies_requesters`. Yanlışsa: bir fazla bildirim.

### C10: ETag

- Ruling: `ZR_DH_Registry` ve `ZR_DH_QDoc` `etag master ChangedAt` (taslaksız, kalıcı tablolu BO'lar; toplam ETag yalnız taslakta gerekir). Yeni `LOCAL_LAST_CHANGED` sütunu eklenmedi: `CHANGED_AT` her eylemde (`apply_*`, `set_status`) zaten yazılıyor, yönetilen güncellemede `@Semantics.systemDateTime.lastChangedAt` ile çerçeve doldurur ve ek kayıt da ilerletir (QDoc'taki örnekle aynı). Tablo değişmediği için kurulum adımı yok. `ZR_DH_QDist` `etag dependent by _QDoc`; projeksiyonlarda `use etag`. Yanlışsa: `use etag`/`etag master` etkinleştirme hatası (kurulum 17.1) ya da dosya ekleme/kabinete dosyalama ETag'i ilerletmez (başlık alanı değiştirmedikleri için bilinçli).
- Ruling: `ODataHttp` `patch`/`del`/`post` isteğe bağlı ETag alır. PATCH/DELETE If-Match = ETag ya da `*` (eskisi gibi). POST yalnız ETag verilirse If-Match taşır: evrak ve kalite dokümanı eylemleri satırın `@odata.etag`'ini (`ODataHttp.etag`, yoksa `*`) gönderir; oluşturma, `QDoc(…)/_Dist` oluşturma ve ETag'siz varlıkların (QCr, QAck) eylemleri If-Match göndermez. Yanlışsa: Gateway bağlı eylemde If-Match'i zorunlu tutmuyorsa etkisiz; ETag'siz varlıkta `*` reddediliyorsa hiç gönderilmediği için sorun yok.
- Ruling: Evrak taslağı düzenlemesinde ilk kayıt okunan ETag'i gönderir (başkası değiştirdiyse 412, sunucu iletisi gösterilir). Yanıtın ETag'i saklanır; yeniden denemede ve kendi kaydının ardından **Kaydet ve havale et**, dosya bağlama `*` kullanır. **Hatırlat** (panel) `*` gönderir (veri değiştirmez). Yanlışsa: kendi kaydı ile kayıt eylemi arasında başkasının değişikliği fark edilmez (saniyeler).
- Ruling: Sahte servis `$metadata`'sı `Registry` ve `QDoc` kümelerinde `Core.OptimisticConcurrency` (`ChangedAt`) taşır. Sahte sunucunun ETag doğrulaması (`validateETag`) kapalı kalır: açılırsa tüm servis için katı eşitlik ister, `*`'ı ve eylem içindeki ikincil satır güncellemelerini reddeder. Sahte veride ETag olmadığından ekran `*` gönderir. Yanlışsa: 412 yolu yerelde sınanmaz (ODataHttp birim testi If-Match başlığını sınar).
- Kalan: `ZC_DH_Document` projeksiyonunda `use etag` yok (temel BO'da `etag master LocalLastChanged` var); belge ekranları `*` gönderiyor. Belge düzenleme yolları (gezgin, V4 model, Office) geniş olduğu için bu işe katılmadı. Kalite talepleri (`QCr`) ve okuma onayları (`QAck`) ETag'siz kaldı: eylemleri durum denetimiyle korunuyor.

## M7a: Yetkilendirme ekranları

Plan: `docs/superpowers/plans/2026-12-10-m7a-yetki.md`. Kurulum: `docs/kurulum.md` §18. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Yetki modeli (ZCL_DH_AUTH, CDS)

- Ruling: Eski `ZI_DH_UserScope` kullanıcıları (`ZCL_DH_DOC_ACCESS`, `ZCL_DH_WF_ASSIGN`, kalite dağıtımı) `ZI_DH_RoleCover`'a geçti; akış ve kalite önce kişinin ana birimine (`ZDH_USER`) bakar, eski rol-birim kuralı yedek kalır. Klasör izin görünümleri eski modelde kaldı. — Mevcut atamalar çalışmaya devam eder, geçerlilik ve kilit uygulanır. — Yanlışsa: klasör izinleri kapsam türünü yok sayar (M7d'de ele alınır).
- Ruling: Açıklamanın 2. adımı (hukuki kilit) her zaman "uygulanmaz"; `ZDH_DOC`'ta hukuki kilit alanı yok. — Yanlışsa: kilit nedeniyle engellenen silme açıklanmaz.
- Ruling: Karar = 1–2. adımda engel yok ve (6. adım belgeye özel izin geçti ya da 3–5'te engel yok); statik `decide( )`. Plan "ilk engel" diyordu, ama geçerli belgeye özel izin kapsamın önüne geçer (M3). — Yanlışsa: ekran ilk engeli değil `decide`'ı kullanmalı (kullanıyor).
- Ruling: Açıklama ayrıntıları kod olarak döner (`LOCKED`, `NOPERM`, `SCOPE`, `NOHOME`, `CONF`, `GRANT:V`, `FIELDS:…`), istemci çevirir.
- Ruling: `app_allowed` alanda satır yoksa `abap_undefined` döner (eski davranış); çağıranlar `has_area` ya da `<> abap_false` ile sınar.
- Ruling: Alan kısıtı en serbest kural: kişinin kuralsız bir rolü alanı serbest bırakır; `'*'` türündeki kural her türe uygulanır. CDS `ZI_DH_UserFieldRule` / `ZI_DH_MyFieldRule` ile ABAP `field_rule` aynı kuralı izler.
- Ruling: Maskeleme projeksiyonda yapılamadığı için (RAP projeksiyonu ifade almaz): `ZC_DH_DocIndex` DCL'i "maskele" ve "gizle" kurallı satırları hiç vermez; maskeli değer yeni salt okunur `ZC_DH_DocIndexMasked` (`DocIndexMasked`, belge nesne sayfasında "Masked index") ile gelir. 4 ve daha kısa değer tümüyle `****`. "Salt okunur" kuralı `ValueC`'yi özellik denetimiyle kilitler. — Ham değer sunucudan çıkmaz. — Yanlışsa: DCL'deki `is null` 7.57'de reddedilirse alan `ZR_DH_DocIndex`'e `coalesce` ile taşınır (kurulum §18.1).
- Ruling: Yalnız metin alanı (`ValueC`) maskelenir; dizin tablosu yalnız onu gösterir.

### Rol izinlerinin zorlanması

- Ruling: Rolde ilgili alanın (SHARE, REG) hiç satırı yoksa eski davranış sürer (geriye uyum).
- Ruling: Paylaşım: iç `INT`, dış e-posta `EXT`, bağlantı `LINK`, parolasız bağlantı `NOPW`, indirme izni `DL` ister (100). Rolün `MAXDAYS` sınırı her türde (iç dahil) geçerli, genel `SHARE_MAX_DAYS` yalnız dışta (eski kural). — Yanlışsa: iç paylaşım rol sınırına takılır.
- Ruling: `MAXCONF` ölçeği 1 genel / 2 kuruma özel / 3 gizli; belgenin gizlilik seviyesi (0'dan) değer − 1'i aşamaz; yalnız dış paylaşımda (102). — Yanlışsa: bir seviye kayma.
- Ruling: `FOLDER` kodu saklanır ve gösterilir, zorlanmaz (paylaşım isteğinde klasör yok). — M7d'de klasör paylaşımıyla bağlanır.
- Ruling: `REVOKE` başkasının paylaşımını yalnız hedef belgeyi görebilen kişiye iptal ettirir. Plan koşulsuz diyordu. — Yanlışsa: REVOKE'lu kişi göremediği belgenin paylaşımını iptal edemez.
- Ruling: Evrak: oluşturma `I`/`O`, havale `H`, iptal (taslak silme) `X` (040). Havale edilen sorumlu da `H` ister. `G`/`A` C3'te görünürlükte uygulanır. — Yanlışsa: REG satırı olup `H`'si olmayan sorumlu kendi evrakını havale edemez.
- Ruling: İndirme rolde `DW`, akış başlatma `WF` ister; iç paylaşımla verilen "indirebilir"/"düzenleyebilir" izni `DW` sayılır. Kurulumda `ZDH_PERM_SEED` `RD`'li her rol ve türe eksik `DW`/`WF`'yi ekler (eski davranış korunur). — Yanlışsa (tohum atlanırsa): indirme ve akış başlatma kapanır.
- Ruling: Kabinet (`CAB`) satırları saklanır ve gösterilir; zorlanması M7d. Kabinet satırının kodu kök klasör kimliğidir (tiresiz, büyük harf).

### Servis

- Ruling: Kişi kilidi taslak alt varlığı `UserLock` (`ZDH_USER_LOCK`, kişi başına 0..1); kilitle/kilidi aç düz oluştur/sil. Kilit nedeni arka uçta da zorunlu (156).
- Ruling: Özel varlıklarda (`EffAuth`, `AuthStep`) DCL yok; `ZCL_DH_Q_AUTH` yalnız kişinin kendisine ya da yöneticiye satır verir; `Uname` süzgeci yoksa boş sonuç.
- Ruling: `AuthStep` `DocNo` = belge kimliği (32 onaltılık) ya da tam başlık (büyük/küçük harf duyarsız); `ZDH_DOC`'ta belge numarası yok. Tür verilmezse belgenin türü kullanılır. — Yanlışsa: kullanıcı kimlik ya da başlık girmeli.
- Ruling: `syncFromOm` isteğe bağlı `ZCL_DH_ORG_SYNC=>RUN`'ı dinamik çağırır; yoksa 155.
- Ruling: `RoleApp`/`FieldRule` okuma herkese açık (`RolePerm` gibi), yazma yalnız yöneticiye. — Yanlışsa: rol alan kuralları OData'da herkese görünür.
- Ruling: `UserRole` DCL'i kişinin kendi satırlarını okumasına açıldı (menü uygulama izinleri istemcide `UserRole` + `RoleApp`'tan hesaplanır; yeni özel varlık yok).
- Ruling: Vekâlet (`ZR_DH_Subst`) yöneticiye açıldı (prototipte vekâleti Kullanıcılar ekranında yönetici verir).

### Arayüz

- Ruling: Sahte veri prototiple aynı: 9 rol (R01–R09), 13 birim; ağaç 19 düğüm, EN sektöründe 3 kişi. Plan 10/15 diyordu.
- Ruling: `EffAuth`/`AuthStep` sahte sonuçları `_auth.js`'te ZCL_DH_AUTH kurallarının JS kopyasıyla hesaplanır. — Yanlışsa: ABAP ve JS kuralları elle eşit tutulmalı.
- Ruling: Rol kaydı tek taslakta fark uygular (düzenle → alt satır sil/ekle/güncelle → etkinleştir); matris düzenlenirken açık taslak tutulmaz. — Yanlışsa: eşzamanlı iki yöneticide son kaydeden kazanır (ETag yine denetler).
- Ruling: Organizasyon "Bu düzeye bağlı kurallar" kartı yalnız ipucu gösterir (birim başına klasör kuralı varlığı yok; M7d).
- Ruling: "Kullanıcı ekle" yok; kişiler SAP'den eşitlenir. Organizasyon kartındaki "Kullanıcı ekle" Kullanıcılar ekranına, "Düzenle" yönetim uygulamasının birim sayfasına gider.
- Ruling: Şirket adı ve kodu `ZDH_CONFIG` `COMPANY_NAME` / `COMPANY_CODE`; yoksa kök "Şirket".
- Ruling: Yeni atama varsayılanı gizlilik 2, alt birimler dahil; "Belirli birimler" dışındaki kapsamlarda birim boş.
- Ruling: OPA testleri ekranla aynı adımda yazıldı; kırmızı ayrı koşturulmadı (ilk koşular gerçek hataları yakaladı).
- Ruling: Prototipten kalan küçük farklar bilerek bırakıldı: Organizasyon "Varsayım" şeridi bilgi tonunda (prototip uyarı); 0 kişili birimde sayaç gizli; birim kural çipleri yok (M7d). Roller sekme çubuğu dar ekranda "Daha fazla"ya taşar. Kullanıcılar'da "Ara" düğmesi yok (arama yazarken süzer), rol çipleri yerine metin. Varsayılan seçili rol ilk rol (R01; prototip R04). — Yanlışsa: görsel düzeltme, veri/izin etkisi yok.
- Ruling: Yetki analizi matris hücreleri düğme yerine tıklanabilir `ObjectStatus` (✓ yeşil, ✕ kırmızı); kapsam sütunu dar ekranda alt satıra düşmez.
- Ruling: `ZDH_PERM_SEED` raporu: RD izni olan her rol/belge türü için eksik DW ve WF satırlarını ekler (varsayılan test kipi, geri alır). İndirme ve akış başlatma artık rol izni istediği için kurulumda bir kez çalıştırılır. — Yanlışsa: indirme/akış izni olmaması gereken rollere geniş izin verir; rapor çıktısı kontrol edilip test kipinde gözden geçirilmeli.

### M7a final inceleme

- Düzeltildi: kilitli kişi belgeye özel izin (iç paylaşım) yoluyla da göremez, indiremez, düzenleyemez (`ZI_DH_DocVisible`, `ZI_DH_DocEditor`, `ZI_DH_QDocCh` izin dalları, `can_doc`).
- Düzeltildi: maskeli/gizli alan (M/H) değerleri facet'te görünmez, serbest aramada ve indeks filtresinde eşleşmez (`ZI_DH_UserMaskedField`).
- Düzeltildi: alan kuralı olan indeks değeri silinemez; var olan belgeye o alan eklenemez (040). Yeni belgenin ilk değerleri serbest.
- Düzeltildi: indirme (D) ya da düzenleme (E) izinli paylaşım için paylaşanın kendisi indirebilmeli (DW), yoksa 100.
- Düzeltildi: yönetici olmayan kişi AuthStep ile göremediği belgeyi yoklayamaz.
- Düzeltildi: yetki analizi D iznini indirme için "izinli" gösterir (`grant_allows` tek eşleme); yalnız engelli klasörlerdeki belge için 4. adım "Belge yalnız kişiye engelli klasörlerde".
- Düzeltildi: kullanıcı kilidi işlemi (`UserLock` `internal update`).
- Ruling: Evrak (REG) ve paylaşım (SHARE) izinlerinin hepsi kaldırılan role `NONE` (0) satırı yazılır; satırı hiç olmayan rol eski (tam) davranışta kalır. — Yanlışsa: "hiç izin yok" ile "ayarlanmamış" ayrımı elle satır silerek bozulabilir.
- Ruling: Rol ekranındaki uygulama izinleri (APP: ROLE, ORG, DTYPE, FLOW, AUDIT…) saklanır ama şimdilik menü öğesi açmaz; yönetim ekranları yalnız PFCG yöneticisine (ZDH_APP 02). Sunucu tarafı zorlama sonraki aşamaya bırakıldı. — Yanlışsa: bu izinli roller ekranları göremez; yönetici yetkisi verilmeli.
- Ruling: İndirme izni (DW) "İndir" eylemini ve paylaşımı denetler; önizleme belgenin baytlarını yine gönderir (önizleme için gerekli). DW bir arayüz ve denetim kaydı kontrolüdür, önizlemeden kopyayı engellemez. — Yanlışsa: indirme yasağı olan belge önizlemeden kaydedilebilir; gerekirse filigranlı/indirilemez önizleme ayrı iş.

## M7b: Sistem ekranları

Plan: `docs/superpowers/plans/2026-12-11-m7b-sistem.md`. Kurulum: `docs/kurulum.md` §19. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Arka uç

- Ruling: ABAP Unit burada çalışmaz; kırmızı = abaplint bilinmeyen tür/yöntem, yeşil = abaplint 0 (M7a gibi). — Yanlışsa: çalışma anı hataları kurulumda çıkar.
- Ruling: `MAX_FILE_MB` varsayılanı 100 kaldı (prototip 50); tohum var olan değeri ezmez. Ayarlar ekranı satır yokken `ZCL_DH_CONFIG` varsayılanını gösterir.
- Ruling: Dış adrese giden e-postada çağrı günlüğüne yalnız konu yazılır, adres yazılmaz (kişisel veri). — Yanlışsa: günlükte daha az ayrıntı.
- Ruling: `testAll` `Server` nesnesinin statik eylemi (plan `Repo.testAll` diyordu); sunucu satırları aynı nesnede `IN LOCAL MODE` yazılır.
- Ruling: `ZCL_DH_SERVER` `check` (yazmaz) ve `test` (yazar) ayrıldı; entegrasyon ekranındaki CS testi sunucu satırlarını tazelemez (RAP etkileşim evresinde doğrudan UPDATE yasak). — Yanlışsa: Depolar ekranındaki durumlar ancak orada test edilince tazelenir.
- Ruling: Entegrasyon testinde `RFC_PING` yok; ABAP RFC hedefi yalnız `RFCDES`'te varlığıyla denetlenir, HTTP hedefi yoklanır (eşzamanlı RFC örtük commit yapar, RAP'ta yasak). — Yanlışsa: RFC hedefinin gerçek erişimi SM59'da sınanır.
- Ruling: Erişim günlüğü eylemleri `DOWN`/`MPDF` → indirdi (D), diğerleri görüntüledi (V).
- Ruling: Rol ataması denetim satırının nesne türü `USERROLE`. — Yanlışsa: eski satırlardaki rol atamaları "Diğer" görünür.
- Ruling: Onay (F) akış görevi kararlarından üçüncü birleşim koluyla gelir; yazdırma (P) şu an denetlenmediği için kaynaksız. — Yanlışsa: P hiç görünmez.
- Ruling: `RepoStat`, `RepoMonth`, `RptServerMs` özel varlık (`ZCL_DH_Q_SYS`, OSQL testli `ZCL_DH_SYS_STAT`); boyut tüm sürümlerin toplamı; günler UTC. — Yanlışsa: gün sınırı yerel saatten kayar.
- Ruling: Çöp listesi özel varlık `ZC_DH_Trash` + `ZCL_DH_TRASH=>list`; yönetici tüm çöpü, diğerleri görebildiği belgeleri görür.
- Ruling: `purge` durumu `X` yapar, silme kayıt evresinde (`save_modified`); `X` listede ve eylemlerde çöp sayılır, yarım kalırsa yeniden silinebilir. Kayıt sırası sistemde doğrulanacak (kurulum §19.5). — Yanlışsa: hata yolunda belge `X`'te kalır.
- Ruling: Çöpte olmayan belgede `purge` yeni ileti 157 (plan 050 diyordu; 050 "geri yüklenebilir" anlamında).
- Ruling: `requestPurge` bildirimi ve denetimi ayrı bağlantıda hemen kaydedilir. — Yanlışsa: işlem geri alınsa da istek bildirimi kalır.
- Ruling: Bildirilecek yöneticiler `ZDH_USER` × `AUTHORITY-CHECK FOR USER ZDH_APP 02`. — Yanlışsa: `ZDH_USER`'da kaydı olmayan yönetici bildirim almaz.
- Ruling: `ZDH_TRASH_JOB` yalnız bildirir, kendiliğinden silmez.
- Ruling: Varsayılan dil yedeği yalnız sunucuda (`ZI_DH_UserLang` + `ZCL_DH_LANGUAGE`); arayüz `UserLang`'i olduğu gibi uygular. — Yanlışsa: CDS dökümü sistemde reddedilirse yedek çalışmaz (kurulum §19.1).

### Arayüz

- Ruling: Pano "İçerik sunucusu yanıt süresi" kartı son 30 günün günlük ortalaması (prototip son 24 saat saatlik). — Yanlışsa: saatlik görünüm için yeni sorgu gerekir.
- Ruling: Menüde Depolar, Ayarlar ve Denetim kabuk rotası + yönetim yolu; erişim günlüğü denetim ekranında ayrı sekme (son 200 kayıt). Prototipte yok.
- Ruling: Denetim ekranı tarih süzgecini uygular (prototip uygulamıyordu); günlük binlerce satırda tek gün okunur.
- Ruling: Depolar ekranına "Sunucu ekle / Düzenle" penceresi ve "Depo ve sunucu kayıtları" bağlantısı eklendi (prototipte yok); `ZDH_SERVER`'ı kuracak bir ekran gerekiyordu.
- Ruling: Sunucu kartları sunucu kimliğine göre sıralı (sahte veride DR önce; prototip üretim önce). — Duruma göre sıralama her testten sonra kartların yerini değiştirirdi.
- Ruling: Ayarlarda "30 gün çöp kutusunda tut" onay kutusu yerine sayı (`TRASH_DAYS`); sayılar sınırla doğrulanır.
- Ruling: Ayarlar kartları iki sütunlu (prototip gibi), kart içindeki alanlar alt alta (prototipte ikişerli yan yana). — Yalnız görünüm.
- Ruling: Denetim grafiğinde her işlem türünün sabit rengi var; kırmızı yalnız erişim reddi (önceden "Yazdırdı" da kırmızıya düşüyordu).
- Ruling: Paylaşım penceresinde varsayılan süre ayardan: 1/7/30 gün hazır seçenek, diğerleri bugün + N özel tarih; bağlantı sekmesinde 30 gün seçeneği olmadığından orada özel tarih. E-posta sekmesine "Özel tarih" seçeneği eklendi. Ayar, kurallar sonradan yüklenirse yalnız kullanıcı süreye dokunmadıysa uygulanır.
- Ruling: Sahte veri: Z4 deposu Uyarı (prototip), depo tablosu 8 satır (CS, DBTEST ve prototipin 6 deposu; ZE M7d'de), `ShareRules.DefaultDays` 7, sahte `restore` eylemi eklendi.

### Son inceleme düzeltmeleri (M7b)

- Düzeltildi: Çöp kutusu eylemleri (`restore`, `purge`, `requestPurge`) If-Match `*` gönderir (`ZR_DH_Document` `etag master`; C10). Test: `SysScreens` "çöp kutusu eylemleri If-Match * gönderir".
- Düzeltildi: Kalıcı silme belgeye bağlı paylaşımı (`ZDH_SHARE`, tür D), ilişkileri (iki yön), işaretlemeleri, takipleri, Office oturumlarını ve nihai sürüm isteklerini de siler. Evraka (`ZDH_REG_DOC`), kalite dokümanına (`ZDH_QDOC`) bağlı ya da süren (R) akışı olan belge silinmez: yeni ileti 158. Bitmiş akış örnekleri iz olarak kalır. Testler: `purge_removes_links`, `purge_linked_registry_158`, `purge_running_flow_158`.
- Düzeltildi: `ZDH_SETUP` `DEFAULT_LANG` tohumlamaz; ayarlar ekranında boş değer "SAP oturum dili". Önceden tohum tercihi olmayan herkesi Özbekçeye geçirirdi. Testler: `seed_system_defaults`, OPA ayarlar.
- Düzeltildi: `PURGE_REQ` / `TRASH_DUE` bildirimlerinin metni (4 dil) ve bağlantısı (`trash` rotası). Testler: `SharesModel` bildirim metni, `trash_due_notifies_admins`, `request_purge_notifies_admins`.
- Düzeltildi: `ZDH_TRASH_JOB` yalnız süresi o gün dolan belgeyi bir kez bildirir. Test: `trash_due_not_repeated`. — Yanlışsa: iş bir gün çalışmazsa o günün belgeleri bildirilmez (ekranda "0 gün" görünür).
- Düzeltildi: Kalıcı silme eylem yetkisi yöneticiye görünürlükten bağımsız açık (yönetici çöpteki her belgeyi görür ve bildirim alır). Test: `purge_admin_deletes` (belge yöneticiye görünür değil).
- Düzeltildi: HTTP yoklaması 5 sn zaman aşımı (`ZCL_DH_HTTP_PROBE=>gc_timeout`). Birim testi yok (gerçek ICM istemcisi); kurulumda sınanır.
- Düzeltildi: Entegrasyon testinde yalnız 2xx/3xx başarı (401/404 hata). Test: `int_test_http_401_error`.
- Düzeltildi: Paylaşım varsayılan süresi en uzun süreyi aşmaz. Test: `rules_default_days_capped`.

## Kapsam kararı (13.12.2026)

Kullanıcı kararı: "Her şey içinde olsun". Prototipte "Birinci aşama" yazan ama tasarıma girmemiş üç özellik (e-posta kutusundan içe aktarma, CSV ile toplu içe aktarma, giden yazı şablonları) ve hukuki kilit kapsama alındı. Sıra: M7c → M7d → **M8** (bu dört özellik) → temizlik ve toplu kurulum listesi. M8 kendi planı, TDD'si, son incelemesi ve raporuyla yürür.

## M7c: Belge türleri ve kabinet şablonları

Plan: `docs/superpowers/plans/2026-12-13-m7c-tur-sablon.md`. Kurulum: `docs/kurulum.md` §20. Uygulama sırasında verilen kararlar (biçim: karar — neden — yanlışsa maliyeti):

### Arka uç

- Ruling: Bildirim bayrakları "kapat" anlamında (`MUTE_ASSIGN`, `MUTE_SLA`; boş = e-posta gider). — Kurulumdan sonra var olan türlerde boş alan e-postayı sessizce kesmesin. Ekran tersine çevirir.
- Ruling: İleti 158 üretici tanımına (`t02_common.py`) taşındı; önce yalnız XML'e elle eklenmişti ve yeniden üretimde siliniyordu.
- Ruling: Şablonun klasör sayısı `ZI_DH_CabTplFolders` ilişkisiyle (`count(*)`, `group by`). — Yanlışsa: sistemde CDS reddederse alan hesaplanmış alana çevrilir (kurulum §20.1).
- Ruling: `suggestFields` parametresi `ZA_DH_SapObj { SapObj, Doctype }`; var olan alanlar sunucuda etkin `ZDH_DTFLD`'den, taslakta eklenenler ekranda süzülür. — Yanlışsa: taslakta eklenen alan bir kez daha önerilir.
- Ruling: Şablon denetim iletileri sunucuda oturum dilinde üretilir (`ZA_DH_TplIssue { Level, Message }`); ekran çevirmez.
- Ruling: `ZC_DH_CabinetTplTx` yapılandırma görünümü olarak herkese okunur (rol metinleri gibi); yazma yöneticide.
- Ruling: `RET_START`, `LEGAL_BASIS`, `MAX_VERSIONS`, `HOLD_ALLOWED` saklanır ama uygulanmaz (kurulum §20.3). — Eski sürüm silmek geri alınamaz; hukuki kilit M8'de.
- Ruling: **İndeksleri yeniden oluştur** düğmesi işi başlatmaz, gece işini bildirir (prototip iletisi). — Yanlışsa: SM36 adımı unutulursa yenileme olmaz.

### Arayüz

- Ruling: Belge türleri ve Kabinet şablonları ayrı ekranlar (rota `doctypes`, `cabtpl`); menü öğesinin Fiori Elements sekmeleri kalktı, değer listeleri başlıktaki **Seçim listeleri** düğmesiyle açılır ve menüde aynı öğeyi seçili tutar (`also`).
- Ruling: Belge türü listesi belge sayısına göre azalan sıralı (prototipte varsayılan ZFI_INV, en büyük tür). — Yanlışsa: yalnız sıra farkı.
- Ruling: Alan tablosuna **kaldır**, şablon kartına ad/açıklama alanları ve **düzeyi kaldır** eklendi; şablonda **Veri kaynağı** düzenlenebilir (prototipte salt okunur). — Eklenen öneri ve yeni şablon geri alınabilsin, adlandırılabilsin.
- Ruling: Kayıt hatasında ekran girilen değerleri tutar; sunucudaki kayıt değişmez, taslak atılır (OPA `doctype_save_error_keeps_values`).
- Ruling: Saklama süresi yalnız yıl değiştiyse yazılır; 12'nin katı olmayan ay değeri korunur.
- Ruling: **Doğrula**, **Yayınla** ve **Kopyala** önce kaydedilmemiş değişikliği kaydeder; eylemler etkin kayıtta çalışır. — Yanlışsa: geçersiz kalıp kaydedilmiş olur (yayınlanmaz).
- Ruling: **Yeni şablon** pencere açmaz; kod `T` + zaman damgası, ad şablon kartında düzenlenir.
- Ruling: Şablon seçilince düzey 1 seçili (prototip 3. düzeyi seçiyordu).
- Ruling: Alan türü gösterimi C→CHAR, N→NUMC, D→DATS; prototipteki CURR/CUKY ayrımı yok.
- Ruling: Sahte veri: prototipin 9 belge türü ve K1–K4 şablonları; FINANCE örnek şablonu kalktı; "SAP'den alan öner" sahte veride BKPF, VBAK, PREL için sabit liste.

### Son inceleme düzeltmeleri

- Silinip aynı teknik adla yeniden eklenen indeks alanı silme + oluşturma değil, güncelleme olarak kaydedilir (`TypeModel.fieldOps` → `readd`).
- Yeni düzeyin sırası etkin kayıttaki en büyük sıradan da büyük olur; silinmiş düzeyin sırası aynı kayıtta yeniden kullanılmaz (`TypeModel.nextSeq`).
- İndeks yenileme (`ZCL_DH_INDEX_REBUILD`) ZDH_INDEX'i paket paket okur (varsayılan 5000), gece işi her paketten sonra kaydeder.
- Ruling: Yayınlandıktan sonra düzeyler değişirse **Yayın tarihi** silinmez. RAP'ta düzey değişikliği kökün belirleyicisini tetiklemez; ek kayıt (save_modified) içinde kök satırı yazmak yönetilen kaydın sırasına bağlı ve doğrulanamıyor. Bunun yerine **M7d'de klasör açılışı şablon kurallarını (`ZCL_DH_CAB_TPL=>check`) etkin düzeyler üzerinde yeniden çalıştırır** ve sorun varsa klasörü açmaz. — Yanlışsa: ekranda "yayınlandı" görünen şablon sonradan bozulmuş olabilir; klasör açılışı yine engellenir.


## M7d: Belge gezgini, Kabinetler, Belge yükle

Plan: `docs/superpowers/plans/2026-12-13-m7d-gezgin-kabinet-yukleme.md`. Kurulum: `docs/kurulum.md` §21.

### Planın kapsam kararları (özet)

- Ekranlar `explorer`, `cabinets` rotalarında serbest görünüm. Menü ve üst çubuk araması gezgine gider; arama metni `?q=` ile taşınır. Eski FE liste raporu (`docs`) yer imleri için kalır. `zdh.cabinet` menüden çıktı; dosyaları temizlikte kaldırılır.
- Belge durumu `D` (Taslak). Taslakta akış başlamaz; belge detayında **Arşivle** `D` → `A` yapar ve otomatik akışı başlatır. Görüntü durumu öncelik sırasıyla: Taslak, Akışta, Reddedildi, Arşivlendi. "İmzalı" süzgeçte durur, hiçbir belge eşleşmez (e-imza planlı).
- Arama yeni alanlar (depo, SAP nesnesi, birim yolu, biçim, boyut, kaynak, klasör adı) ve işleçler (`EQ NE GT LT GE LE CP BT`) aldı. Sayı ve tarih kullanıcı biçiminden (`2.840.000`, `1,5`, `01.12.2026`) istemcide çevrilir; koşullar VE ile birleşir.
- Kayıtlı arama `ZDH_SAVED_SRCH`, iş nesnesi `SavedSearch` (`ZUI_DH_COLLAB`): kişi yalnız kendi aramasını ekler/siler; paylaşılan aramalar herkese görünür.
- Toplu indirme en çok 50 belge ya da 200 MB. Okunamayan belge atlanır, ZIP'e `HATALAR.txt` eklenir.
- Klasör `LVL_SEQ`, `META`, `NO_INHERIT` aldı. Kullanıcıya açık ağaç `ZC_DH_CabFolder`, özel varlık olarak (rol bitlerinin VEYA'sı CDS'te yapılamıyor).
- Kabinet izinleri V/C/U/A/X `ZCL_DH_CAB_AUTH` ile uygulanır (bekleyen kararlar C4). Taşı ve Yeni kabinet yönetici işi.
- Klasör kuralının rol kolu `ZI_DH_RoleCover` ile: geçerlilik, kilit ve kapsam türü uygulanır (M7a satır 535).
- Şablondan klasör açılışı şablon denetimini yeniden çalıştırır (M7c Son inceleme). `OPEN_MODE = 'S'` yok; klasörler elle açılır.
- Otomatik bağlantı: SAP eşleşmeli düzeydeki klasör, üst verisinin ilk alan değerini indekste taşıyan belgeleri de listeler. Belge tek kopya, `ZDH_FOLDER_DOC` satırı yazılmaz.
- Klasör paylaşımı süresizdir (klasör kuralı); belge paylaşım penceresi kullanılmaz.
- Belge yükle: SAP'den doldurma (`ZCL_DH_SAP_FILL`, `S_TABU_NAM`), gizlilik 1–4, akışı başlat, taslak. Barkodlu tarama kartı bilgi penceresi açar (geç arşivleme ikinci aşama).

### Uygulama sırasında verilen kararlar

Biçim: karar — neden — yanlışsa maliyeti.

- Ruling: görünürlük testi ZCL_DH_CAB_AUTH=>visible_folders'ta (hidden_without_v); sorgu sağlayıcısı io_request ile birim testlenemiyor, yalnız ona bağlanır — yanlışsa: sağlayıcı eşleme hatası testsiz kalır.
- Ruling: expired_role_ignored yerine no_cover_no_bits — geçerlilik/kilit ZI_DH_RoleCover'da; test görünümü çift alır — yanlışsa: yok (görünüm M7a'da test edildi).
- Ruling: gizli klasörün altı da gizli (ağaç kökten yürünür) — ağaçta asılı düğüm olmasın; belge görünürlüğü yine klasör başına — yanlışsa: üstü engelli ama kendisi izinli klasör ağaçta görünmez (belgeleri gezginde görünür).
- Ruling: DocCount yalnız doğrudan bağlı ve kişinin görebildiği belgeler; otomatik bağlantılar sayılmaz — yanlışsa: ağaç sayacı sözleşme klasöründe tablodan az gösterir.
- Ruling: CabFolder'a TplName, LvlName, SapMatch, DynAuth eklendi (ekran için) — yanlışsa: yok.
- Ruling: 169 (klasör boş değil) eklenmedi; var olan 041 kullanıldı — aynı anlam, ikinci ileti çift bakım — yanlışsa yalnız ileti metni değişir.
- Ruling: Klasör META'sı üst düzeylerin değerlerini de taşır (birikimli JSON) — alt düzey kalıbı {üst alan} kullanabilir, otomatik bağlama tek okumayla — yanlışsa META boyutu büyür, veri göçü yok.
- Ruling: Testler plan_* yöntemlerinde; işleyici planı MODIFY ENTITIES ile uygular, DocFolder validateFolder ince sarmalayıcı (allowed(...,'U') CAB_AUTH testinde) — işleyici ABAP Unit'le sınanmadı — yanlışsa hata ilk kurulumda görülür.
- Ruling: Kabinet eylemleri static action ( authorization : none ); izin içeride (V/C/U/A/X) — genel yetki yöneticiye özel olduğundan — yanlışsa söz dizimi aktivasyonda düzeltilir.
- Ruling: Klasör takibi bildirimi FOLLOW türü, alt tür FOLDER (yeni alan değeri yok) — yanlışsa yalnız metin anahtarı.
- Ruling: Yeni klasörün Code'u adın ilk 40 karakteri; ad kullanıcı dilinde FolderTx — yanlışsa diğer dillerde code görünür.
- Ruling: Arama durumu verilmezse A ve D (taslak) birlikte gelir; FE liste raporunun varsayılan süzgeci A kalır — gezgin taslağı da göstermeli — yanlışsa gösterge sayıları taslağı da sayar.
- Ruling: Taslak olmayan belgeyi arşivleme yeni ileti 171; eylem örnek özelliğiyle yalnız D'de etkin — plan iletiyi belirtmemişti — yanlışsa yalnız metin.
- Ruling: Tarih koşulu YYYYMMDD ve eski YYYY-AA-GG biçimini kabul eder — geriye uyum — maliyeti yok.
- Ruling: Kayıtlı aramada ad boşsa 168 (&1 = Name), ölçüt 4000 üstü 011 — mevcut iletiler — yanlışsa yalnız metin.
- Ruling: Document testlerinde given_scope kişiye c_folder kabinetinde varsayılan 31 bit verir (Task 2 validateFolder'ın sonucu); folder_link_needs_u yalnız V ile 166 bekler.
- Ruling: Arşivlenen taslakta akış kayıtta belge ve indeks tablodan okunarak başlar; denetim kaydı ARCHIVE (RESTORE değil).
- Ruling: "Navoi" serbest metin sayısı 2 (brief 3 tahmin ediyordu; prototip süzgeci 2 sayar) — prototip süzgeciyle sabitlendi; ayrıca yalnız indekste geçen değer testi (szl-2026-0141 → 4) eklendi — yanlışsa: test sayısı değişir, davranış değişmez.
- Ruling: "Sözleşmeler kökü 35" prototip ağaç sayacıdır (doğrudan sayıların toplamı, aynı belge birden çok sözleşmede); arama tek kopya verdiği için listede ayrık belge sayısı gelir. Test ikisini ayrı doğrular — yanlışsa: kabinet ekranında "Belgeler (n)" prototipteki 35 yerine ayrık sayıyı gösterir.
- Ruling: Otomatik bağlantı için sahte veride sözleşme klasörlerinin Faturalar'ındaki faturalara "Sözleşme no" (ZZ_CTRNO) indeks satırı eklenir; aynı fatura birden çok sözleşmedeyse ilk sözleşme yazılır. ZFI_INV tür tanımına alan eklenmez (M7c ekran sayıları değişmesin) — yanlışsa: sahte veride tür tanımında olmayan indeks satırı var.
- Ruling: Sahte sunucunun $filter ayrıştırıcısı dize değerinde " kabul etmiyor; IndexFilter JSON'u için zdh.main test/middleware/siblingApps.js SearchResult isteğinde " → ″ çevirir, sahte işleyici geri çevirir. Yalnız düz GET (ODataHttp) isteklerinde çalışır, $batch içinde değil — yanlışsa: gezgin $batch ile okursa sahtede koşul süzgeci hata verir (sistemde sorun yok).
- Ruling: Sahte "Sorumlu birim" üst verisi birim kodu (EN-SA) taşır (sunucu ZDH_ORG.CODE ile eşler); ekran yolu gösterir. Sahte kullanıcı yönetici: tüm klasörlerde Perms 31. Sahte openChild şablon denetimini yeniden çalıştırmaz (sunucu testleri kapsar) — yanlışsa: bozuk şablonla sahtede klasör açılır.
- Ruling: Sahte Source tüm prototip belgelerinde S (hepsinin DocObject satırı var, ZLG_CTR'nin ZDH_CTR'si dahil); sunucu kuralı değişmedi — yanlışsa: DocHub sözleşme kaydı SAP kaynağı görünür.
- Ruling: zdh.main OPA'daki iki "SearchResult 3 satır" doğrulaması (FE docs listesi) 56 yeni belgeyle değişir; Task 5 bu testleri gezgin rotasına göre yeniden yazar, Task 4'te zdh.main karma çalıştırılmadı (brief yalnız node testleri ve lint:abap ister).
- Ruling: varsayılan koşul satırı WRBTR ">" ve "Koşul ekle" LIFNR "=" (prototipin "Tutar >" / "Satıcı =") — alan yoksa ilk aranabilir alan — yanlışsa: varsayılan satır başka alanla açılır.
- Ruling: "1.5" gibi tek noktalı sayı belirsiz sayılır, satır kırmızı — kullanıcı biçimi nokta binlik, virgül ondalık — yanlışsa: noktalı ondalık yazan kullanıcı uyarı görür.
- Ruling: sahte veride gezgin sayımı 59 (56 prototip belgesi + 3 eski satır) — eski OPA satırları korunur — yanlışsa: yalnız test sayısı.
- Ruling: "İmzalı" (S) süzgeçte durur, hiçbir belge eşleşmez (plan Ruling 2) — yanlışsa: süzgeç boş döner.
- Ruling: üst çubuk araması (?q=) yeni aramadır; önceki süzgeç ve koşulları temizler — prototipte genel arama yalnız metinle açar — yanlışsa: kullanıcının önceki süzgeci aramada kaybolur.
- Ruling: eski opaTests'teki "belge gezginine dönünce varsayılan süzgeç" senaryosu FE listesini (#…&/docs) doğrudan açar; menü artık gezgine gider — FE kapsamı korunur — yanlışsa: yalnız test yolu.
- Ruling: SZL-2026-0141 yetki kartı 5 satır (planın OPA'sında 4): sahte veride 3 CAB rolü + EPETROVA klasör ACL'si + dinamik satır — prototipin sabit 4 satırı değil, veriden — yanlışsa: yalnız test sayısı.
- Ruling: "Taşı" mevcut örnek eylemi Folder(<id>)/move'u çağırır (yönetici); sahte metadata'ya move eklendi, hedef ağacı aynı kabinetle ve taşınan klasörün altı dışıyla sınırlı — yanlışsa: kabinetler arası taşıma ekrandan yapılamaz.
- Ruling: "Paylaş" ve "Ekle" aynı pencereyi açar (kişi ya da rol, izin Görüntüle ya da Engelli) → grantFolder; bitiş tarihi yok (plan Ruling 11) — yanlışsa: süreli klasör paylaşımı yok.
- Ruling: upload rotası "upload:?query:" oldu; ?folder= okunması Task 7'de — yanlışsa: Task 7'ye kadar hedef klasör seçili gelmez.
- Ruling: Task 5 commit'i cb* i18n metinlerini de taşıdı (üretici eski anahtarları silmiyor) — zararsız — yanlışsa: yok.
- Ruling: SAP'den doldurma anahtarı tabloya alan adıyla eşlenir (türün SAP nesnesi tablosu temel) — farklı anahtarlı tablo atlanır, yanlış satır okunmaz; her okuma S_TABU_NAM 03 ile — yanlışsa: bazı alanlar boş kalır, kullanıcı elle doldurur.
- Ruling: belge yükü (ConfLevel/Status/_Objects) testleri DocService değil UploadFlow'da — yük orada kuruluyor — yanlışsa: yalnızca test yeri.
- Ruling: Status yalnızca taslakta 'D' gönderilir; arşivle varsayılan durumu sunucuya bırakır — yanlışsa: sunucu varsayılanı farklıysa belge taslak dışı bir durumda açılır.
- Ruling: barkod kartı bilgi penceresi açar (tarama istasyonu yönetimi kapsam dışı) — yanlışsa: prototipteki kuyruk ekranı eksik kalır.
- Ruling: "Gizli" İngilizcede "Confidential" — gizlilik seviyesi standardı — yanlışsa: yalnızca metin.
- Ruling: mock'a DocumentType/_Folders ve _Objects gezinmeleri eklendi — derin eklemeyi sahte sunucu da kabul etsin — yanlışsa: yalnızca demo.
- Ruling: zdh.lib Uploader'a filesChanged olayı eklendi (adım göstergesi için) — yanlışsa: ek, geriye uyumlu.
- Ruling: akış adları DocService.flowNames ile okunur, wf servisi yoksa/okunamazsa boş harita — yükleme akışsız sürer — yanlışsa: akış adı yerine kimlik görünür.
- Ruling: effectiveHash "#" olmadan döner (mevcut reviewHash ve navigate kalıbı, navigate "#" ekler) — plan "#…" yazmıştı — yanlışsa: yalnızca imza farkı.
- Ruling: ZCL_DH_Q_AUTH find_doc tireli OData kimliğini de kabul eder (Ruling 14'ün "doğrulanmazsa" kolu: kimlik 32 onaltılık değil 8-4-4-4-12 geliyordu) + test query_step_docid_with_dashes (SAP dışında çalışmaz) — yanlışsa: belge detayından gelen test "Belge bulunamadı" der.
- Ruling: effectiveHash testi yeni DocActions.qunit.js yerine mevcut DocMarkup.qunit.js "DocActions inceleme bağlantıları" modülüne eklendi (reviewHash testleri orada) — yanlışsa: yalnızca dosya yeri.
- Ruling: explorer sahte verisine taslak belge d6 eklendi (Arşivle OPA'sı için); explorer testleri uygulamadan önce yazıldı ama RED koşusu yalnızca zdh.main OPA için izlendi — yanlışsa: explorer testlerinin kendiliğinden geçme ihtimali (Arşivle düğmesi yeni olduğundan düşük).

### Son inceleme düzeltmeleri

Düzeltilenler:
- Klasör yetkileri kartı SAP'de boş kalıyordu: CabFolderAcl / CabRolePerm artık klasör ve üstleri için FolderId, kabinet için RootId süzgeciyle okunur (sahte sunucu da süzgeçsiz okumada boş döner).
- Takip et isteğine Uname eklendi (sunucu yalnız kendi takibini kabul eder).
- Klasör süzgeçli arama V hakkı olmayan ya da engelli klasörü ve altını dolaşmaz (ZCL_DH_SEARCH).
- allowed(): izin biti olsa da engelli (D) klasörde hak verilmez (ZCL_DH_CAB_AUTH).
- Klasör silme: takip satırlarını etkileşim evresinde silmez; kök klasörü yalnız yönetici siler.
- Paylaş: yönetici olmayan kişi listeyi okuyamadığında kullanıcı adı / rol kodu yazılabilir; iletişim kutusunda kuralın yalnız üstten gelen kısıtlamayı kaldırdığı yazar.
- Yetki satırından kaldırma (yalnız bu klasörün kendi kuralı) ve boş klasörü silme düğmeleri.
- Gezgin sayı koşulu bozuk binlik gruplamayı ("1.234.56", "12.34") geçersiz sayar.

Kararlar:
- Ruling: V hakkı belge görünürlüğünü değil yalnızca ağacı ve klasör süzgeçli aramayı yönetir; belge görünürlüğü kapsamdan gelir — yanlışsa: klasör gizliliği bekleyen kurum belge düzeyinde sızıntı görür.
- Ruling: "Paylaş" (A kuralı) tek başına yetki vermez, yalnızca üstten gelen D engelini kaldırır; ipucu metni eklendi — yanlışsa: paylaşımın erişim açması beklenir, güvenlik modeli değişir.

Ertelenenler: SAP'den doldurmada ALPHA/negatif/başlangıç tarihi; DocCount çöpü sayıyor; $orderby yok sayılıyor; bilinmeyen sorumlu birim sessiz; grantFolder girdi doğrulaması; STRING sütunlu FOR ALL ENTRIES (kurulumda izlenecek); tek dilli klasör adları; tümü başarısızken draftDone, taslakta akış başlatma, 168'de sabit 'Name'; RoleName ana serviste yok (rol seçenekleri kodla görünür).

## M8: Hukuki kilit, giden yazı şablonları, CSV ve e-posta içe aktarma

Spec: `docs/superpowers/specs/2026-12-14-m8-yakalama-giden-yazi-hukuki-kilit-design.md`. Plan: `docs/superpowers/plans/2026-12-14-m8-yakalama-giden-yazi-hukuki-kilit.md`. Kurulum: `docs/kurulum.md` §22.

### Kapsam

- Ruling: M8 için spec yoktu; tasarımı bu oturum yazdı (docs/superpowers/specs/2026-12-14-m8-…-design.md), kullanıcının "Her şey içinde olsun" kararı ve "durmadan devam" talimatıyla — ekransız özellikler mevcut ekranlara yerleştirildi — yanlışsa: yerleşim/kapsam kullanıcı incelemesinde değişir.

### Hukuki kilit (arka uç)

- Ruling: trash_job_skips_held ve retention_skips_held ltcl_hold yerine ZCL_DH_TRASH / ZCL_DH_RETENTION test sınıflarına yazıldı (çift kurulumları orada) — yanlışsa: yalnız dosya yeri.
- Ruling: çöp kutusu ve saklama işleri kendiliğinden silmez, yalnız bildirir; "atlanır" = kilitli belge TRASH_DUE/RET_DUE bildirimi almaz; silme yolu purge ve request_purge 172 ile reddeder; moveToTrash da 172 — yanlışsa: kilitli belgenin çöpe atılabilmesi beklenseydi kullanıcı çöpe atamaz.
- Ruling: releaseHold HoldReason/HoldBy/HoldAt'i kaldırmanın gerekçesi, kişisi ve zamanıyla günceller (kilit koyma bilgisi denetim kaydında, HOLD) — yanlışsa: belge üzerinde son kilidin gerekçesi görünmez, denetimden okunur.
- Ruling: placeHold/releaseHold yetki denetimi okuma yetkisi ya da yönetici; asıl izin (yönetici ya da APP/HOLD) ZCL_DH_HOLD'da 040 ile — yanlışsa: düğme izinsiz kişide de etkin görünür, basınca 040.
- Ruling: ABAP Unit SAP dışında çalışmaz; RED/GREEN kanıtı abaplint (sınıf yokken hata, şimdi 0) — testler kurulumda SE80/ADT'de koşulur.

### Hukuki kilit (arayüz)

- Ruling: gezgin belge detayında çöpe atma eylemi yok; explorer OPA'sındaki "çöpe at 172" adımı yerine sahte moveToTrash/purge 172 verir, OPA koy/çip/kaldır akışını sınar — yanlışsa: 172'nin arayüzdeki görünümü (MessageBox) testsiz.
- Ruling: placeHold başlık eylemi Hold değilken herkese görünür; izinsiz kişide basınca 040 (izin arka uçta) — yanlışsa: izinsiz kişi işe yaramayan düğme görür; düzeltme bir HoldAllowed alanı.
- Ruling: 10 başlık eyleminde (teslim alınmış belge) placeHold taşma menüsüne düşer; OPA eylem listesi yalnız araç çubuğundakileri sayar, o listede placeHold yok — yanlışsa: yalnız test beklentisi (1440 px genişliğe bağlı).
- Ruling: çöp kutusu ekranına kilit çipi eklenmedi: kilitli belge çöpe atılamaz (172), çöpte kilitli belge oluşmaz — yanlışsa: çöpteyken kilit konan belge (arka uç izin veriyor) çöpte çipsiz görünür.
- Ruling: sahte sunucu türün kilit iznini (173) denetlemez (tür verisinde HoldAllowed yok) — yanlışsa: yalnız yerel sahte davranış.

### Giden yazı şablonu ve doldurma

- Ruling: setChanged belirleyicisi yerine @Semantics.user.lastChangedBy / systemDateTime.lastChangedAt (yönetilen RAP alanları kendisi doldurur) — yanlışsa: ChangedBy/At boş kalır; düzeltme bir belirleyici.
- Ruling: LetterTemplate taslaksız yönetilen iş nesnesi (ekran ODataHttp ile doğrudan yazar), ZC_DH_LetterTpl check-dcl PUBLIC_CONFIG'e gerekçeyle eklendi — yanlışsa: şablon adları herkesçe okunur (tasarım gereği).
- Ruling: check_file ad (168 Name), içerik/dosya adı boş (168 Content), uzantı (002, uzantıyla), boyut 2 MB (003) sırasıyla denetler; ABAP Unit SAP dışında koşmaz, RED/GREEN abaplint ile (check_file yokken hata) — yanlışsa: ileti sırası farkı.
- Ruling: LetterFill.fill Blob türünü kendisi verir (JSZip 2.x mimeType'ı yok sayıyor, test RED'de yakaladı); DOCX değilse (word/document.xml yok) Error — yanlışsa: yok.

### Evrak ekranında şablondan giden yazı

- Ruling: Mock attach cannot see the main service, so RegDoc FileName stays empty in the mock; the OPA checks the posted Document body (file name "<GDN no> <subject>.docx", document.xml holds the number and recipient, no "{{" left) instead of the registry file list — the real backend fills FileName from the version — cost if wrong: file list name untested in the mock.
- Ruling: The letter is attached via the existing _upload path after register; it becomes the main document only when the user attached no files first (existing bMain rule), and the hint says "attached to the record" — cost if wrong: users expecting the letter as main document must reorder.
- Ruling: If filling fails after register, the record stays registered without the letter and the error is shown — register is not rolled back — cost if wrong: user re-attaches manually.
- Ruling: Sample templates are built by a dependency-free STORE zip writer (ui/scripts/mini-docx.mjs), not JSZip in node (not installed) — cost if wrong: none at runtime; mock-only.
- Ruling: Template list reads without Content ($select); Content is fetched per use/download; base64url normalized on read — cost if wrong: none.

### CSV ile toplu içe aktarma

- Ruling: ValueFormat.date returns YYYY-MM-DD (server index validator format), not the explorer's YYYYMMDD filter format — cost if wrong: date index values rejected by the server.
- Ruling: plan reports only the first blocking error per row (key+args, translated in the controller); unknown-type-column warnings are per row and only when the value is non-empty — cost if wrong: users fix errors one at a time.
- Ruling: CSV import never starts manually-started (WF_START M) flows; auto flows start server-side; draft rows start none — cost if wrong: users start manual flows per document.
- Ruling: Birim matches Org.Code case-insensitively (Org codes in the mock are sector codes such as EN) — cost if wrong: none.
- Ruling: UI verified by a Playwright smoke run against the zdh.main mock (no zdh.upload OPA exists; plan names only unit tests) — cost if wrong: dialog regressions caught only by the final review.

### E-posta kuyruğu (arka uç)

- Ruling: ZCL_DH_MAIL_STORE mark_imported/discard validate (175) and return the new state; the RAP action writes it (managed internal update), because the action runs in the interaction phase where direct DB writes are not allowed — cost if wrong: none; tests cover the transition.
- Ruling: receive( ) wraps match_rule + store and logs MAILIN W when no rule matches; the SO50 exit returns gc_continue then so other exits can still process the mail — cost if wrong: unmatched mail may be processed by another exit.
- Ruling: when no attachment survives the file rules, the body becomes the single attachment (spec says "when there is no attachment"); the body attachment is not checked against the file rules at intake — the document type's formats must allow html/txt to import it (kurulum note) — cost if wrong: a body-only mail fails at upload until the admin allows html/txt.
- Ruling: the address is stored as typed; matching lower-cases both sides and strips display names — cost if wrong: none.
- Ruling: ZCL_DH_MAIL_INBOUND is excluded from abaplint (abaplint.json global.exclude) because the dependency set lacks IF_INBOUND_EXIT_BCS; the class is written to the SAP signature (create_instance/process_inbound, io_sreq, e_retcode) and must be checked at activation — cost if wrong: activation error in the exit only; the queue and UI are unaffected.
- Ruling: MailAttachment.Content is always exposed (no virtual-element trick); clients use $select without Content for lists — cost if wrong: a careless client reads large lists.
- Ruling: MailRule is an admin draft BO built with rap.gen (zdh.admin list/object page); it is reached from a new "E-posta kuralları" button on the Integrations screen, not a new menu item (menu stays at prototype parity) — cost if wrong: one extra click.
- Ruling: MailInbox actions use instance authorization (visible via ZI_DH_MailVisible or admin, else 040) because DCL does not guard modifications — cost if wrong: none.

### E-posta kutusu (arayüz)

- Ruling: mock MailInbox lives in the zdh.main localService (generated by scripts/mail-mock.mjs via merge-main-mock), not a zdh.upload localService — zdh.upload has no mock server of its own and runs inside zdh.main — cost if wrong: none.
- Ruling: mailAttachments returns File[] (File carries name/type/size, satisfying the brief's {name,type,file}) via MailQueue.toFiles — cost if wrong: none.
- Ruling: markImported runs when at least one document was created from the taken mail (drafts included); a partial failure still marks it imported with the created ids — the user sees the failed rows in the results — cost if wrong: a mail with a failed attachment leaves the inbox; the remaining attachment must be re-sent.
- Ruling: attachments the doc type's format/size rules reject are refused by the Uploader (fileRejected message) and not counted — cost if wrong: none.
- Ruling: no OPA test for the inbox; DocService/MailQueue unit tests plus a Playwright smoke run (take → upload → mail leaves → discard) — cost if wrong: a controller regression is caught only by the final review / manual check.
- Ruling: inbox read failure (no service or no authorization) leaves the card empty silently — cost if wrong: misconfiguration is not surfaced on this screen.

## Tüm proje gözden geçirmesi (14.12.2026)

Projenin tamamı alan alan bağımsız inceleyicilerle okundu; her bulgu güncel koda karşı doğrulandıktan sonra düzeltildi. ABAP birim testleri bu ortamda çalıştırılamaz (yalnızca abaplint denetler): aşağıdaki ABAP düzeltmelerinin testleri sistemde ilk kez çalışacaktır.

### Düzeltilen hatalar

- Belge oluşturma OData V4 derin ekleme (deep insert) ile yapılıyordu; 7.57 RAP bunu büyük olasılıkla reddeder. Belge artık `createWithFile` statik fabrika eylemiyle (parametre `ZA_DH_NewDoc`), yönetim ekranlarındaki "yeni kayıt" akışları ayrı isteklerle (üst taslak → alt satırlar → etkinleştir; hata olursa taslak silinir) oluşturuluyor.
- Kabinet şablonunda seviye numarası boşluğu sonraki seviyeyi bulamıyordu; sonraki seviye artık üst klasörün sırasından büyük ilk seviyedir.
- Maskeli indeks değeri maskesiz dönüyordu; `DocIndexMasked` servise açıldı, değer `****` + son dört karakterdir.
- `{0}` içeren çevirilerde tek kesme işareti yer tutucuyu bozuyordu; üreticiler kesme işaretini çiftliyor, `check-i18n-quotes` denetimi `lint:abap` içinde.
- Dil değişimi: kullanıcının açık profil taslağı varken `Edit` reddediliyor ve hata yutuluyordu. Artık var olan taslak kullanılır, yarıda kalan taslak silinir, hata gösterilir ve seçim eski dile döner.
- Tek seferlik kayıtlar (vekâlet, yeni akış, rapor aboneliği, pano düzeni) V4 model kuyruğuyla yapıldığı için sunucu reddi kullanıcıya gösterilmiyordu; artık doğrudan istekle yapılıyor ve ret nedeni gösteriliyor.
- Arama `$orderby` değerini yok sayıyordu; `CreatedAt`/`ChangedAt` için uygulanıyor.
- Çöp ve KPI işleri: varyant `sy-datum` varsayılanını donduruyordu; tarih parametresi boşsa günün tarihi alınır.
- Çöpten geri yükleme taslağı etkin belgeye çeviriyordu; önceki durum `ZDH_DOC-STATUS_PREV` alanında tutulur.
- Kilit iletileri (097/129) yalnızca okuma isteklerinde de dönüyordu; artık yalnızca engellenen işlem istendiğinde döner.
- Yarım kalmış kalıcı silmeden sonra geri yükleme içeriksiz belge üretiyordu; içerik yoksa 176 ile reddedilir.
- Sürüm yazımı çakıştığında depoya yazılmış içerik sahipsiz kalıyordu; INSERT başarısızsa içerik silinir (silinemezse `STORE_ORPH` denetim kaydı).
- `ZCL_DH_SETUP` içinde `EXTNO` alan uzunluğu 30 idi; tablo alanı 40.
- İnceleme ekranı: sürüm karşılaştırması arka uçta boş gelirdi (DocText tek sürüm döndürür); eksik sürüm `VerNo eq` ile okunur. Eski yerel kararlar yeniden açılışta temizlenir, kararlar sırayla işlenir, "128" yerine çevrilmiş metin gösterilir.
- Tasarımcı: "Belge inceleme" adımına atanan seçilemiyordu (doğrulayıcı 084 ile yayını engelliyordu); atama alanları artık bu türde de var. Adres akış vermeden yeniden açıldığında kaydedilmemiş çizim korunur, başka akışa geçmeden önce sorulur. Okunamayan akışın kimliği altında önceki çizim kalmaz. "Uygula"ya basılmamış panel değerleri Kaydet/Doğrula/Yayınla öncesinde adıma alınır. "Taslak kaydedildi" iletisi yeni taslağın sürümünü gösterir.
- Evrak: kayıt numarası alındıktan sonraki adım (şablondan yazı) başarısız olursa form kayıtlı evraka bağlı kalıyordu; form artık kayıt anında sıfırlanır, hata kayıt numarasıyla gösterilir.
- Kalite ekranları zaman damgalarını UTC gününe göre gösteriyor ve sayıyordu; artık yerel güne göre.
- Çift tıklama iki istek gönderiyordu (hatırlatma iki kez, ikinci istek 412); kalite dokümanı, evrak, paylaşım eylemleri ile vekâlet ve yeni akış pencereleri süren işlem bitene kadar ikinci çağrıyı yok sayar.
- "Gecikenlerin hepsine hatırlat" tek değişiklik kümesinde gidiyor, biri reddedilince hiçbiri gönderilmiyordu; her örnek kendi isteğiyle gider.
- Yeni kalite dokümanı kodu 30 karakter kabul ediyordu; alan 20.
- CSV içe aktarma: "Tür", "Başlık", "BİRİM" gibi Türkçe harfli sabit başlıklar tanınmıyordu; dosya adı büyük/küçük harf farkıyla eşleşmiyordu.
- Akış grafiği: aynı kimlikli ya da kimliksiz adım kaydetme aşamasında döküme yol açardı; ayrıştırmada atlanır (ilki kalır).

- Derleme engelleri: tek sütunlu `SELECT … INTO TABLE @DATA(...)` sonuçları düz değer gibi okunuyordu (`zcl_dh_doc_access`, `zcl_dh_trash`, `zcl_dh_search`, bildirim ve takip kodu); satırlar artık bileşen adıyla okunur.
- Gizlilik düzeyi `can`/`can_doc` denetiminde yoktu: düzeyi yetmeyen kullanıcı yazma eylemlerini çağırabiliyordu. İndirme (`DL`) ve paylaşım (`SH`) belge düzeyini de denetler.
- Pasif depo: var olan içerik okunamıyor ve silinemiyordu; `get_repo( iv_inactive_ok )` ile okunur ve silinir.
- "Kendi sektörü" kapsamı en üst birim için hiçbir birimi kapsamıyordu (`ZI_DH_RoleCover`).
- Evrak: başkasının kaydına referans verilebiliyordu (040); silme `X` harfini denetlemiyordu; numara biçimi `{YYYY}` içermeyebiliyor ya da 20 karakteri aşabiliyordu (138).
- İşbirliği: beş iş nesnesinde `internal update` eksikti (belirleme `MODIFY … UPDATE` çalışmazdı); bahsetme en çok 20, işaret geometrisi en çok 20 000 karakter; işaret yalnız sahibince değiştirilir.
- Akış: sonraki adım hata verirse örnek açık kalıyordu, artık `X` (hata) ile kapanır; adımın izin vermediği karar 073; iletme ve yeniden atama hedefi kilitli olmayan SAP kullanıcısı olmalı; geçerli her vekil karar verebilir.
- `USER_ADDR` (DDIC veritabanı görünümü) görünüm varlıklarında kaynak olamaz; yerine `ZI_DH_UserAddr` (`USR21` + `ADRP`).
- Paylaşım: açılış günlüğü numarası yarışı; boş özetle arama; OTP rastgele bayt yoksa 124; parolasız bağlantı belge düzeyi `SHARE_NOPW_MAX_CONF` üstüne çıkınca açılmaz.
- OnlyOffice: açık oturum süresi dolduktan sonra gelen kaydetme çağrısı reddediliyor, kullanıcının değişikliği kayboluyordu; açık (`O`) oturum süresi dolsa da kaydeder.
- Belge sayfasından favori ekleme her zaman 040 alıyordu (anahtardaki `Uname` gönderilmiyordu; sahte servis kendisi dolduruyordu). Kullanıcı adı ana servisin `UserLang` kümesinden okunur.
- Belge sayfasında etiket, yorum, ilişki, favori ve işaret eklerken sunucu reddi gösterilmiyordu (V4 `create()` başarısız isteği reddetmez); kayıtlar doğrudan POST ile gider (`CollabPost`).
- CSV içe aktarmada tür kodları başlık "Tür"/"TÜR" yazılınca bulunamıyordu; dosya adından gelen başlık 120 karakteri aşınca yükleme 400 alıyordu.
- Erişim tablosunda "geçerlilik sonu" tarih-saat olarak yazılıyordu; `ODataHttp` başarısız CSRF isteğini saklıyordu; sayaç paneli `FacetCount`'ta olmayan süzgeçle takılıyordu.
- `FolderName` her klasörün adını her kullanıcıya veriyordu (kabinet V biti ve engel kuralları atlanıyordu); artık `ZC_DH_FolderName` yalnız görünür klasörleri döndürür.
- Arama: iki belge türü ya da iki durum seçilince yalnız ilki aranıyordu, "eşit değil" "eşit" sayılıyordu; aralığa çevrilemeyen süzgeç tüm belgeleri gösteriyordu (artık boş sonuç). Uzun sayı koşulu döküm veriyordu.
- Klasör `move` olmayan hedefe taşıyıp klasörü ağaçtan koparabiliyordu (043). `ZDH_FOLDER_EFF` iki eşzamanlı kayıtta yinelenen anahtar dökümü ya da kayıp engel kuralı üretebiliyordu (tablo kilidi + `MODIFY`).
- Yönetim: depo, belge türü, birim, rol ve değer listesi başka kayıtlarca kullanılırken silinebiliyordu (177). Başkasının tercih satırında taslak açılabiliyordu. `suggestFields` yönetici olmayana da DDIC alan adlarını veriyordu.
- İleti metinleri 118, 129, 165, 176 T100'ün 73 karakterini aşıyordu (içe aktarmada kesilirdi). Sayı ileti değişkenleri 46 boşlukla başlıyordu. `get_int` 10+ haneli ayarda döküm veriyordu. `ZDH_VERIFY` başarısız giriş denetimi hiçbir zaman olay bulamıyordu.
- E-posta: `MAIL_SENDER` hiç kullanılmıyordu; artık gönderen adresi olarak ayarlanır.
- Evrak havalesi olmayan birimi kabul ediyor, yöneticisiz birimde sorumluyu boşaltıyordu. Saklama raporu hukuki kilitli belgeyi "imha edilecek" sayıyordu. Akışta değeri olmayan indeks "0" diye karşılaştırılıyordu; vekâlet tarihi üç yerde farklı "bugün" kullanıyordu.
- Kurulum belgeleri: `npm run deploy` görevi bulamıyordu (`--workspaces`); `zdh.lib` yanlış klasörden yükleniyordu; EN oturum dili, Horizon teması, `REG_REPO` adımı, `ZDH_VERIFY` kullanıcısı.

### Kararlar

- Ruling: NUMC uyumsuzluğu arayüz/sahte veri tarafında düzeltildi, ABAP alanı değiştirilmedi — cost if wrong: none.
- Ruling: `ZI_DH_UserLang` ve `ZC_DH_AdminCheck` anahtarı `$session.user as Uname` — cost if wrong: 7.57'de oturum değişkeni anahtar olamıyorsa etkinleştirme hatası.
- Ruling: Rapor servisinde `Repo` taslaklı izdüşüm olarak kalır; arayüz `IsActiveEntity eq true` süzer — cost if wrong: none.
- Ruling: Seviye boşluğunda yeniden numaralama yok; sonraki seviye sıradaki ilk büyük `Seq` — cost if wrong: silinen seviyenin klasörleri seviye adı göstermez.
- Ruling: Maskeli indeks `****` + son dört karakter — cost if wrong: kısa değerlerde fazla bilgi görünür.
- Ruling: Belge oluşturma derin ekleme yerine `createWithFile` — cost if wrong: 7.57 derin eklemeyi destekliyorsa gereksiz eylem; ikili parametreli statik fabrika eylemi sorun çıkarırsa yükleme çalışmaz (sistemde ilk denenecek şey).
- Ruling: Henüz `ZDH_DOC` içinde olmayan belge için örnek yetkisi "hepsi serbest" döner — cost if wrong: none (oluşturma yetkisi ayrıca denetlenir).
- Ruling: `with additional save` yalnızca `IndexValue` ve `DocFolder` için — cost if wrong: diğer alt varlıkların değişiklik günlüğü eksik kalır.
- Ruling: `createWithFile` içinde tek düz `BoType`/`BoKey` çifti — cost if wrong: aynı anda birden çok iş nesnesi bağlanamaz.
- Ruling: Kesme işareti yalnızca `{n}` içeren metinlerde çiftlenir — cost if wrong: none.
- Ruling: Yönetim "yeni kayıt" akışları ayrı isteklerle; hata olursa taslak silinir — cost if wrong: oluşturma başına bir fazla istek.
- Ruling: Dil değişimi var olan profil taslağını kullanır (taslaktaki diğer değişiklikler de etkinleşir) — cost if wrong: yarım bırakılmış bir `DefaultFolder` değişikliği uygulanır.
- Ruling: Arama `$orderby` yalnızca ilk öğe ve yalnızca `CreatedAt`/`ChangedAt`; varsayılan son değişiklik azalan — cost if wrong: başka sütuna göre sıralama isteği sessizce varsayılana döner.
- Ruling: Geri yükleme önceki duruma döner (`STATUS_PREV`) — cost if wrong: etkinleştirilecek bir alan daha.
- Ruling: İçeriği kaybolmuş sürümü olan belgede geri yükleme 176 ile reddedilir; kalıcı silmenin durum işleyişi değiştirilmedi (kaydetme sırası doğrulanamadı) — cost if wrong: yarım silinmiş belge çöpte kalır, yönetici yeniden kalıcı siler.
- Ruling: 097/129 yalnızca engellenen işlem istendiğinde — cost if wrong: none.
- Ruling: Tek seferlik kayıtlar model kuyruğu yerine doğrudan istekle — cost if wrong: bu dört kayıt `$batch` dışında gider.
- Ruling: Sahte `DocText` arka uç gibi tek sürüm döndürür — cost if wrong: none.
- Ruling: Bu düzeltmelerin OPA testleri kırmızı görülmedi (tek uzun yolculukta ilk hata sonraki testleri zaman aşımına düşürür); kırmızı kanıt birim düzeyindedir (DraftCreate, ServicePost, LanguagePref, DocumentMock, CollabMock, ReviewModel) — cost if wrong: bir OPA testi yanlış nedenle yeşil olabilir.
- Ruling: `ltcl_document` yalnızca tabloları çiftliyor (CDS görünümlerini değil); test yeniden yazılmadı, sistem denetimi olarak kaydedildi (`cl_cds_test_environment` önerisi) — cost if wrong: testler sistemde gerçek veriye bağlı kalabilir.
- Ruling: Tasarımcıda yalnızca adım paneli kaydetmeden önce kendiliğinden uygulanır; bağlantı (kenar) paneli uygulanmaz (koşul alanı denetimi var) — cost if wrong: "Uygula"ya basılmamış bağlantı değişikliği kaydedilmez.
- Ruling: Çift gönderimde ikinci çağrı sessizce yok sayılır (düğme devre dışı bırakılmaz) — cost if wrong: kullanıcı ikinci tıklamanın yok sayıldığını görmez.
- Ruling: Evrak formu kayıt anında sıfırlanır; şablondan yazı başarısız olursa kullanıcı yazıyı kayıtlı evraka "Dosya ekle" ile ekler — cost if wrong: formdaki şablon alanı değerleri yeniden girilir.
- Ruling: CSV'de harf farkıyla birden çok dosya eşleşiyorsa satır "dosya yok" hatası alır — cost if wrong: kullanıcı dosya adını tam yazar.
- Ruling: Grafikte yinelenen adım kimliği hata vermeden atlanır — cost if wrong: hatalı bir istemcinin ikinci adımı sessizce düşer.
- Ruling: Tasarımcı, evrak ve çift gönderim düzeltmelerinin denetleyici kısımları için ayrı OPA testi yazılmadı; saf işlevler birim testlidir (FlowGraph, Once, QualityModel, CsvImport) ve tam OPA yolculuğu yeşildir — cost if wrong: denetleyici bağlantısındaki bir gerileme elle denemede görülür.

- Ruling: `ZI_DH_UserAddr` görünüm varlıklarında `USER_ADDR` yerine geçer — cost if wrong: `ADRP` satırı olmayan kullanıcının adı boş görünür; birleştirme koşulu yanlışsa hiçbir ad görünmez.
- Ruling: Altı işbirliği nesnesine `internal update` eklendi — cost if wrong: none.
- Ruling: Bahsetme 20, işaret geometrisi 20 000 karakterle sınırlı; işaret yalnız sahibince değiştirilir, sahibi ya da yönetici siler — cost if wrong: çok uzun serbest çizim reddedilir.
- Ruling: Sonraki adımı hata veren akış `X` ile kapanır — cost if wrong: geçici bir Content Server hatası akışı bitirir, yeniden başlatmak gerekir.
- Ruling: İzinli kararlar yalnız adımda `decisions` doluysa zorlanır; iletme/yeniden atama hedefi kilitsiz SAP kullanıcısı olmalı (test dikişi açıkken atlanır); geçerli her vekil karar verebilir — cost if wrong: eski akışlarda davranış değişmez; kilitli kullanıcıya görev verilemez.
- Ruling: `can`/`can_doc` gizlilik düzeyini de denetler — cost if wrong: düzeyinin üstündeki belgede yazma yetkisine güvenen kullanıcı bu yetkiyi kaybeder.
- Ruling: Pasif depodaki içerik okunur ve silinir; var olan belgenin yeni sürümü hâlâ oraya yazılabilir — cost if wrong: pasif depo büyümeye devam eder.
- Ruling: En üst birimde "kendi sektörü" o birimin alt ağacını kapsar — cost if wrong: RAW alanda `is initial` görünüm varlığında etkinleşmeyebilir.
- Ruling: Evrak referans denetimi yalnız referans yeni ya da değişmişse — cost if wrong: none.
- Ruling: Numara biçimi `{YYYY}` içermeli ve 20 karaktere sığmalı — cost if wrong: yılsız mevcut biçim düzeltilene kadar 138 alır.
- Ruling: OnlyOffice açık oturumu süresi dolsa da kaydeder (önceki karar değişti) — cost if wrong: unutulmuş açık sekme sonradan sürüm yazabilir.
- Ruling: Paylaşım açılışında yalnız parola kuralı yeniden denetlenir; onay ve alan adı kuralları denetlenmez — cost if wrong: kural sıkılaştırıldıktan sonra eski bağlantılar eski kurala göre açılır.
- Ruling: Favoride kullanıcı adı arayüzden gönderilir (sunucuda erken numaralama eklenmedi) — cost if wrong: `UserLang` okunamazsa favori eklenemez, hata gösterilir.
- Ruling: Belge sayfası kayıtları doğrudan POST ile — cost if wrong: bu beş kayıt `$batch` dışında gider.
- Ruling: `FolderName` görünür klasörlerle sınırlı (Roller ekranı yönetici olduğundan hepsini görür) — cost if wrong: kabinet izni olmayan kullanıcı yükleme ve evrak ekranında klasör adı göremez; bu istenen davranıştır.
- Ruling: Çok değerli süzgeç yalnız belge türü ve durumda aralık olarak taşınır; diğer alanlarda ilk değer alınır. Yalnız "eşit değil" içeren durum süzgeci varsayılan kümeden (etkin, taslak) çıkarılır — cost if wrong: klasör, depo, sektör için çoklu seçim sessizce ilk değere iner.
- Ruling: Aralığa çevrilemeyen süzgeç boş sonuç verir (hata iletisi yok) — cost if wrong: kullanıcı neden boş olduğunu görmez.
- Ruling: İndeks süzgecinde kimlik listesi SQL alt sorgusuna çevrilmedi; yalnız kullanıcının görebildiği belgelerle sınırlandı — cost if wrong: on binlerce görünür belgeyle eşleşen süzgeç yine ifade sınırına takılıp döküm verebilir (sistemde hacim testi).
- Ruling: `ZDH_FOLDER_EFF` yeniden kurulumu `ENQUEUE_E_TABLE` ile sıraya alınır; kilit alınamazsa yine kurulur — cost if wrong: çok yoğun eşzamanlı klasör kaydında kayıp engel kuralı olasılığı küçülür ama sıfırlanmaz.
- Ruling: Kullanımdaki ana veri silme ön denetimle (`precheck`) reddedilir, taslak atma denetlenmez — cost if wrong: taslaklı nesnede ön denetim beklenenden farklı çağrılırsa silme hiç çalışmaz ya da denetim atlanır (sistemde denenir).
- Ruling: `suggestFields` yönetici olmayana boş döner (hata vermez) — cost if wrong: none.
- Ruling: `MAIL_SENDER` gönderen adresi olarak ayarlanır — cost if wrong: SAPconnect başka gönderen adresine izin vermiyorsa gönderim SOST'ta hata verir; anahtar boşaltılınca eski davranışa döner.
- Ruling: Yöneticisiz birime havalede eski sorumlu kalır — cost if wrong: kayıt yeni birimde ama eski kişide görünür.
- Ruling: Vekâlet tarihi sistem tarihi (`sy-datum`) — cost if wrong: saat dilimi farklı kullanıcıda gün sınırı sistem saatine göredir.
- Ruling: `npm run deploy` için paket bağımlılığı depoya eklenmedi, belgeye `--workspaces` komutu yazıldı — cost if wrong: kurulumcu bir komut fazla çalıştırır.

### Ertelenen küçük bulgular

- Kullanıcı kilidi (`UserLock`) doğrudan oluşturulabilir: yönetici gerekçesiz ve başkası adına kilit yazabilir.
- Birim döngü denetimi yalnız veritabanını okur; aynı anda iki kayıtla döngü oluşursa `ZDH_ORG_FLAT` sessizce güncellenmez.
- Akış: aynı belgeye eşzamanlı iki başlatma iki örnek açabilir; paralel adımda yeniden atama bütün görevleri tek kişiye verir.
- Kalite: geri çekilmiş dokümanın dağıtım satırları değiştirilebilir. Test `reg_delete_needs_x` kuralı gerçekten sınamıyor.
- İşbirliği: klasör takibinde klasör doğrulanmıyor; belge+kullanıcı başına tek yetki satırı; `exp` içermeyen OnlyOffice belirteci kabul edilir; kimliksiz istekler satır yazar ve temizlenmez; `max_views` yarışı.
- Arama: tür ve durum dışındaki alanlarda çoklu seçim; klasör süzgecinde çok alt klasörlü kabinette `IN` listesi büyüyebilir.
- Sahte veride `Server.DiskPct`, `IntCfg.Sort` Int32 (arka uçta INT1). SSF: SSFA'daki algoritma çağrıya aktarılmıyor (belge "AES256-CBC" diyor). Servis kullanıcısı yetkileri nesne adlarıyla değil tablo adlarıyla tarif ediliyor. `bekleyen-kararlar.md` C1/C2 tohum anlatımı kodla uyuşmuyor.
- Kitaplık yalnız Horizon temasıyla geliyor (belgeye ön koşul olarak yazıldı).

### Sistemde doğrulanacaklar

- `createWithFile`: ikili (`Edm.Binary`) parametreli statik fabrika eylemi; base64 / base64url kabulü.
- `USER_ADDR` üzerinde görünüm varlıkları (view entity) etkinleşiyor mu.
- Kaydetme aşamasında Content Server HTTP çağrısı (RAP çalışma zamanı izin veriyor mu).
- Kalıcı silmede kaydetme sırası (içerik silme ile tablo güncellemesi).
- `VersionContent` akış (stream) anahtarları; ETag'siz varlıklarda `If-Match: *`.
- Çöp işinin günde iki kez çalışması.
- Kullanıcı yüklemesi sürüm yarışını kaybederse yinelenen anahtar dökümü (kilitleme eklenmedi).
- `ZI_DH_UserAddr` etkinleşiyor ve adları döndürüyor mu (`USR21`/`ADRP` birleşimi).
- Taslaklı nesnelerde `delete ( precheck )` ve `UserPref` örnek yetkisi (`%action-Edit`) etkinleşiyor mu; kullanımda depo silme 177 veriyor mu.
- `ZC_DH_FolderName`: kabinet izni olmayan kullanıcıda boş, yöneticide tam liste.
- `ENQUEUE_E_TABLE` kaydetme aşamasında çağrılabiliyor mu (klasör kaydı).
- `FacetCount?$search=…` kabul ediliyor mu.
- İndeks süzgeci ve klasör süzgeci gerçek hacimde (on binlerce belge) döküm veriyor mu.
- `MAIL_SENDER` ile gönderim SOST'ta başarılı mı.
- Bu gözden geçirmede eklenen ABAP birim testleri hiç çalıştırılmadı: `duplicate_step_ids_dropped`, `check_format_*`, `callback_after_expiry_saves`, `status_ranges`, `no_match_is_empty`, `long_number_no_dump`, `move_missing_target_fails`, `delete_used_repo_177`, `delete_unused_repo_ok`.

## İlk SAP etkinleştirmesi (15.12.2026)

İlk abapGit çekiminde S/4HANA 2022 etkinleştirmesi şunları reddetti; hepsi düzeltildi.

- Ayrılmış kelimeler (TRESE): tablo alanları ve CDS öğeleri `AT`, `RESULT`, `MODE`, `DAY`, `MONTH`, `YEAR`, `HOUR`, `LAST`,
  `OPEN`, `EXTERNAL`, `LEVEL`, `LABEL`, `RULE`, `ASSIGN`, `PROC`, `PAGE`, `NO`, `COUNT` olamaz. Yeni adlar:
  - Tablolar: `ZDH_OO_SESS.EDIT_MODE`, `ZDH_SHARE_OPEN.OPENED_AT/OPEN_RESULT`, `ZDH_INT_LOG.LOG_RESULT`, `ZDH_WF_LOG.LOGGED_AT`,
    `ZDH_NUM.NUM_YEAR/LAST_NO`, `ZDH_RPT_SUB.SEND_HOUR`, `ZDH_FLD_RULE.FLD_RULE`, `ZDH_WF_STEP.ASSIGN_KIND/ASSIGN_RULE`,
    `ZDH_MARKUP.PAGE_NO`, `ZDH_WF_EDGE.EDGE_LABEL`, `ZDH_QDOC.PROC_CODE`.
  - OData öğeleri: `ItemCount` (ZA_DH_Count, ZA_DH_QCount), `EditMode`, `Outcome` (TestResult, AuthStep, IntLog, ShareOpen),
    `IssueLevel`, `StepNo`, `YearMonth` (RepoMonth, RptVolume, RptSecurity), `CalYear`, `HourOfDay`, `SendHour`, `StatDate`
    (ShareOpenDaily, RptServerMs, FlowDaily), `EventAt`, `OpenedAt`, `LoggedAt`, `ExternalCount`, `OpenCount`, `PageNo`,
    `RuleCode`, `ProcCode`, `ValueStr` (eski `ValueS`).
  - `scripts/check-reserved-names.mjs` (lint:abap içinde) bu listeyi ve yaygın SQL ayrılmış kelimelerini yakalar.
- Veri öğesi `ZDH_VLIST`, tablo `ZDH_VLIST` ile aynı ad alanında: veri öğesi `ZDH_VLIST_ID` oldu.
- CDS'te RAW alanda `is initial` yok: `= hextobin( '000…0' )` ile karşılaştırılır (ZI_DH_CabTplFolders, ZI_DH_RoleCover).
- UNION içeren görünüm varlıklarında `@Metadata.ignorePropagatedAnnotations: true` zorunlu.
- `$session.system_language` basit CASE'te kullanılamaz: arama CASE'ine çevrildi (ZI_DH_UserLang).
- `count( * )` zaten INT4: aynı türe CAST uyarısı kaldırıldı.
- Ruling: AccessControl uyarıları (ZC `#CHECK`, ZR `#NOT_REQUIRED`) bilerek bırakıldı: yetki ZC katmanında — yanlışsa maliyet: yalnız uyarı.
- Ruling: OData adları yeniden adlandırıldı; arayüz, mock üreticileri ve testler aynı adlara taşındı — yanlışsa maliyet: kaçan bir bağlama boş alan gösterir (mock sözleşme denetimi 0 fark).

### Content Server bilgileri (15.12.2026)

- `ZDH_REPO_ID` 2 → 10 karakter: Basis OAC0'da `ZTEST` (5 karakter) açtı; KPro depo kimliği (`CREP_ID`) 10 karakterdir. Tablolar veri öğesiyle tiplendiği için yalnız veri öğesi değişti; abapGit çekişinde ilgili tablolar yeniden etkinleşir (henüz veri yok).
- Güvenlik = 1 ve HTTPS yok: depolar `SEC_MODE = S` (imzalı URL) ile kaydedilir.

### İkinci SAP etkinleştirmesi (15.12.2026)

- `ZI_DH_UserLang`: 7.57'de oturum değişkeni karşılaştırmanın sol yanında olamaz ("Unexpected word $SESSION.SYSTEM_LANGUAGE"). Oturum dili artık `T002` birleşimiyle (`spras = $session.system_language`, ON koşulunda) okunur, `LAISO` üzerinden `tr/ru/en` seçilir. Bu görünüm düşünce tüm *Text görünümleri ve onlara bağlı ~40 nesne zincirleme düşüyordu.
- `@EndUserText.label` en çok 40 karakter: dört görünümün etiketi kısaltıldı.
- `scripts/check-reserved-names.mjs` bu iki kuralı da denetler.

### Üçüncü SAP etkinleştirmesi (15.12.2026)

- 7.57 projeksiyon görünümlerinde `coalesce` ve yol üzerinde `IS NULL` desteklenmiyor. Hesaplar alt görünümlere taşındı: `ZI_DH_QAckCount` ve `ZI_DH_RegDocCount` artık her kayıt için satır döndürür (0 dahil); yeni `ZI_DH_QDocCanEdit` ve `ZI_DH_QCrCanDecide` oturum kullanıcısının bayrağını hesaplar. Projeksiyonlar (`ZC_DH_QDoc`, `ZC_DH_QCr`, `ZC_DH_Registry`) yalnız yol okur; OData alan adları değişmedi.

### Dördüncü SAP etkinleştirmesi (15.12.2026)

- 7.57 BDEF: `draft action Activate optimized` → `draft action Activate` (11 BO); `static function ( authorization : none )` → `static function` (seçenek listesi işlevlerde yok; işlevler yetki denetimine girmez).
- `ZR_DH_MailIn`: `discard` eylem adı taslak için ayrılmış → `dismiss` (OData eylem adı değişti; yükleme uygulaması, mock ve testler güncellendi). `ZCL_DH_MAIL_STORE=>discard` sınıf yöntemi adı aynı kaldı.
- `ZDH_FINAL_JOB`: zaman damgası `timestampl` olarak tanımlandı. `ZDH_VERIFY`: POSIX `regex` → `pcre`.
- `numbering:managed` uyarıları (MailIn, QAck) bilerek bırakıldı: anahtarlar kodla verilir.

### Beşinci SAP etkinleştirmesi (15.12.2026)

- 7.57'de işlemsel projeksiyonun (ZC_, BO projeksiyonu) erişim rolü koşul içeremez ("Unsupported statement in context of transactional projection view"). 35 rolün koşulu temel görünümün yeni rolüne (`ZR_DH_*`, `@AccessControl.authorizationCheck: #CHECK`) taşındı; ZC rolü `where inheriting conditions from entity ZR_DH_*` ("from super" yalnız redefinition rolünde geçerli; altıncı etkinleştirmede düzeltildi). Koşullar değişmedi.
- `ZR_DH_DocIndex`'e salt okunur `RuleRank` alanı eklendi (rol koşulu temel görünümde alan ister).
- Temel görünümlere ABAP SQL ile doğrudan okuma yok (denetlendi); RAP EML okumaları DCL'den etkilenmez, iç görünümler (CDS→CDS) de etkilenmez.
