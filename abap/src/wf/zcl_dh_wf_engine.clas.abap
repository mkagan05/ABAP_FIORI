"! <p class="shorttext synchronized">DocHub flow engine</p>
"! Akış motoru (plan M2 Task 6). Durum makinesi: bir adım tamamlanınca çıkan kenarlar değerlendirilir,
"! sonraki adım açılır. Görev olmayan adımlar (başlangıç, koşul, bildirim, atlanan adımlar) ardışık işlenir;
"! bir çağrıda en çok gc_max_auto adım (Review Focus 5).
"! Yalnız veritabanına yazar, COMMIT yapmaz: RAP kayıt aşamasından (save_modified) ya da işten çağrılır.
"! Kararlar: A onay, R red, B iade, F devredildi (Ruling 6, 7, 11).
"! Değişkenler: örnek başlarken INIT yazılır (ZDH_WF_VAR); koşul ifadeleri (C_EXPR) ve atama adımı
"! ZCL_DH_WF_VARS ortamıyla değerlendirilir. SAP (func dolu) ve kod adımı çalıştırılmaz: ZDH_WF_QUEUE'ya
"! W satırı yazılır, örnek R kalır; ZDH_WF_RUN adımı kendi LUW'unda çalıştırıp RESUME_SYSTEM_STEP çağırır.
CLASS zcl_dh_wf_engine DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES tt_task TYPE STANDARD TABLE OF zdh_wf_task WITH EMPTY KEY.
    TYPES tt_index TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    TYPES tt_queue TYPE STANDARD TABLE OF zdh_wf_queue WITH EMPTY KEY.
    "! Sistem adımı parametre eşlemesi (ayar JSON'unda in/out dizisinin satırı; ad alanları büyük harfe çevrilir).
    "! param: FM parametresi ya da kod sınıfı parametresi; field: yapı/tablo satırı bileşeni (boş: parametrenin kendisi);
    "! row: tablo satırı, 1'den (0: tablo değil); expr: giriş ifadesi (yalnız in); var: hedef değişken (yalnız out);
    "! count: abap_true ise tablo parametresinin satır sayısı var'a yazılır (yalnız out).
    TYPES: BEGIN OF ty_sys_map,
             param TYPE string,
             field TYPE string,
             row   TYPE i,
             expr  TYPE string,
             var   TYPE string,
             count TYPE abap_bool,
           END OF ty_sys_map,
           tt_sys_map TYPE STANDARD TABLE OF ty_sys_map WITH EMPTY KEY.
    "! SAP/kod adımı ayarı (adım SETTINGS JSON'u: func, class, retry, waitMin, onError, commit, rerun, returnVar, in, out).
    "! func/class büyük harf; retry 0..5; wait_min dakika (> 0, varsayılan 5); on_error stop|branch|wait
    "! (eski r → retry 3 + wait, s → stop, boş/bilinmeyen → stop); commit auto|none (varsayılan auto);
    "! rerun: önceki turda D ile bitmiş adım yeniden çalışsın mı.
    TYPES: BEGIN OF ty_sys_settings,
             func       TYPE string,
             class      TYPE string,
             retry      TYPE i,
             wait_min   TYPE i,
             on_error   TYPE string,
             commit     TYPE string,
             rerun      TYPE abap_bool,
             return_var TYPE string,
             in         TYPE tt_sys_map,
             out        TYPE tt_sys_map,
           END OF ty_sys_settings.
    "! Sistem adımını çalıştırmak için ortam (ZCL_DH_WF_RUNNER): adım, ayar, belge, indeks ve değişkenler
    "! motorun koşul/atama için kurduğu biçimde.
    TYPES: BEGIN OF ty_sys_env,
             step  TYPE zdh_wf_step,
             set   TYPE ty_sys_settings,
             doc   TYPE zdh_doc,
             index TYPE zcl_dh_wf_cond=>tt_index,
             vars  TYPE REF TO zcl_dh_wf_vars,
           END OF ty_sys_env.
    CONSTANTS gc_max_auto TYPE i VALUE 50.
    CONSTANTS gc_max_retry TYPE i VALUE 5.
    CONSTANTS gc_wait_min TYPE i VALUE 5.

    "! Belgede akışın son yayındaki sürümünü başlatır. is_doc/it_index verilirse belge ve indeks
    "! tablodan okunmaz (belge aynı LUW'da oluşturuluyor).
    "! Hatalar: 076 belge türü bağlı değil, 075 yayında sürüm yok, 089 belgenin açık akışı var.
    CLASS-METHODS start
      IMPORTING iv_doc         TYPE zdh_uuid
                iv_flow        TYPE zdh_wf_id
                iv_user        TYPE syuname DEFAULT sy-uname
                is_doc         TYPE zdh_doc OPTIONAL
                it_index       TYPE tt_index OPTIONAL
      RETURNING VALUE(rv_inst) TYPE zdh_uuid
      RAISING   zcx_dh.
    "! start'ın denetimleri, yazmadan; başlatılacak sürüm.
    CLASS-METHODS check_start
      IMPORTING iv_doc        TYPE zdh_uuid
                iv_flow       TYPE zdh_wf_id
                is_doc        TYPE zdh_doc OPTIONAL
      RETURNING VALUE(rv_ver) TYPE i
      RAISING   zcx_dh.
    "! Belge türünün akışı otomatik başlıyorsa (WF_START = A) başlatır; değilse boş.
    CLASS-METHODS auto_start
      IMPORTING is_doc         TYPE zdh_doc
                it_index       TYPE tt_index OPTIONAL
                iv_user        TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv_inst) TYPE zdh_uuid
      RAISING   zcx_dh.
    "! decide'ın denetimleri, yazmadan.
    CLASS-METHODS check_decide
      IMPORTING iv_task       TYPE zdh_uuid
                iv_decision   TYPE zdh_wf_decision
                iv_note       TYPE string OPTIONAL
                iv_user       TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rs)     TYPE zdh_wf_task
      RAISING   zcx_dh.
    "! forward'ın denetimleri, yazmadan. Hatalar: 073, 074, 011 alıcı boş ya da kendisi.
    CLASS-METHODS check_forward
      IMPORTING iv_task   TYPE zdh_uuid
                iv_to     TYPE syuname
                iv_user   TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rs) TYPE zdh_wf_task
      RAISING   zcx_dh.
    "! Görev kararı. Hatalar: 073 görev kapalı, 074 size atanmadı, 072 red/iade açıklamasız.
    CLASS-METHODS decide
      IMPORTING iv_task     TYPE zdh_uuid
                iv_decision TYPE zdh_wf_decision
                iv_note     TYPE string OPTIONAL
                iv_user     TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Görevi başka kişiye devreder; asıl atanan korunur, son tarih değişmez.
    CLASS-METHODS forward
      IMPORTING iv_task TYPE zdh_uuid
                iv_to   TYPE syuname
                iv_user TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Yönetici ya da akış sahibi açık görevi başkasına verir (yetki RAP'te denetlenir).
    CLASS-METHODS reassign
      IMPORTING iv_task TYPE zdh_uuid
                iv_to   TYPE syuname
                iv_user TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Örneğin açık görevlerine hatırlatma; gönderilen sayı.
    CLASS-METHODS remind
      IMPORTING iv_inst         TYPE zdh_uuid
                iv_user         TYPE syuname DEFAULT sy-uname
      RETURNING VALUE(rv_count) TYPE i.
    "! Süresi geçmiş görevlere adımın SLA işlemi (n bildir, d yöneticiye devret, a otomatik onay), görev başına bir kez.
    CLASS-METHODS escalate
      IMPORTING iv_now          TYPE timestampl OPTIONAL
      RETURNING VALUE(rv_count) TYPE i.
    "! Kişi görevin atananı ya da atananın bugünkü vekili mi?
    "! Nihai adımda bekleyen örneği sürdürür (ZDH_FINAL_JOB nihai sürümü yazdıktan sonra; plan M4
    "! Ruling 10). Bekleyen istek yoksa ya da örnek sürmüyorsa 073.
    CLASS-METHODS resume
      IMPORTING iv_inst TYPE zdh_uuid
      RAISING   zcx_dh.
    "! Sistem adımı (sap/code) bitince işleyici (ZCL_DH_WF_RUNNER) çağırır.
    "! COMMIT yapmaz, kuyruk satırına dokunmaz (satır durumu işleyicinindir).
    "! Ön koşul: bu adım için örneğin güncel turunda R ya da E durumlu kuyruk satırı olmalı; yoksa 190.
    "! İşleyici resume'u satır R iken (ya da E yaptıktan sonra) çağırır; D'yi resume'dan SONRA yazar.
    "! Yönetici atla/yeniden dene eylemleri resume çağırmaz (atla kendi yolunu izler).
    "! Başarı: SYSOK, normal kenardan sürer.
    "! Hata: SYSERR (iv_error; parametre değeri değil, yalnız RETURN/istisna metni), sonra onError:
    "! stop → 189 ile X; branch → hata kenarı (yoksa 187 ile X); wait → bekler.
    "! Sonraki adımın hatası örneği X yapar.
    "! Hatalar: 073 örnek sürmüyor, 190 adım sistem adımı değil ya da kuyrukta beklemiyor.
    CLASS-METHODS resume_system_step
      IMPORTING iv_inst  TYPE zdh_uuid
                iv_step  TYPE zdh_wf_step_id
                iv_ok    TYPE abap_bool
                iv_error TYPE string OPTIONAL
      RAISING   zcx_dh.
    "! Yönetici eylemleri (yeniden dene / atla) için örneğin beklediği E satırı; yazmaz (RAP eylem denetimi).
    "! Koşul: örnek R; örneğin güncel turundaki son kuyruk satırı E; ve ya resume çağrılmadı (NO_RESUME:
    "! terk edilmiş satır, başarı sonrası istisna) ya da adımın onError'u wait (resume örneği bekletti).
    "! stop (örnek X) ve branch (örnek hata kenarından sürdü) satırları uygun değildir. Hata: 190.
    CLASS-METHODS check_system_step
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_queue
      RAISING   zcx_dh.
    "! Bekleyen E satırını yeniden kuyruğa alır: W, ATTEMPTS 0, NEXT_AT şimdi; SYSRETRY (iv_actor adına).
    "! resume çağrılmaz; ZDH_WF_RUN satırı yeniden çalıştırır. COMMIT yapmaz. Hata: 190 (check_system_step).
    CLASS-METHODS retry_system_step
      IMPORTING iv_inst  TYPE zdh_uuid
                iv_actor TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Bekleyen E satırını atlar: satır S, SYSSKIP (gerekçe DETAIL'de, iv_actor adına), sonra normal kenardan
    "! sürer (hata kenarı izlenmez); değişkenler olduğu gibi kalır. resume çağrılmaz, COMMIT yapmaz.
    "! Sonraki adımlar örneği başlatan adına açılır (resume_system_step gibi). Hatalar: 191 gerekçe boş, 190.
    CLASS-METHODS skip_system_step
      IMPORTING iv_inst   TYPE zdh_uuid
                iv_reason TYPE csequence
                iv_actor  TYPE syuname DEFAULT sy-uname
      RAISING   zcx_dh.
    "! Sistem adımı ortamı; örneğin durumuna bakmaz (çağıran bakar). Hatalar: 073 örnek yok, 190 sistem adımı değil.
    CLASS-METHODS sys_env
      IMPORTING iv_inst   TYPE zdh_uuid
                iv_step   TYPE zdh_wf_step_id
      RETURNING VALUE(rs) TYPE ty_sys_env
      RAISING   zcx_dh.
    "! Adım ayar JSON'unu okur, varsayılanları ve eski onError değerlerini uygular (veri göçü yok).
    CLASS-METHODS settings_sys
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rs) TYPE ty_sys_settings.
    "! Atama satırı ("AD = ifade"): ilk = atamadır, sağ taraf ifadedir. Hatalar: 178 (= yok), 180 (ad geçersiz).
    TYPES: BEGIN OF ty_assign,
             name TYPE string,
             expr TYPE string,
           END OF ty_assign.
    CLASS-METHODS parse_assign
      IMPORTING iv_line   TYPE string
      RETURNING VALUE(rs) TYPE ty_assign
      RAISING   zcx_dh.
    "! Atama adımı ayar JSON'undaki satırlar (boş satırlar dahil değil).
    CLASS-METHODS assign_lines
      IMPORTING iv_json   TYPE string
      RETURNING VALUE(rt) TYPE string_table.
    CLASS-METHODS can_decide
      IMPORTING is_task      TYPE zdh_wf_task
                iv_user      TYPE syuname
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS now RETURNING VALUE(rv_now) TYPE timestampl.
    "! Testler için: bildirim çifti ve sabit zaman (iv_now = 0 ve io_notify boş → kapalı).
    CLASS-METHODS set_test_seams
      IMPORTING io_notify TYPE REF TO zif_dh_wf_notify
                iv_now    TYPE timestampl.
  PRIVATE SECTION.
    CLASS-DATA go_notify TYPE REF TO zif_dh_wf_notify.
    CLASS-DATA gv_seams TYPE abap_bool.
    CLASS-DATA gv_test_now TYPE timestampl.
    DATA ms_inst TYPE zdh_wf_inst.
    DATA ms_doc TYPE zdh_doc.
    DATA mv_owner TYPE syuname.
    DATA mo_graph TYPE REF TO zcl_dh_wf_graph.
    DATA mv_auto TYPE i.
    DATA mv_last_decision TYPE zdh_wf_decision.

    DATA mt_index TYPE tt_index.
    DATA mv_index_given TYPE abap_bool.

    METHODS constructor
      IMPORTING is_inst  TYPE zdh_wf_inst
                is_doc   TYPE zdh_doc OPTIONAL
                it_index TYPE tt_index OPTIONAL
                iv_given TYPE abap_bool DEFAULT abap_false.
    METHODS enter
      IMPORTING iv_step  TYPE zdh_wf_step_id
                iv_actor TYPE syuname
      RAISING   zcx_dh.
    METHODS proceed
      IMPORTING iv_step     TYPE zdh_wf_step_id
                iv_decision TYPE zdh_wf_decision
                iv_actor    TYPE syuname
      RAISING   zcx_dh.
    "! Atama adımı: settings.lines ("AD = ifade") sırayla; hata örneği X yapar (abap_false döner).
    METHODS run_assign
      IMPORTING is_step      TYPE zdh_wf_step
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    "! SAP/kod adımı: kuyruğa W satırı; önceki turda D ile bittiyse (rerun yoksa) ya da func boş sap ise atlar.
    METHODS system_step
      IMPORTING is_step  TYPE zdh_wf_step
                iv_actor TYPE syuname
      RAISING   zcx_dh.
    "! check_system_step kuralıyla bekleyen E satırı; yoksa 190.
    METHODS waiting_row
      RETURNING VALUE(rs) TYPE zdh_wf_queue
      RAISING   zcx_dh.
    "! Sürmekte olan örneğin motoru (iv_lock: FOR UPDATE); örnek yok ya da sürmüyorsa 190.
    CLASS-METHODS waiting_engine
      IMPORTING iv_inst   TYPE zdh_uuid
                iv_lock   TYPE abap_bool
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_wf_engine
      RAISING   zcx_dh.
    "! Hata kenarı (IS_ERROR) hedefine gider; yoksa 187.
    METHODS follow_error
      IMPORTING iv_step  TYPE zdh_wf_step_id
                iv_actor TYPE syuname
      RAISING   zcx_dh.
    "! Kenar koşulu; ifade hatası yanlış sayılır ve ERROR loglanır.
    METHODS cond_ok
      IMPORTING is_edge      TYPE zdh_wf_edge
                is_ctx       TYPE zcl_dh_wf_cond=>ty_ctx
                io_env       TYPE REF TO zif_dh_wf_expr_env
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    "! Değişken ortamı. Her çağrıda yeni nesne: bağlam (DOC.DECISION) adımdan adıma değişir; değerler
    "! ZDH_WF_VAR'dan (aynı LUW'daki yazımlar dahil) okunur.
    METHODS vars
      IMPORTING is_ctx    TYPE zcl_dh_wf_cond=>ty_ctx
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_wf_vars.
    METHODS go_back
      IMPORTING iv_target TYPE zdh_wf_step_id
                iv_actor  TYPE syuname
      RAISING   zcx_dh.
    METHODS complete_step
      IMPORTING is_task     TYPE zdh_wf_task
                iv_decision TYPE zdh_wf_decision
                iv_actor    TYPE syuname
      RAISING   zcx_dh.
    METHODS open_tasks
      IMPORTING is_step  TYPE zdh_wf_step
                iv_actor TYPE syuname
      RAISING   zcx_dh.
    METHODS finish IMPORTING iv_status TYPE zdh_wf_inst_status.
    "! Adım ilerlerken hata: örnek açık görevsiz "çalışıyor" kalmasın diye hata durumunda (X) biter.
    METHODS fail_error
      IMPORTING iv_step  TYPE zdh_wf_step_id
                ix_error TYPE REF TO zcx_dh.
    "! ERROR (metin olduğu gibi, yeniden sarılmaz ve kısaltılmaz) ve örnek X.
    METHODS fail_text
      IMPORTING iv_step TYPE zdh_wf_step_id
                iv_text TYPE string.
    METHODS fail
      IMPORTING iv_msgno TYPE symsgno
                iv_step  TYPE zdh_wf_step_id
                iv_v1    TYPE string OPTIONAL.
    "! Güncel sürümdeki kabul bekleyen değişiklik sayısı (DOCX değilse 0; plan M4 Ruling 10).
    METHODS pending_changes
      RETURNING VALUE(rv) TYPE i
      RAISING   zcx_dh.
    METHODS final_step
      IMPORTING iv_step TYPE zdh_wf_step_id
      RAISING   zcx_dh.
    METHODS ctx RETURNING VALUE(rs) TYPE zcl_dh_wf_cond=>ty_ctx.
    METHODS previous_task_step
      IMPORTING iv_current   TYPE zdh_wf_step_id
      RETURNING VALUE(rv_id) TYPE zdh_wf_step_id.
    METHODS log
      IMPORTING iv_step   TYPE zdh_wf_step_id OPTIONAL
                iv_event  TYPE zdh_wf_event
                iv_user   TYPE syuname OPTIONAL
                iv_detail TYPE string OPTIONAL.
    CLASS-METHODS notifier RETURNING VALUE(ro) TYPE REF TO zif_dh_wf_notify.
    CLASS-METHODS uuid
      RETURNING VALUE(rv_id) TYPE zdh_uuid
      RAISING   zcx_dh.
    CLASS-METHODS today RETURNING VALUE(rv_date) TYPE d.
    "! Görev verilebilecek kullanıcı: var ve kilitli değil (ZI_DH_WfUserVH ile aynı kural).
    CLASS-METHODS user_ok
      IMPORTING iv_user      TYPE syuname
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS open_task
      IMPORTING iv_task   TYPE zdh_uuid
                iv_user   TYPE syuname
      RETURNING VALUE(rs) TYPE zdh_wf_task
      RAISING   zcx_dh.
    CLASS-METHODS for_inst
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(ro) TYPE REF TO zcl_dh_wf_engine
      RAISING   zcx_dh.
ENDCLASS.

CLASS zcl_dh_wf_engine IMPLEMENTATION.
  METHOD check_start.
    DATA lt_types TYPE STANDARD TABLE OF string WITH EMPTY KEY.
    DATA(ls_doc) = is_doc.
    IF ls_doc IS INITIAL.
      SELECT SINGLE * FROM zdh_doc WHERE doc_id = @iv_doc INTO @ls_doc.
      IF sy-subrc <> 0.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '076' iv_v1 = space iv_v2 = iv_flow ).
      ENDIF.
    ENDIF.
    SELECT SINGLE @abap_true FROM zdh_wf_inst WHERE doc_id = @iv_doc AND status = 'R' INTO @DATA(lv_open).
    IF lv_open = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '089' ).
    ENDIF.
    SELECT MAX( ver ) FROM zdh_wf WHERE flow_id = @iv_flow AND status = 'P' INTO @rv_ver.
    IF rv_ver = 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '075' iv_v1 = iv_flow ).
    ENDIF.
    SELECT SINGLE doctypes FROM zdh_wf WHERE flow_id = @iv_flow AND ver = @rv_ver INTO @DATA(lv_doctypes).
    IF lv_doctypes IS NOT INITIAL.
      SPLIT lv_doctypes AT ',' INTO TABLE lt_types.
      DATA(lv_linked) = abap_false.
      LOOP AT lt_types INTO DATA(lv_type).
        IF to_upper( condense( lv_type ) ) = ls_doc-doctype.
          lv_linked = abap_true.
        ENDIF.
      ENDLOOP.
      IF lv_linked = abap_false.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '076' iv_v1 = ls_doc-doctype iv_v2 = iv_flow ).
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD start.
    DATA(lv_ver) = check_start( iv_doc = iv_doc iv_flow = iv_flow is_doc = is_doc ).
    DATA(ls_inst) = VALUE zdh_wf_inst( inst_id    = uuid( )
                                       flow_id    = iv_flow
                                       ver        = lv_ver
                                       doc_id     = iv_doc
                                       status     = 'R'
                                       started_by = iv_user
                                       started_at = now( )
                                       round      = 1 ).
    INSERT zdh_wf_inst FROM @ls_inst.
    DATA(lo_engine) = NEW zcl_dh_wf_engine( is_inst  = ls_inst
                                            is_doc   = is_doc
                                            it_index = it_index
                                            iv_given = xsdbool( is_doc IS NOT INITIAL ) ).
    lo_engine->log( iv_event = 'START' iv_user = iv_user iv_detail = |v{ lv_ver }| ).
    IF lo_engine->mo_graph->mt_vars IS NOT INITIAL.
      lo_engine->vars( lo_engine->ctx( ) )->init( ).
    ENDIF.
    DATA(ls_start) = lo_engine->mo_graph->start( ).
    IF ls_start IS INITIAL.
      lo_engine->fail( iv_msgno = '079' iv_step = space ).
    ELSE.
      TRY.
          lo_engine->enter( iv_step = ls_start-step_id iv_actor = iv_user ).
        CATCH zcx_dh INTO DATA(lx_error).
          lo_engine->fail_error( iv_step = ls_start-step_id ix_error = lx_error ).
      ENDTRY.
    ENDIF.
    rv_inst = ls_inst-inst_id.
  ENDMETHOD.

  METHOD auto_start.
    SELECT SINGLE wf_id, wf_start FROM zdh_dtype WHERE doctype = @is_doc-doctype INTO @DATA(ls_type).
    IF ls_type-wf_start <> 'A' OR ls_type-wf_id IS INITIAL.
      RETURN.
    ENDIF.
    rv_inst = start( iv_doc    = is_doc-doc_id
                     iv_flow   = ls_type-wf_id
                     iv_user   = iv_user
                     is_doc    = is_doc
                     it_index  = it_index ).
  ENDMETHOD.

  METHOD check_decide.
    IF iv_decision <> 'A' AND iv_decision <> 'R' AND iv_decision <> 'B'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    rs = open_task( iv_task = iv_task iv_user = iv_user ).
    " Adımın izin verdiği kararlar (boşsa kısıt yok): arayüz düğmeleri gizler, kural burada uygulanır.
    SELECT SINGLE step~decisions FROM zdh_wf_inst AS inst
      INNER JOIN zdh_wf_step AS step ON step~flow_id = inst~flow_id AND step~ver = inst~ver
      WHERE inst~inst_id = @rs-inst_id AND step~step_id = @rs-step_id
      INTO @DATA(lv_allowed).
    IF lv_allowed IS NOT INITIAL AND lv_allowed NA iv_decision.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    DATA(lv_note) = condense( iv_note ).
    " Turu tamamla (inceleme görevinin onayı): açık OnlyOffice oturumu kapanmadan olmaz (plan M4 Ruling 10).
    IF iv_decision = 'A'.
      SELECT SINGLE inst~doc_id, step~kind FROM zdh_wf_inst AS inst
        INNER JOIN zdh_wf_step AS step ON step~flow_id = inst~flow_id AND step~ver = inst~ver
        WHERE inst~inst_id = @rs-inst_id AND step~step_id = @rs-step_id
        INTO @DATA(ls_at).
      IF ls_at-kind = 'review' AND zcl_dh_version=>is_editing( iv_doc = ls_at-doc_id iv_now = now( ) ) = abap_true.
        RAISE EXCEPTION zcx_dh=>create( iv_msgno = '128' ).
      ENDIF.
    ENDIF.
    IF iv_decision <> 'A' AND lv_note IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '072' ).
    ENDIF.
  ENDMETHOD.

  METHOD decide.
    DATA(ls_task) = check_decide( iv_task = iv_task iv_decision = iv_decision iv_note = iv_note iv_user = iv_user ).
    " Örnek satırı kilitlenir (for_inst); aynı örnekteki eşzamanlı kararlar sıraya girer. Kilitten sonra
    " görev yeniden okunur: arada karar verildiyse 073; paralel adımda kardeşlerin kesin durumu görülür.
    DATA(lo_engine) = for_inst( ls_task-inst_id ).
    ls_task = check_decide( iv_task = iv_task iv_decision = iv_decision iv_note = iv_note iv_user = iv_user ).
    ls_task-status = 'D'.
    ls_task-decision = iv_decision.
    ls_task-note = iv_note.
    ls_task-decided_at = now( ).
    ls_task-decided_by = iv_user.
    UPDATE zdh_wf_task SET status = 'D', decision = @iv_decision, note = @iv_note,
                           decided_at = @ls_task-decided_at, decided_by = @iv_user
      WHERE task_id = @iv_task AND status = 'O'.
    IF sy-dbcnt = 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    lo_engine->log( iv_step = ls_task-step_id iv_event = 'DECIDE' iv_user = iv_user
                    iv_detail = condense( |{ iv_decision } { iv_note }| ) ).
    " Karar yazıldı: sonraki adım hata verirse (ör. içerik okunamadı) örnek görevsiz açık kalmaz, hatayla biter.
    TRY.
        lo_engine->complete_step( is_task = ls_task iv_decision = iv_decision iv_actor = iv_user ).
      CATCH zcx_dh INTO DATA(lx_error).
        lo_engine->fail_error( iv_step = ls_task-step_id ix_error = lx_error ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_forward.
    rs = open_task( iv_task = iv_task iv_user = iv_user ).
    IF iv_to IS INITIAL OR iv_to = rs-assignee OR user_ok( iv_to ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '011' iv_v1 = 'ToUser' iv_v2 = iv_to ).
    ENDIF.
  ENDMETHOD.

  METHOD forward.
    DATA(ls_old) = check_forward( iv_task = iv_task iv_to = iv_to iv_user = iv_user ).
    DATA(lo_engine) = for_inst( ls_old-inst_id ).
    ls_old = check_forward( iv_task = iv_task iv_to = iv_to iv_user = iv_user ).
    DATA(ls_new) = ls_old.
    ls_old-status = 'D'.
    ls_old-decision = 'F'.
    ls_old-decided_at = now( ).
    ls_old-decided_by = iv_user.
    UPDATE zdh_wf_task SET status = 'D', decision = 'F', decided_at = @ls_old-decided_at, decided_by = @iv_user
      WHERE task_id = @iv_task AND status = 'O'.
    IF sy-dbcnt = 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    ls_new-task_id = uuid( ).
    " Vekil okuma/karar anında çözülür (ZCL_DH_WF_ASSIGN=>resolve ile aynı kural).
    ls_new-assignee = iv_to.
    INSERT zdh_wf_task FROM @ls_new.
    lo_engine->log( iv_step = ls_old-step_id iv_event = 'FORWARD' iv_user = iv_user
                    iv_detail = |{ ls_old-assignee }>{ ls_new-assignee }| ).
    DATA(lo_notify) = notifier( ).
    IF lo_notify IS BOUND.
      lo_notify->task_opened( ls_new ).
    ENDIF.
  ENDMETHOD.

  METHOD reassign.
    SELECT SINGLE inst_id FROM zdh_wf_task WHERE task_id = @iv_task INTO @DATA(lv_inst).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    DATA(lo_engine) = for_inst( lv_inst ).
    SELECT SINGLE * FROM zdh_wf_task WHERE task_id = @iv_task INTO @DATA(ls_task).
    IF sy-subrc <> 0 OR ls_task-status <> 'O'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    IF user_ok( iv_to ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '011' iv_v1 = 'ToUser' iv_v2 = iv_to ).
    ENDIF.
    DATA(lv_from) = ls_task-assignee.
    ls_task-assignee = iv_to.
    UPDATE zdh_wf_task SET assignee = @iv_to WHERE task_id = @iv_task AND status = 'O'.
    lo_engine->log( iv_step = ls_task-step_id iv_event = 'FORWARD' iv_user = iv_user
                    iv_detail = |{ lv_from }>{ ls_task-assignee }| ).
    DATA(lo_notify) = notifier( ).
    IF lo_notify IS BOUND.
      lo_notify->task_opened( ls_task ).
    ENDIF.
  ENDMETHOD.

  METHOD remind.
    SELECT * FROM zdh_wf_task WHERE inst_id = @iv_inst AND status = 'O' INTO TABLE @DATA(lt_open).
    IF lt_open IS INITIAL.
      RETURN.
    ENDIF.
    SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @DATA(ls_inst).
    DATA(lo_engine) = NEW zcl_dh_wf_engine( ls_inst ).
    DATA(lo_notify) = notifier( ).
    LOOP AT lt_open INTO DATA(ls_task).
      IF lo_notify IS BOUND.
        lo_notify->task_reminder( ls_task ).
      ENDIF.
      lo_engine->log( iv_step = ls_task-step_id iv_event = 'REMIND' iv_user = iv_user
                      iv_detail = CONV #( ls_task-assignee ) ).
      rv_count = rv_count + 1.
    ENDLOOP.
  ENDMETHOD.

  METHOD escalate.
    DATA(lv_now) = COND timestampl( WHEN iv_now IS INITIAL THEN now( ) ELSE iv_now ).
    SELECT * FROM zdh_wf_task
      WHERE status = 'O' AND escalated = @abap_false AND due_at <> 0 AND due_at < @lv_now
      ORDER BY due_at
      INTO TABLE @DATA(lt_late).
    DATA(lo_notify) = notifier( ).
    LOOP AT lt_late INTO DATA(ls_task).
      TRY.
          DATA(lo_engine) = for_inst( ls_task-inst_id ).
        CATCH zcx_dh.
          CONTINUE.
      ENDTRY.
      DATA(ls_step) = lo_engine->mo_graph->step( ls_task-step_id ).
      DATA(lv_act) = COND char1( WHEN ls_step-sla_act IS INITIAL THEN 'n' ELSE ls_step-sla_act ).
      DATA(lv_mgr) = zcl_dh_wf_assign=>manager_of( zcl_dh_wf_assign=>unit_of( ls_task-assignee ) ).
      IF lv_mgr IS INITIAL OR lv_mgr = ls_task-assignee.
        lv_mgr = lo_engine->mv_owner.
      ENDIF.
      " Koşullu yazım: bu döngüde kardeş görev (ör. "herhangi biri" kuralında) iptal edildiyse ya da kullanıcı
      " arada karar verdiyse satır artık açık değildir; eski satır geri yazılmaz, görev atlanır.
      UPDATE zdh_wf_task SET escalated = @abap_true
        WHERE task_id = @ls_task-task_id AND status = 'O' AND escalated = @abap_false.
      IF sy-dbcnt = 0.
        CONTINUE.
      ENDIF.
      ls_task-escalated = abap_true.
      lo_engine->log( iv_step = ls_task-step_id iv_event = 'ESCALATE' iv_detail = |{ lv_act } { lv_mgr }| ).
      TRY.
          CASE lv_act.
            WHEN 'd'.
              IF lv_mgr IS NOT INITIAL AND lv_mgr <> ls_task-assignee.
                reassign( iv_task = ls_task-task_id iv_to = lv_mgr iv_user = sy-uname ).
              ENDIF.
            WHEN 'a'.
              ls_task-status = 'D'.
              ls_task-decision = 'A'.
              ls_task-decided_at = lv_now.
              ls_task-decided_by = sy-uname.
              UPDATE zdh_wf_task SET status = 'D', decision = 'A', decided_at = @lv_now, decided_by = @sy-uname
                WHERE task_id = @ls_task-task_id AND status = 'O'.
              IF sy-dbcnt = 0.
                CONTINUE.
              ENDIF.
              lo_engine->log( iv_step = ls_task-step_id iv_event = 'DECIDE' iv_user = sy-uname iv_detail = `A SLA` ).
              TRY.
                  lo_engine->complete_step( is_task = ls_task iv_decision = 'A' iv_actor = ls_task-assignee ).
                CATCH zcx_dh INTO DATA(lx_step).
                  lo_engine->fail_error( iv_step = ls_task-step_id ix_error = lx_step ).
              ENDTRY.
            WHEN OTHERS.
              IF lo_notify IS BOUND AND lv_mgr IS NOT INITIAL.
                lo_notify->task_overdue( is_task = ls_task iv_to = lv_mgr ).
              ENDIF.
          ENDCASE.
        CATCH zcx_dh INTO DATA(lx_error).
          lo_engine->log( iv_step = ls_task-step_id iv_event = 'ERROR' iv_detail = lx_error->get_text( ) ).
      ENDTRY.
      rv_count = rv_count + 1.
    ENDLOOP.
  ENDMETHOD.

  METHOD can_decide.
    " Görev listesiyle (ZI_DH_TaskVisible) aynı kural: o gün geçerli her vekil karar verebilir.
    rv_ok = xsdbool( iv_user = is_task-assignee
                     OR zcl_dh_wf_assign=>is_substitute( iv_uname = is_task-assignee iv_subst = iv_user
                                                         iv_date  = today( ) ) = abap_true ).
  ENDMETHOD.

  METHOD now.
    IF gv_seams = abap_true AND gv_test_now IS NOT INITIAL.
      rv_now = gv_test_now.
      RETURN.
    ENDIF.
    GET TIME STAMP FIELD rv_now.
  ENDMETHOD.

  METHOD set_test_seams.
    go_notify = io_notify.
    gv_test_now = iv_now.
    gv_seams = xsdbool( io_notify IS BOUND OR iv_now IS NOT INITIAL ).
  ENDMETHOD.

  METHOD constructor.
    ms_inst = is_inst.
    mo_graph = zcl_dh_wf_graph=>load( iv_flow = is_inst-flow_id iv_ver = is_inst-ver ).
    IF iv_given = abap_true.
      ms_doc = is_doc.
      mt_index = it_index.
      mv_index_given = abap_true.
    ELSE.
      SELECT SINGLE * FROM zdh_doc WHERE doc_id = @is_inst-doc_id INTO @ms_doc.
    ENDIF.
    SELECT SINGLE owner FROM zdh_wf WHERE flow_id = @is_inst-flow_id AND ver = @is_inst-ver INTO @mv_owner.
  ENDMETHOD.

  METHOD enter.
    CHECK ms_inst-status = 'R'.
    mv_auto = mv_auto + 1.
    IF mv_auto > gc_max_auto.
      fail( iv_msgno = '078' iv_step = iv_step ).
      RETURN.
    ENDIF.
    DATA(ls_step) = mo_graph->step( iv_step ).
    IF ls_step IS INITIAL.
      fail( iv_msgno = '077' iv_step = iv_step ).
      RETURN.
    ENDIF.
    CASE ls_step-kind.
      WHEN 'end'.
        finish( 'C' ).
      WHEN 'task' OR 'review' OR 'parallel'.
        open_tasks( is_step = ls_step iv_actor = iv_actor ).
      WHEN 'start' OR 'gateway'.
        proceed( iv_step = iv_step iv_decision = 'A' iv_actor = iv_actor ).
      WHEN 'final'.
        final_step( iv_step ).
      WHEN 'assign'.
        IF run_assign( ls_step ) = abap_true.
          proceed( iv_step = iv_step iv_decision = 'A' iv_actor = iv_actor ).
        ENDIF.
      WHEN 'sap' OR 'code'.
        system_step( is_step = ls_step iv_actor = iv_actor ).
      WHEN 'mail'.
        DATA(lo_notify) = notifier( ).
        IF lo_notify IS BOUND.
          lo_notify->step_mail( is_inst = ms_inst is_step = ls_step ).
        ENDIF.
        log( iv_step = iv_step iv_event = 'SKIP' iv_detail = `mail` ).
        proceed( iv_step = iv_step iv_decision = 'A' iv_actor = iv_actor ).
      WHEN OTHERS.
        " esign: sağlayıcı bağlanana kadar atlanır; timer, sub: çalışmaz (M2 Ruling 2).
        log( iv_step = iv_step iv_event = 'SKIP' iv_detail = CONV #( ls_step-kind ) ).
        proceed( iv_step = iv_step iv_decision = 'A' iv_actor = iv_actor ).
    ENDCASE.
  ENDMETHOD.

  METHOD proceed.
    DATA lv_target TYPE zdh_wf_step_id.
    CHECK ms_inst-status = 'R'.
    DATA(lt_out) = mo_graph->outgoing( iv_step ).
    DATA(ls_ctx) = ctx( ).
    " Bekleyen değişiklik yalnız bir kenar koşulu soruyorsa hesaplanır (belge içeriği okunur).
    IF line_exists( lt_out[ c_field = 'PENDING_CHANGES' ] ).
      ls_ctx-pending_changes = pending_changes( ).
    ENDIF.

    CASE iv_decision.
      WHEN 'B'.
        LOOP AT lt_out INTO DATA(ls_edge) WHERE is_return = abap_true AND is_error = abap_false.
          lv_target = ls_edge-tgt.
          EXIT.
        ENDLOOP.
        IF lv_target IS INITIAL.
          lv_target = previous_task_step( iv_step ).
        ENDIF.
        IF lv_target IS INITIAL.
          fail( iv_msgno = '077' iv_step = iv_step ).
          RETURN.
        ENDIF.
        go_back( iv_target = lv_target iv_actor = iv_actor ).
        RETURN.

      WHEN 'R'.
        ls_ctx-last_decision = 'R'.
        DATA(lo_env) = vars( ls_ctx ).
        " Redde yalnız kararı soran kenarlar bakılır: DECISION alanı ya da DOC.DECISION'a başvuran ifade.
        LOOP AT lt_out INTO ls_edge WHERE is_return = abap_false AND is_error = abap_false.
          IF NOT ( ( ls_edge-c_expr IS INITIAL AND ls_edge-c_field = 'DECISION' )
                   OR zcl_dh_wf_expr=>refs_doc_field( iv_expr = ls_edge-c_expr iv_field = `DECISION` ) = abap_true ).
            CONTINUE.
          ENDIF.
          IF cond_ok( is_edge = ls_edge is_ctx = ls_ctx io_env = lo_env ) = abap_true.
            lv_target = ls_edge-tgt.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_target IS NOT INITIAL.
          enter( iv_step = lv_target iv_actor = iv_actor ).
          RETURN.
        ENDIF.
        " İade kararı olmayan adımda (ör. WF02 "Reddet: revizyon") red, iade kenarını izler.
        DATA(ls_step) = mo_graph->step( iv_step ).
        IF ls_step-decisions NS 'B'.
          LOOP AT lt_out INTO ls_edge WHERE is_return = abap_true AND is_error = abap_false.
            go_back( iv_target = ls_edge-tgt iv_actor = iv_actor ).
            RETURN.
          ENDLOOP.
        ENDIF.
        finish( 'J' ).
        RETURN.

      WHEN OTHERS.
        " Koşulu sağlayan ilk kenar; yoksa koşulsuz (varsayılan) kenar. Koşullu iade kenarı (WF02
        " "Evet: yeni tur") yeni tur açar. Koşullu: C_FIELD ya da C_EXPR dolu. Hata kenarları (IS_ERROR) yalnız
        " sistem adımı hatasında izlenir.
        lo_env = vars( ls_ctx ).
        LOOP AT lt_out INTO ls_edge WHERE is_error = abap_false.
          IF ls_edge-c_field IS INITIAL AND ls_edge-c_expr IS INITIAL.
            CONTINUE.
          ENDIF.
          IF cond_ok( is_edge = ls_edge is_ctx = ls_ctx io_env = lo_env ) = abap_true.
            IF ls_edge-is_return = abap_true.
              go_back( iv_target = ls_edge-tgt iv_actor = iv_actor ).
              RETURN.
            ENDIF.
            lv_target = ls_edge-tgt.
            EXIT.
          ENDIF.
        ENDLOOP.
        IF lv_target IS INITIAL.
          LOOP AT lt_out INTO ls_edge
               WHERE is_return = abap_false AND is_error = abap_false AND c_field IS INITIAL AND c_expr IS INITIAL.
            lv_target = ls_edge-tgt.
            EXIT.
          ENDLOOP.
        ENDIF.
        IF lv_target IS INITIAL.
          fail( iv_msgno = '077' iv_step = iv_step ).
          RETURN.
        ENDIF.
        enter( iv_step = lv_target iv_actor = iv_actor ).
    ENDCASE.
  ENDMETHOD.

  METHOD cond_ok.
    rv_ok = zcl_dh_wf_cond=>eval( EXPORTING is_edge  = is_edge
                                            is_ctx   = is_ctx
                                            io_env   = io_env
                                  IMPORTING ev_error = DATA(lv_error) ).
    IF lv_error IS NOT INITIAL.
      log( iv_step = is_edge-src iv_event = 'ERROR' iv_detail = lv_error ).
    ENDIF.
  ENDMETHOD.

  METHOD vars.
    ro = NEW #( iv_inst = ms_inst-inst_id it_defs = mo_graph->mt_vars is_ctx = is_ctx is_doc = ms_doc ).
  ENDMETHOD.

  METHOD run_assign.
    DATA(lo_vars) = vars( ctx( ) ).
    TRY.
        LOOP AT assign_lines( is_step-settings ) INTO DATA(lv_line).
          DATA(ls_asg) = parse_assign( lv_line ).
          lo_vars->set( iv_name = ls_asg-name
                        is_val  = zcl_dh_wf_expr=>eval( iv_expr = ls_asg-expr io_env = lo_vars ) ).
          " Yalnız ad: değer gizli bilgi taşıyabilir.
          log( iv_step = is_step-step_id iv_event = 'VARSET' iv_detail = ls_asg-name ).
        ENDLOOP.
        rv_ok = abap_true.
      CATCH zcx_dh INTO DATA(lx_error).
        " Değer günlüğe girmez (192 yalnız adla).
        fail_text( iv_step = is_step-step_id iv_text = zcl_dh_wf_vars=>safe_text( lx_error ) ).
    ENDTRY.
  ENDMETHOD.

  METHOD assign_lines.
    TYPES: BEGIN OF ty_set,
             lines TYPE string_table,
           END OF ty_set.
    DATA ls_set TYPE ty_set.
    TRY.
        /ui2/cl_json=>deserialize( EXPORTING json = iv_json CHANGING data = ls_set ).
      CATCH cx_root.
        CLEAR ls_set.
    ENDTRY.
    LOOP AT ls_set-lines INTO DATA(lv_line).
      IF condense( lv_line ) <> ``.
        APPEND lv_line TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD parse_assign.
    FIND FIRST OCCURRENCE OF `=` IN iv_line MATCH OFFSET DATA(lv_off).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '178' iv_v1 = '1' iv_v2 = iv_line ).
    ENDIF.
    rs-name = to_upper( condense( substring( val = iv_line len = lv_off ) ) ).
    IF NOT matches( val = rs-name pcre = `[A-Z][A-Z0-9_]{0,29}` ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '180' iv_v1 = rs-name ).
    ENDIF.
    rs-expr = substring( val = iv_line off = lv_off + 1 ).
  ENDMETHOD.

  METHOD system_step.
    DATA(ls_sys) = settings_sys( is_step-settings ).
    " Eski (func'sız) sap adımı bugünkü gibi atlanır.
    IF is_step-kind = 'sap' AND ls_sys-func IS INITIAL.
      log( iv_step = is_step-step_id iv_event = 'SKIP' iv_detail = `sap` ).
      proceed( iv_step = is_step-step_id iv_decision = 'A' iv_actor = iv_actor ).
      RETURN.
    ENDIF.
    " Bu örnekte (herhangi bir turda) başarıyla bitmiş adım, rerun yoksa yeniden çalışmaz.
    IF ls_sys-rerun = abap_false.
      SELECT SINGLE @abap_true FROM zdh_wf_queue
        WHERE inst_id = @ms_inst-inst_id AND step_id = @is_step-step_id AND status = 'D'
        INTO @DATA(lv_done).
      IF lv_done = abap_true.
        log( iv_step = is_step-step_id iv_event = 'SKIP' iv_detail = `done` ).
        proceed( iv_step = is_step-step_id iv_decision = 'A' iv_actor = iv_actor ).
        RETURN.
      ENDIF.
    ENDIF.
    " Bu turda bekleyen ya da çalışan satır varsa ikincisi yazılmaz (eski turun satırları engellemez;
    " koşucu eski turun W satırını S yapar).
    SELECT SINGLE @abap_true FROM zdh_wf_queue
      WHERE inst_id = @ms_inst-inst_id AND step_id = @is_step-step_id AND round = @ms_inst-round
        AND ( status = 'W' OR status = 'R' )
      INTO @DATA(lv_open).
    IF lv_open = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_now) = now( ).
    DATA(ls_row) = VALUE zdh_wf_queue( queue_id   = uuid( )
                                       inst_id    = ms_inst-inst_id
                                       step_id    = is_step-step_id
                                       round      = ms_inst-round
                                       kind       = is_step-kind
                                       status     = 'W'
                                       next_at    = lv_now
                                       created_at = lv_now ).
    INSERT zdh_wf_queue FROM @ls_row.
    log( iv_step = is_step-step_id iv_event = 'SYSQUEUE'
         iv_detail = COND #( WHEN is_step-kind = 'code' THEN ls_sys-class ELSE ls_sys-func ) ).
  ENDMETHOD.

  METHOD follow_error.
    DATA(lt_out) = mo_graph->outgoing( iv_step ).
    LOOP AT lt_out INTO DATA(ls_edge) WHERE is_error = abap_true.
      enter( iv_step = ls_edge-tgt iv_actor = iv_actor ).
      RETURN.
    ENDLOOP.
    fail( iv_msgno = '187' iv_step = iv_step ).
  ENDMETHOD.

  METHOD resume_system_step.
    DATA(lo_engine) = for_inst( iv_inst ).
    DATA(ls_step) = lo_engine->mo_graph->step( iv_step ).
    IF ls_step-kind <> 'sap' AND ls_step-kind <> 'code'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
    " Örnek bu adımda bekliyor olmalı: ikinci resume ya da kuyruğa girmemiş adım örneği ilerletmez.
    DATA(lv_round) = lo_engine->ms_inst-round.
    SELECT SINGLE @abap_true FROM zdh_wf_queue
      WHERE inst_id = @iv_inst AND step_id = @iv_step AND round = @lv_round AND ( status = 'R' OR status = 'E' )
      INTO @DATA(lv_waiting).
    IF lv_waiting = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
    " Kim adına: örneği başlatan (işi çalıştıran sistem kullanıcısı değil).
    DATA(lv_actor) = lo_engine->ms_inst-started_by.
    TRY.
        IF iv_ok = abap_true.
          " Satır proceed'den önce D: aynı turda bu adıma geri dönen yol (sap → atama → geçit → sap)
          " açık satıra takılmaz; rerun yoksa "done" ile atlanır, rerun'da yeni W satırı yazılır.
          " Koşucunun sonraki D güncellemesi zararsız tekrardır.
          DATA(lv_now) = now( ).
          UPDATE zdh_wf_queue SET status = 'D', finished_at = @lv_now
            WHERE inst_id = @iv_inst AND step_id = @iv_step AND round = @lv_round AND status = 'R'.
          lo_engine->log( iv_step = iv_step iv_event = 'SYSOK' ).
          lo_engine->proceed( iv_step = iv_step iv_decision = space iv_actor = lv_actor ).
          RETURN.
        ENDIF.
        lo_engine->log( iv_step = iv_step iv_event = 'SYSERR' iv_detail = iv_error ).
        CASE settings_sys( ls_step-settings )-on_error.
          WHEN `branch`.
            lo_engine->follow_error( iv_step = iv_step iv_actor = lv_actor ).
          WHEN `wait`.
            " Kuyruk satırı E kalır; yönetici yeniden dener ya da atlar.
            RETURN.
          WHEN OTHERS.
            " iv_error zaten ileti metni (çoğu kez 189): yeniden sarılmaz, MESSAGE WITH'in 50 karakterine kesilmez.
            IF iv_error IS INITIAL.
              lo_engine->fail( iv_msgno = '189' iv_step = iv_step ).
            ELSE.
              lo_engine->fail_text( iv_step = iv_step iv_text = |189 { iv_error }| ).
            ENDIF.
        ENDCASE.
      CATCH zcx_dh INTO DATA(lx_error).
        lo_engine->fail_error( iv_step = iv_step ix_error = lx_error ).
    ENDTRY.
  ENDMETHOD.

  METHOD check_system_step.
    rs = waiting_engine( iv_inst = iv_inst iv_lock = abap_false )->waiting_row( ).
  ENDMETHOD.

  METHOD retry_system_step.
    DATA(lo_engine) = waiting_engine( iv_inst = iv_inst iv_lock = abap_true ).
    DATA(ls_row) = lo_engine->waiting_row( ).
    DATA(lv_now) = now( ).
    " Koşullu: arada koşucu ya da başka yönetici satıra dokunduysa yazılmaz.
    UPDATE zdh_wf_queue SET status = 'W', attempts = 0, next_at = @lv_now, finished_at = 0, no_resume = @abap_false
      WHERE queue_id = @ls_row-queue_id AND status = 'E'.
    IF sy-dbcnt = 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
    lo_engine->log( iv_step = ls_row-step_id iv_event = 'SYSRETRY' iv_user = iv_actor ).
  ENDMETHOD.

  METHOD skip_system_step.
    DATA(lv_reason) = condense( CONV string( iv_reason ) ).
    IF lv_reason IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '191' ).
    ENDIF.
    DATA(lo_engine) = waiting_engine( iv_inst = iv_inst iv_lock = abap_true ).
    DATA(ls_row) = lo_engine->waiting_row( ).
    DATA(lv_now) = now( ).
    UPDATE zdh_wf_queue SET status = 'S', finished_at = @lv_now
      WHERE queue_id = @ls_row-queue_id AND status = 'E'.
    IF sy-dbcnt = 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
    lo_engine->log( iv_step = ls_row-step_id iv_event = 'SYSSKIP' iv_user = iv_actor iv_detail = lv_reason ).
    TRY.
        " Normal kenar (başarı gibi); sonraki adımlar örneği başlatan adına.
        lo_engine->proceed( iv_step     = ls_row-step_id
                            iv_decision = space
                            iv_actor    = lo_engine->ms_inst-started_by ).
      CATCH zcx_dh INTO DATA(lx_error).
        lo_engine->fail_error( iv_step = ls_row-step_id ix_error = lx_error ).
    ENDTRY.
  ENDMETHOD.

  METHOD waiting_engine.
    DATA ls_inst TYPE zdh_wf_inst.
    IF iv_lock = abap_true.
      SELECT SINGLE FOR UPDATE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @ls_inst.
    ELSE.
      SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @ls_inst.
    ENDIF.
    IF sy-subrc <> 0 OR ls_inst-status <> 'R'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
    ro = NEW #( ls_inst ).
  ENDMETHOD.

  METHOD waiting_row.
    " Güncel turda en son yazılan satır; örnek tek yolda ilerler, bekleyen adım bu satırın adımıdır.
    SELECT * FROM zdh_wf_queue
      WHERE inst_id = @ms_inst-inst_id AND round = @ms_inst-round
      ORDER BY created_at DESCENDING, queue_id DESCENDING
      INTO @rs UP TO 1 ROWS.
    ENDSELECT.
    IF sy-subrc <> 0 OR rs-status <> 'E'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
    DATA(ls_step) = mo_graph->step( rs-step_id ).
    IF rs-no_resume = abap_false AND settings_sys( ls_step-settings )-on_error <> `wait`.
      " resume onError stop/branch uyguladı: örnek bu adımda beklemiyor.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
  ENDMETHOD.

  METHOD sys_env.
    SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @DATA(ls_inst).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    DATA(lo_engine) = NEW zcl_dh_wf_engine( ls_inst ).
    rs-step = lo_engine->mo_graph->step( iv_step ).
    IF rs-step-kind <> 'sap' AND rs-step-kind <> 'code'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '190' ).
    ENDIF.
    rs-set = settings_sys( rs-step-settings ).
    DATA(ls_ctx) = lo_engine->ctx( ).
    rs-doc = lo_engine->ms_doc.
    rs-index = ls_ctx-index.
    rs-vars = lo_engine->vars( ls_ctx ).
  ENDMETHOD.

  METHOD settings_sys.
    IF iv_json IS NOT INITIAL.
      TRY.
          /ui2/cl_json=>deserialize( EXPORTING json        = iv_json
                                               pretty_name = /ui2/cl_json=>pretty_mode-camel_case
                                     CHANGING  data        = rs ).
        CATCH cx_root.
          CLEAR rs.
      ENDTRY.
    ENDIF.
    rs-func = to_upper( condense( rs-func ) ).
    rs-class = to_upper( condense( rs-class ) ).
    rs-return_var = to_upper( condense( rs-return_var ) ).
    rs-on_error = to_lower( condense( rs-on_error ) ).
    CASE rs-on_error.
      WHEN `r`.
        rs-on_error = `wait`.
        IF rs-retry = 0.
          rs-retry = 3.
        ENDIF.
      WHEN `branch` OR `wait` OR `stop`.
      WHEN OTHERS.
        rs-on_error = `stop`.
    ENDCASE.
    rs-retry = nmax( val1 = 0 val2 = nmin( val1 = gc_max_retry val2 = rs-retry ) ).
    IF rs-wait_min <= 0.
      rs-wait_min = gc_wait_min.
    ENDIF.
    rs-commit = COND #( WHEN to_lower( condense( rs-commit ) ) = `none` THEN `none` ELSE `auto` ).
    LOOP AT rs-in ASSIGNING FIELD-SYMBOL(<ls_in>).
      <ls_in>-param = to_upper( condense( <ls_in>-param ) ).
      <ls_in>-field = to_upper( condense( <ls_in>-field ) ).
    ENDLOOP.
    LOOP AT rs-out ASSIGNING FIELD-SYMBOL(<ls_out>).
      <ls_out>-param = to_upper( condense( <ls_out>-param ) ).
      <ls_out>-field = to_upper( condense( <ls_out>-field ) ).
      <ls_out>-var = to_upper( condense( <ls_out>-var ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD go_back.
    ms_inst-round = ms_inst-round + 1.
    UPDATE zdh_wf_inst SET round = @ms_inst-round WHERE inst_id = @ms_inst-inst_id.
    enter( iv_step = iv_target iv_actor = iv_actor ).
  ENDMETHOD.

  METHOD complete_step.
    DATA lv_outcome TYPE zdh_wf_decision.
    " Aynı anda açılan kardeş görevler (paralel adım ya da birden çok atanan); devredilenler sayılmaz.
    SELECT * FROM zdh_wf_task
      WHERE inst_id = @is_task-inst_id AND step_id = @is_task-step_id AND opened_at = @is_task-opened_at
      INTO TABLE @DATA(lt_sib).
    DELETE lt_sib WHERE decision = 'F'.
    DATA(lv_all) = lines( lt_sib ).
    DATA(lv_yes) = REDUCE i( INIT n = 0 FOR t IN lt_sib WHERE ( decision = 'A' ) NEXT n = n + 1 ).
    DATA(lv_no) = REDUCE i( INIT n = 0 FOR t IN lt_sib WHERE ( decision = 'R' ) NEXT n = n + 1 ).
    DATA(lv_open) = REDUCE i( INIT n = 0 FOR t IN lt_sib WHERE ( status = 'O' ) NEXT n = n + 1 ).

    DATA(ls_step) = mo_graph->step( is_task-step_id ).
    DATA(lv_rule) = COND string( WHEN ls_step-kind <> 'parallel' THEN `any`
                                 WHEN ls_step-assign_rule IS INITIAL THEN `all`
                                 ELSE to_lower( ls_step-assign_rule ) ).
    IF iv_decision = 'B'.
      lv_outcome = 'B'.
    ELSE.
      CASE lv_rule.
        WHEN `all`.
          lv_outcome = COND #( WHEN lv_no > 0 THEN 'R' WHEN lv_open = 0 THEN 'A' ).
        WHEN `maj`.
          lv_outcome = COND #( WHEN lv_yes * 2 > lv_all THEN 'A' WHEN lv_no * 2 >= lv_all THEN 'R' ).
        WHEN OTHERS.
          lv_outcome = COND #( WHEN lv_yes > 0 THEN 'A' WHEN lv_open = 0 THEN 'R' ).
      ENDCASE.
    ENDIF.
    IF lv_outcome IS INITIAL.
      RETURN.
    ENDIF.
    UPDATE zdh_wf_task SET status = 'C'
      WHERE inst_id = @is_task-inst_id AND step_id = @is_task-step_id AND opened_at = @is_task-opened_at
        AND status = 'O'.
    mv_last_decision = lv_outcome.
    proceed( iv_step = is_task-step_id iv_decision = lv_outcome iv_actor = iv_actor ).
  ENDMETHOD.

  METHOD open_tasks.
    DATA(lv_opened) = now( ).
    DATA(lt_who) = zcl_dh_wf_assign=>resolve( is_step       = is_step
                                              iv_org        = ms_doc-org_id
                                              iv_prev_actor = iv_actor
                                              iv_owner      = mv_owner ).
    IF lt_who IS INITIAL.
      fail( iv_msgno = '084' iv_step = is_step-step_id ).
      RETURN.
    ENDIF.
    DATA(lo_notify) = notifier( ).
    LOOP AT lt_who INTO DATA(ls_who).
      DATA(ls_task) = VALUE zdh_wf_task( task_id       = uuid( )
                                         inst_id       = ms_inst-inst_id
                                         step_id       = is_step-step_id
                                         assignee      = ls_who-assignee
                                         orig_assignee = ls_who-orig_assignee
                                         status        = 'O'
                                         prio          = 'N'
                                         opened_at     = lv_opened
                                         due_at        = zcl_dh_wf_sla=>due( iv_opened = lv_opened
                                                                             iv_hours  = is_step-sla_h ) ).
      INSERT zdh_wf_task FROM @ls_task.
      log( iv_step = is_step-step_id iv_event = 'ASSIGN' iv_user = ls_who-assignee
           iv_detail = condense( |{ ls_who-orig_assignee } { ls_who-note }| ) ).
      IF lo_notify IS BOUND.
        lo_notify->task_opened( ls_task ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD finish.
    ms_inst-status = iv_status.
    ms_inst-ended_at = now( ).
    UPDATE zdh_wf_inst SET status = @ms_inst-status, ended_at = @ms_inst-ended_at
      WHERE inst_id = @ms_inst-inst_id.
    UPDATE zdh_wf_task SET status = 'C' WHERE inst_id = @ms_inst-inst_id AND status = 'O'.
    log( iv_event = 'END' iv_detail = CONV #( iv_status ) ).
  ENDMETHOD.

  METHOD fail.
    DATA(lv_v1) = COND string( WHEN iv_v1 IS INITIAL THEN CONV string( iv_step ) ELSE iv_v1 ).
    MESSAGE ID 'ZDH' TYPE 'S' NUMBER iv_msgno WITH lv_v1 INTO DATA(lv_text).
    log( iv_step = iv_step iv_event = 'ERROR' iv_detail = |{ iv_msgno } { lv_text }| ).
    finish( 'X' ).
  ENDMETHOD.

  METHOD fail_error.
    fail_text( iv_step = iv_step iv_text = ix_error->get_text( ) ).
  ENDMETHOD.

  METHOD fail_text.
    log( iv_step = iv_step iv_event = 'ERROR' iv_detail = iv_text ).
    finish( 'X' ).
  ENDMETHOD.

  METHOD user_ok.
    IF gv_seams = abap_true.
      rv_ok = abap_true.
      RETURN.
    ENDIF.
    SELECT SINGLE @abap_true FROM usr02 WHERE bname = @iv_user AND uflag = 0 INTO @rv_ok.
  ENDMETHOD.

  METHOD pending_changes.
    SELECT SINGLE file_name FROM zdh_doc_ver WHERE doc_id = @ms_doc-doc_id AND ver_no = @ms_doc-cur_ver
      INTO @DATA(lv_file).
    IF sy-subrc <> 0 OR zcl_dh_version=>file_kind( lv_file ) <> 'DOCX'.
      RETURN.
    ENDIF.
    rv = zcl_dh_docx=>count( zcl_dh_version=>content( iv_doc = ms_doc-doc_id iv_ver = ms_doc-cur_ver ) ).
  ENDMETHOD.

  METHOD final_step.
    " Açık değişiklik varken nihai sürüm yazılmaz (132); yoksa ZDH_FINAL_JOB'a istek bırakılır ve
    " örnek bekler. Aynı örnekte ikinci nihai adım (yeni turdan sonra) eski isteğin yerine geçer.
    DATA(lv_pending) = pending_changes( ).
    IF lv_pending > 0.
      fail( iv_msgno = '132' iv_step = iv_step iv_v1 = |{ lv_pending }| ).
      RETURN.
    ENDIF.
    DATA(ls_req) = VALUE zdh_final_req( inst_id = ms_inst-inst_id
                                        doc_id  = ms_inst-doc_id
                                        step_id = iv_step
                                        req_at  = now( )
                                        status  = 'W' ).
    MODIFY zdh_final_req FROM @ls_req.
    log( iv_step = iv_step iv_event = 'WAIT' iv_detail = `final` ).
  ENDMETHOD.

  METHOD resume.
    SELECT SINGLE step_id FROM zdh_final_req WHERE inst_id = @iv_inst AND status = 'W' INTO @DATA(lv_step).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    DATA(lo_engine) = for_inst( iv_inst ).
    lo_engine->log( iv_step = CONV #( lv_step ) iv_event = 'RESUME' iv_detail = `final` ).
    lo_engine->proceed( iv_step = CONV #( lv_step ) iv_decision = 'A' iv_actor = sy-uname ).
  ENDMETHOD.

  METHOD ctx.
    rs = VALUE #( doctype       = ms_doc-doctype
                  org_id        = ms_doc-org_id
                  sector_id     = zcl_dh_wf_assign=>sector_of( ms_doc-org_id )
                  last_decision = mv_last_decision ).
    DATA(lt_index) = mt_index.
    IF mv_index_given = abap_false.
      SELECT * FROM zdh_index WHERE doc_id = @ms_doc-doc_id INTO TABLE @lt_index.
    ENDIF.
    LOOP AT lt_index INTO DATA(ls_index).
      " Değeri olmayan alan hiçbir koşulu sağlamaz: boş satır "0" diye karşılaştırılmasın.
      IF ls_index-value_c IS INITIAL AND ls_index-value_d IS INITIAL AND ls_index-value_n IS INITIAL.
        CONTINUE.
      ENDIF.
      DATA(lv_value) = COND string( WHEN ls_index-value_c IS NOT INITIAL THEN condense( CONV string( ls_index-value_c ) )
                                    WHEN ls_index-value_d IS NOT INITIAL THEN CONV string( ls_index-value_d )
                                    ELSE condense( |{ ls_index-value_n }| ) ).
      INSERT VALUE #( fieldname = to_upper( ls_index-fieldname ) value = lv_value ) INTO TABLE rs-index.
    ENDLOOP.
  ENDMETHOD.

  METHOD previous_task_step.
    " Grafikte geriye (iade olmayan gelen kenarlar) yürür; bu örnekte karar verilmiş en yakın görev adımı.
    " Son karar günlüğüne bakmak bir iade döngüsünden sonra ileriye gönderiyordu (t3 -> t2 iadesinden sonra t2 iade).
    DATA lt_queue TYPE STANDARD TABLE OF zdh_wf_step_id WITH EMPTY KEY.
    DATA lt_seen TYPE SORTED TABLE OF zdh_wf_step_id WITH UNIQUE KEY table_line.
    SELECT DISTINCT step_id FROM zdh_wf_log
      WHERE inst_id = @ms_inst-inst_id AND event = 'DECIDE'
      INTO TABLE @DATA(lt_decided).
    DATA(lt_edges) = mo_graph->graph( )-edges.
    APPEND iv_current TO lt_queue.
    INSERT iv_current INTO TABLE lt_seen.
    WHILE lt_queue IS NOT INITIAL.
      DATA(lv_at) = lt_queue[ 1 ].
      DELETE lt_queue INDEX 1.
      LOOP AT lt_edges INTO DATA(ls_edge) WHERE tgt = lv_at AND is_return = abap_false.
        INSERT ls_edge-src INTO TABLE lt_seen.
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
        DATA(lv_kind) = mo_graph->step( ls_edge-src )-kind.
        IF ( lv_kind = 'task' OR lv_kind = 'parallel' ) AND line_exists( lt_decided[ step_id = ls_edge-src ] ).
          rv_id = ls_edge-src.
          RETURN.
        ENDIF.
        APPEND ls_edge-src TO lt_queue.
      ENDLOOP.
    ENDWHILE.
  ENDMETHOD.

  METHOD log.
    DATA lv_no TYPE i.
    SELECT MAX( log_no ) FROM zdh_wf_log WHERE inst_id = @ms_inst-inst_id INTO @lv_no.
    DATA(ls_log) = VALUE zdh_wf_log( inst_id = ms_inst-inst_id
                                     log_no  = lv_no + 1
                                     logged_at = now( )
                                     step_id = iv_step
                                     event   = iv_event
                                     uname   = iv_user
                                     detail  = iv_detail ).
    INSERT zdh_wf_log FROM @ls_log.
  ENDMETHOD.

  METHOD notifier.
    IF gv_seams = abap_false AND go_notify IS NOT BOUND.
      go_notify = zcl_dh_wf_notify=>create( ).
    ENDIF.
    ro = go_notify.
  ENDMETHOD.

  METHOD uuid.
    TRY.
        rv_id = cl_system_uuid=>create_uuid_x16_static( ).
      CATCH cx_uuid_error INTO DATA(lx_uuid).
        RAISE EXCEPTION NEW zcx_dh( previous = lx_uuid ).
    ENDTRY.
  ENDMETHOD.

  METHOD today.
    " Görev listesi (ZI_DH_TaskVisible, $session.system_date) ve bildirimler sistem tarihini kullanır; aynı gün.
    rv_date = sy-datum.
  ENDMETHOD.

  METHOD open_task.
    SELECT SINGLE * FROM zdh_wf_task WHERE task_id = @iv_task INTO @rs.
    IF sy-subrc <> 0 OR rs-status <> 'O'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    IF can_decide( is_task = rs iv_user = iv_user ) = abap_false.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '074' ).
    ENDIF.
  ENDMETHOD.

  METHOD for_inst.
    " FOR UPDATE: örnek satırı bu LUW'un sonuna dek kilitlenir; aynı örnekte karar, devir, iş ve günlük
    " numarası (log, MAX+1) sıraya girer (M2 incelemesi #4).
    SELECT SINGLE FOR UPDATE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @DATA(ls_inst).
    IF sy-subrc <> 0 OR ls_inst-status <> 'R'.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '073' ).
    ENDIF.
    ro = NEW #( ls_inst ).
  ENDMETHOD.
ENDCLASS.
