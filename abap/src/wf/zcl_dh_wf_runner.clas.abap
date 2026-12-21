"! <p class="shorttext synchronized">DocHub flow system step queue runner</p>
"! ZDH_WF_QUEUE koşucusu (rapor ZDH_WF_RUN, SM36 dakikada bir). COMMIT ve ROLLBACK yalnız burada ve raporda.
"! Her satır: ENQUEUE (EZDH_WF_QUEUE, _SCOPE 1) → koşullu W→R UPDATE (sy-dbcnt = 0 ise atla) → COMMIT →
"! örnek R değilse satır S → değilse adım kendi LUW'unda çalışır:
"! örnek turu satırın turundan farklıysa (eski tur) satır S, adım çalışmaz;
"! başarı: (commit auto) BAPI_TRANSACTION_COMMIT (RETURN E/A → hata) → resume_system_step( ok ) → satır D → COMMIT;
"! hata: ROLLBACK (auto: BAPI_TRANSACTION_ROLLBACK) → ATTEMPTS+1 → retry kaldıysa W + NEXT_AT + SYSRETRY,
"! yoksa E + LAST_ERROR (+ returnVar yeniden yazılır) → resume_system_step( ok = false ) → COMMIT.
"! Sonra DEQUEUE (her yolda).
"! Beklenmeyen istisna (cx_root) satırın işini durdurur: ROLLBACK WORK, satır E (189 + istisna sınıfı),
"! resume yok; toplu çalıştırma sonraki satırla sürer.
"! Sahiplenme zamanı NEXT_AT'e yazılır: 30 dakikadan uzun R kalan satır (iş süreci çöktü; BAPI COMMIT
"! edilmiş olabilir) çalıştırma başında E 'abandoned' olur, SYSERR loglanır; resume çağrılmaz: örnek adımda
"! bekler (onError wait gibi), yönetici SAP'de bakıp atlar ya da yeniden dener.
"! resume çağrılmadan E yapılan satırlarda (terk edilmiş, beklenmeyen istisna) NO_RESUME = X: yönetici
"! eylemleri (zcl_dh_wf_engine=>retry_system_step / skip_system_step) örneğin hâlâ beklediğini buradan bilir.
"! Test modu: hiçbir COMMIT yapılmaz, her satırdan sonra ROLLBACK.
"! LAST_ERROR ve günlükte parametre ya da değişken değeri yoktur (safe_text).
CLASS zcl_dh_wf_runner DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS gc_stale_min TYPE i VALUE 30.
    CONSTANTS gc_abandoned TYPE string VALUE `abandoned`.

    "! Vadesi gelen W satırlarını (en çok iv_max) çalıştırır; işlenen (sahiplenilen) satır sayısı.
    CLASS-METHODS run
      IMPORTING iv_max         TYPE i DEFAULT 50
                iv_test        TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rv_done) TYPE i.
    "! Hata metni (zcl_dh_wf_vars=>safe_text, sistem adımı): 192 değeri &2'de taşır → yalnız değişken
    "! adıyla 189; 178 ifade parçası taşır → sınıf adıyla 189; diğerleri iletinin kendisi.
    CLASS-METHODS safe_text
      IMPORTING ix_error     TYPE REF TO zcx_dh
                iv_class     TYPE csequence
      RETURNING VALUE(rv)    TYPE string.
    "! Sistem adımını çalıştırır; COMMIT/ROLLBACK yok (varsayılan yürütücü ve deneme ZCL_DH_WF_TRY_Q).
    "! sap → ZCL_DH_WF_FCALL; code → izin listesindeki ZIF_DH_WF_ACTION sınıfı (185); diğer tür 190.
    "! iv_inst/iv_step: kod adımı günlüğü (boşsa günlük yazılmaz). iv_collect: sonuçta çıktı değerleri
    "! (yalnız deneme; koşucu istemez).
    CLASS-METHODS execute
      IMPORTING iv_kind    TYPE csequence
                is_env     TYPE zcl_dh_wf_engine=>ty_sys_env
                iv_inst    TYPE zdh_uuid OPTIONAL
                iv_step    TYPE zdh_wf_step_id OPTIONAL
                iv_collect TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rs)  TYPE zcl_dh_wf_fcall=>ty_result.

  PRIVATE SECTION.
    CLASS-DATA go_exec TYPE REF TO lif_exec.
    "! Dikiş açıkken BAPI COMMIT sonucu (verilmezse başarılı).
    CLASS-DATA go_commit TYPE REF TO lif_commit.
    CLASS-DATA gv_seams TYPE abap_bool.
    "! Test dikişi açıkken COMMIT/ROLLBACK yerine yazılan iz (COMMIT, ROLLBACK, BAPI_COMMIT, BAPI_ROLLBACK).
    CLASS-DATA gt_luw TYPE string_table.
    DATA mv_test TYPE abap_bool.
    TYPES tt_var TYPE STANDARD TABLE OF zdh_wf_var WITH EMPTY KEY.

    "! Testler: yürütücü ve dikiş (açıkken COMMIT/ROLLBACK/ENQUEUE yapılmaz, gt_luw'a yazılır).
    CLASS-METHODS set_test_seams
      IMPORTING io_exec   TYPE REF TO lif_exec OPTIONAL
                io_commit TYPE REF TO lif_commit OPTIONAL
                iv_on     TYPE abap_bool DEFAULT abap_true.
    CLASS-METHODS exec RETURNING VALUE(ro) TYPE REF TO lif_exec.
    CLASS-METHODS run_code
      IMPORTING is_env     TYPE zcl_dh_wf_engine=>ty_sys_env
                iv_inst    TYPE zdh_uuid
                iv_step    TYPE zdh_wf_step_id
                iv_collect TYPE abap_bool
      RETURNING VALUE(rs)  TYPE zcl_dh_wf_fcall=>ty_result.
    METHODS constructor IMPORTING iv_test TYPE abap_bool.
    METHODS recover_stale.
    "! Satırı sahiplenip çalıştırır; sahiplenildiyse abap_true.
    METHODS process
      IMPORTING is_row       TYPE zdh_wf_queue
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS run_row
      IMPORTING is_row TYPE zdh_wf_queue.
    "! Beklenmeyen istisna: ROLLBACK WORK, R satırı E (189 + istisna sınıfı), COMMIT; resume yok.
    METHODS abort
      IMPORTING is_row   TYPE zdh_wf_queue
                ix_error TYPE REF TO cx_root.
    "! Koşulsuz ROLLBACK WORK (test modundan bağımsız).
    METHODS rollback_work.
    "! it_vars verilirse (iv_restore) geri almadan sonra örneğin değişkenleri bu görüntüye döner:
    "! BAPI_TRANSACTION_COMMIT'in COMMIT WORK'ü çıktı değişkenlerini yazmış olabilir.
    "! Son hatada (resume ok = false) returnVar geri almadan sonra io_vars ile yeniden yazılır
    "! (iv_return_text: RETURN'ün ilk E/A/W iletisi; parametre değeri değil).
    METHODS failed
      IMPORTING is_row         TYPE zdh_wf_queue
                is_set         TYPE zcl_dh_wf_engine=>ty_sys_settings
                iv_error       TYPE string
                iv_restore     TYPE abap_bool DEFAULT abap_false
                it_vars        TYPE tt_var OPTIONAL
                io_vars        TYPE REF TO zcl_dh_wf_vars OPTIONAL
                iv_return_text TYPE string OPTIONAL.
    METHODS lock
      IMPORTING iv_id        TYPE zdh_uuid
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS unlock IMPORTING iv_id TYPE zdh_uuid.
    "! LUW sonu: test modunda bir şey yapmaz (satır sonunda geri alınır), değilse COMMIT WORK.
    METHODS save.
    "! Adımın işini geri alır: commit auto ise BAPI_TRANSACTION_ROLLBACK, değilse ROLLBACK WORK.
    METHODS undo IMPORTING is_set TYPE zcl_dh_wf_engine=>ty_sys_settings.
    "! commit auto ise BAPI_TRANSACTION_COMMIT (WAIT); RETURN E/A ise iletisi, değilse boş.
    METHODS bapi_commit
      IMPORTING is_set          TYPE zcl_dh_wf_engine=>ty_sys_settings
      RETURNING VALUE(rv_error) TYPE string.
    METHODS rollback.
    METHODS log
      IMPORTING iv_inst   TYPE zdh_uuid
                iv_step   TYPE zdh_wf_step_id
                iv_event  TYPE zdh_wf_event
                iv_detail TYPE string OPTIONAL.
    CLASS-METHODS cut
      IMPORTING iv_text   TYPE string
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_wf_runner IMPLEMENTATION.
  METHOD run.
    DATA lt_rows TYPE zcl_dh_wf_engine=>tt_queue.
    IF iv_max <= 0.
      RETURN.
    ENDIF.
    CLEAR gt_luw.
    DATA(lo_runner) = NEW zcl_dh_wf_runner( iv_test ).
    lo_runner->recover_stale( ).
    DATA(lv_now) = zcl_dh_wf_engine=>now( ).
    SELECT * FROM zdh_wf_queue
      WHERE status = 'W' AND next_at <= @lv_now
      ORDER BY next_at, queue_id
      INTO TABLE @lt_rows
      UP TO @iv_max ROWS.
    LOOP AT lt_rows INTO DATA(ls_row).
      IF lo_runner->process( ls_row ) = abap_true.
        rv_done = rv_done + 1.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD constructor.
    mv_test = iv_test.
  ENDMETHOD.

  METHOD set_test_seams.
    go_exec = io_exec.
    go_commit = io_commit.
    gv_seams = iv_on.
    CLEAR gt_luw.
  ENDMETHOD.

  METHOD exec.
    IF go_exec IS NOT BOUND.
      go_exec = NEW lcl_exec( ).
    ENDIF.
    ro = go_exec.
  ENDMETHOD.

  METHOD execute.
    CASE iv_kind.
      WHEN 'sap'.
        rs = zcl_dh_wf_fcall=>call( is_set     = is_env-set
                                    io_vars    = is_env-vars
                                    io_env     = is_env-vars
                                    iv_collect = iv_collect ).
      WHEN 'code'.
        rs = run_code( is_env = is_env iv_inst = iv_inst iv_step = iv_step iv_collect = iv_collect ).
      WHEN OTHERS.
        rs-message = zcx_dh=>create( iv_msgno = '190' )->get_text( ).
    ENDCASE.
  ENDMETHOD.

  METHOD run_code.
    DATA lo_action TYPE REF TO zif_dh_wf_action.
    DATA lt_out TYPE zcl_dh_wf_engine=>tt_sys_map.
    DATA(lv_class) = is_env-set-class.
    IF zcl_dh_wf_iface=>is_allowed_class( lv_class ) = abap_false.
      rs-message = zcx_dh=>create( iv_msgno = '185' iv_v1 = lv_class )->get_text( ).
      RETURN.
    ENDIF.
    TRY.
        " Her O parametresi bağlama verilir (eşlenmemişse değişkensiz): yoksa sınıfın set'i 179 verir.
        LOOP AT zcl_dh_wf_iface=>class_params( lv_class ) INTO DATA(ls_param) WHERE direction = 'O'.
          DATA(lv_param) = to_upper( condense( CONV string( ls_param-name ) ) ).
          READ TABLE is_env-set-out INTO DATA(ls_map) WITH KEY param = lv_param.
          APPEND VALUE #( param = lv_param var = COND #( WHEN sy-subrc = 0 THEN ls_map-var ) ) TO lt_out.
        ENDLOOP.
        DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars  = is_env-vars
                                          it_in    = is_env-set-in
                                          it_out   = lt_out
                                          is_doc   = is_env-doc
                                          it_index = is_env-index
                                          iv_inst  = iv_inst
                                          iv_step  = iv_step ).
        CREATE OBJECT lo_action TYPE (lv_class).
        lo_action->execute( lo_ctx ).
        IF iv_collect = abap_true.
          rs-outputs = VALUE #( FOR o IN lo_ctx->out_values( )
                                ( name = o-param value = zcl_dh_wf_expr=>to_text( o-val ) ) ).
        ENDIF.
        lo_ctx->apply_out( ).
        rs-ok = abap_true.
      CATCH zcx_dh INTO DATA(lx_dh).
        rs-message = safe_text( ix_error = lx_dh iv_class = lv_class ).
      CATCH cx_root INTO DATA(lx_root).
        " Sınıfın beklenmeyen istisnası: metni değer içerebilir, yalnız sınıf adları.
        rs-message = zcx_dh=>create(
          iv_msgno = '189'
          iv_v1    = |{ lv_class } { cl_abap_typedescr=>describe_by_object_ref( lx_root )->get_relative_name( ) }| )->get_text( ).
    ENDTRY.
  ENDMETHOD.

  METHOD recover_stale.
    DATA lt_rows TYPE zcl_dh_wf_engine=>tt_queue.
    DATA(lv_now) = zcl_dh_wf_engine=>now( ).
    DATA(lv_limit) = cl_abap_tstmp=>subtractsecs( tstmp = lv_now secs = gc_stale_min * 60 ).
    SELECT * FROM zdh_wf_queue WHERE status = 'R' AND next_at < @lv_limit INTO TABLE @lt_rows.
    LOOP AT lt_rows INTO DATA(ls_row).
      " Kilit tutuluyorsa satır hâlâ çalışıyordur (uzun süren çağrı).
      IF lock( ls_row-queue_id ) = abap_false.
        CONTINUE.
      ENDIF.
      TRY.
          UPDATE zdh_wf_queue SET status = 'E', last_error = @gc_abandoned, finished_at = @lv_now,
                                  no_resume = @abap_true
            WHERE queue_id = @ls_row-queue_id AND status = 'R'.
          IF sy-dbcnt > 0.
            " resume yok: çağrı COMMIT'ten sonra çökmüş olabilir; örnek adımda bekler, yönetici karar verir.
            log( iv_inst = ls_row-inst_id iv_step = ls_row-step_id iv_event = 'SYSERR' iv_detail = gc_abandoned ).
            save( ).
          ENDIF.
          rollback( ).
        CATCH cx_root.
          " Bu satır sonraki çalıştırmaya kalır; toplu çalıştırma durmaz.
          rollback_work( ).
      ENDTRY.
      unlock( ls_row-queue_id ).
    ENDLOOP.
  ENDMETHOD.

  METHOD process.
    IF lock( is_row-queue_id ) = abap_false.
      RETURN.
    ENDIF.
    TRY.
        " Sahiplenme: yalnız hâlâ W ise; NEXT_AT sahiplenme zamanı olur (terk edilmiş satır tespiti).
        DATA(lv_now) = zcl_dh_wf_engine=>now( ).
        UPDATE zdh_wf_queue SET status = 'R', next_at = @lv_now
          WHERE queue_id = @is_row-queue_id AND status = 'W'.
        IF sy-dbcnt = 0.
          unlock( is_row-queue_id ).
          RETURN.
        ENDIF.
        rv_ok = abap_true.
        save( ).

        SELECT SINGLE status, round FROM zdh_wf_inst WHERE inst_id = @is_row-inst_id INTO @DATA(ls_inst).
        IF sy-subrc <> 0 OR ls_inst-status <> 'R' OR ls_inst-round <> is_row-round.
          " İptal edilmiş/bitmiş örnek ya da eski turun satırı: adım çalışmaz.
          UPDATE zdh_wf_queue SET status = 'S', finished_at = @lv_now WHERE queue_id = @is_row-queue_id.
          IF ls_inst-status IS NOT INITIAL.
            log( iv_inst   = is_row-inst_id
                 iv_step   = is_row-step_id
                 iv_event  = 'SYSSKIP'
                 iv_detail = COND #( WHEN ls_inst-status <> 'R' THEN |{ ls_inst-status }|
                                     ELSE |round { is_row-round }| ) ).
          ENDIF.
          save( ).
        ELSE.
          run_row( is_row ).
        ENDIF.
      CATCH cx_root INTO DATA(lx_root).
        " Bir satırın beklenmeyen hatası toplu çalıştırmayı durdurmaz.
        abort( is_row = is_row ix_error = lx_root ).
    ENDTRY.
    rollback( ).
    unlock( is_row-queue_id ).
  ENDMETHOD.

  METHOD run_row.
    DATA ls_res TYPE zcl_dh_wf_fcall=>ty_result.
    DATA ls_set TYPE zcl_dh_wf_engine=>ty_sys_settings.
    DATA lt_vars TYPE tt_var.
    " Değişken görüntüsü: BAPI COMMIT RETURN hatasında çıktı yazımları buna geri alınır.
    SELECT * FROM zdh_wf_var WHERE inst_id = @is_row-inst_id INTO TABLE @lt_vars.
    TRY.
        DATA(ls_env) = zcl_dh_wf_engine=>sys_env( iv_inst = is_row-inst_id iv_step = is_row-step_id ).
        ls_set = ls_env-set.
        ls_res = exec( )->execute( is_row = is_row is_env = ls_env ).
      CATCH zcx_dh INTO DATA(lx_env).
        ls_res = VALUE #( message = safe_text( ix_error = lx_env iv_class = ls_set-class ) ).
      CATCH cx_root INTO DATA(lx_root).
        " Beklenmeyen istisna: metni değer içerebilir, yalnız sınıf adı.
        ls_res = VALUE #( message = zcx_dh=>create(
          iv_msgno = '189'
          iv_v1    = cl_abap_typedescr=>describe_by_object_ref( lx_root )->get_relative_name( ) )->get_text( ) ).
    ENDTRY.
    IF ls_res-ok = abap_false.
      failed( is_row         = is_row
              is_set         = ls_set
              iv_error       = ls_res-message
              io_vars        = ls_env-vars
              iv_return_text = ls_res-return_text ).
      RETURN.
    ENDIF.

    TRY.
        DATA(lv_commit_error) = bapi_commit( ls_set ).
        IF lv_commit_error IS NOT INITIAL.
          " Güncelleme görevi başarısız: iş yazılmadı ama COMMIT WORK çıktı değişkenlerini yazdı;
          " değişkenler adım öncesine döner, hata gibi işlenir.
          failed( is_row     = is_row
                  is_set     = ls_set
                  iv_error   = lv_commit_error
                  iv_restore = abap_true
                  it_vars    = lt_vars ).
          RETURN.
        ENDIF.
        zcl_dh_wf_engine=>resume_system_step( iv_inst = is_row-inst_id iv_step = is_row-step_id iv_ok = abap_true ).
        DATA(lv_now) = zcl_dh_wf_engine=>now( ).
        UPDATE zdh_wf_queue SET status = 'D', finished_at = @lv_now, last_error = @space
          WHERE queue_id = @is_row-queue_id.
        save( ).
      CATCH zcx_dh INTO DATA(lx_resume).
        " Örnek artık bu adımda beklemiyor (073/190; resume yazmadan önce yükseltir): iş yapıldı ama
        " akış sürmez; satır E.
        DATA(lv_error) = cut( lx_resume->get_text( ) ).
        lv_now = zcl_dh_wf_engine=>now( ).
        UPDATE zdh_wf_queue SET status = 'E', last_error = @lv_error, finished_at = @lv_now
          WHERE queue_id = @is_row-queue_id.
        save( ).
      CATCH cx_root INTO DATA(lx_after).
        " resume/proceed içinde beklenmeyen istisna: BAPI COMMIT edilmiş olabilir; resume tekrar edilmez.
        abort( is_row = is_row ix_error = lx_after ).
    ENDTRY.
  ENDMETHOD.

  METHOD abort.
    TRY.
        rollback_work( ).
        DATA(lv_error) = cut( zcx_dh=>create(
          iv_msgno = '189'
          iv_v1    = cl_abap_typedescr=>describe_by_object_ref( ix_error )->get_relative_name( ) )->get_text( ) ).
        DATA(lv_now) = zcl_dh_wf_engine=>now( ).
        UPDATE zdh_wf_queue SET status = 'E', last_error = @lv_error, finished_at = @lv_now, no_resume = @abap_true
          WHERE queue_id = @is_row-queue_id AND status = 'R'.
        save( ).
      CATCH cx_root ##NO_HANDLER.
        " Satır R kalır; terk edilmiş satır olarak sonraki çalıştırmalar E yapar.
    ENDTRY.
  ENDMETHOD.

  METHOD rollback_work.
    IF gv_seams = abap_true.
      APPEND `ROLLBACK` TO gt_luw.
      RETURN.
    ENDIF.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD failed.
    " Önce adımın COMMIT edilmemiş yazımları (BAPI, çıktı değişkenleri) geri alınır, sonra kuyruk satırı yazılır.
    " COMMIT edilmiş çıktılar (BAPI COMMIT RETURN hatası) görüntüden geri yazılır.
    undo( is_set ).
    IF iv_restore = abap_true.
      DELETE FROM zdh_wf_var WHERE inst_id = @is_row-inst_id.
      IF it_vars IS NOT INITIAL.
        INSERT zdh_wf_var FROM TABLE @it_vars.
      ENDIF.
    ENDIF.
    DATA(lv_error) = cut( iv_error ).
    DATA(lv_attempts) = is_row-attempts + 1.
    DATA(lv_now) = zcl_dh_wf_engine=>now( ).
    IF lv_attempts <= is_set-retry.
      DATA(lv_next) = cl_abap_tstmp=>add( tstmp = lv_now secs = is_set-wait_min * 60 ).
      UPDATE zdh_wf_queue SET status = 'W', attempts = @lv_attempts, next_at = @lv_next, last_error = @lv_error
        WHERE queue_id = @is_row-queue_id.
      log( iv_inst = is_row-inst_id iv_step = is_row-step_id iv_event = 'SYSRETRY'
           iv_detail = cut( |{ lv_attempts }/{ is_set-retry } { lv_error }| ) ).
    ELSE.
      UPDATE zdh_wf_queue SET status = 'E', attempts = @lv_attempts, last_error = @lv_error, finished_at = @lv_now
        WHERE queue_id = @is_row-queue_id.
      " Geri alma returnVar'ı da sildi: hata dalı (branch) ve yönetici RETURN iletisini görsün.
      IF is_set-return_var IS NOT INITIAL AND iv_return_text IS NOT INITIAL AND io_vars IS BOUND.
        TRY.
            io_vars->set( iv_name = is_set-return_var is_val = VALUE #( kind = 'S' s = iv_return_text ) ).
          CATCH zcx_dh ##NO_HANDLER.
            " Tanımsız ya da tipe uymayan değişken: tasarım doğrulaması uyarır; satır hatası değişmez.
        ENDTRY.
      ENDIF.
      TRY.
          " resume satırı E iken çağrılır; SYSERR ve onError (stop/branch/wait) motorda.
          zcl_dh_wf_engine=>resume_system_step( iv_inst  = is_row-inst_id
                                                iv_step  = is_row-step_id
                                                iv_ok    = abap_false
                                                iv_error = lv_error ).
        CATCH zcx_dh ##NO_HANDLER.
          " Örnek artık bu adımda beklemiyor: yalnız satır E kalır.
      ENDTRY.
    ENDIF.
    save( ).
  ENDMETHOD.

  METHOD safe_text.
    rv = zcl_dh_wf_vars=>safe_text( ix_error = ix_error iv_system = abap_true iv_class = iv_class ).
  ENDMETHOD.

  METHOD lock.
    IF gv_seams = abap_true.
      rv_ok = abap_true.
      RETURN.
    ENDIF.
    " _SCOPE 1: kilit COMMIT WORK'ten sonra da DEQUEUE'ya dek bu programda kalır.
    CALL FUNCTION 'ENQUEUE_EZDH_WF_QUEUE'
      EXPORTING
        mode_zdh_wf_queue = 'E'
        queue_id          = iv_id
        _scope            = '1'
        _wait             = space
      EXCEPTIONS
        foreign_lock      = 1
        system_failure    = 2
        OTHERS            = 3.
    rv_ok = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD unlock.
    IF gv_seams = abap_true.
      RETURN.
    ENDIF.
    CALL FUNCTION 'DEQUEUE_EZDH_WF_QUEUE'
      EXPORTING
        mode_zdh_wf_queue = 'E'
        queue_id          = iv_id
        _scope            = '1'.
  ENDMETHOD.

  METHOD save.
    IF mv_test = abap_true.
      RETURN.
    ENDIF.
    IF gv_seams = abap_true.
      APPEND `COMMIT` TO gt_luw.
      RETURN.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

  METHOD rollback.
    " Test modunda satır sonu: her şey geri alınır.
    IF mv_test = abap_false.
      RETURN.
    ENDIF.
    IF gv_seams = abap_true.
      APPEND `ROLLBACK` TO gt_luw.
      RETURN.
    ENDIF.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD undo.
    IF is_set-commit = `auto`.
      IF gv_seams = abap_true.
        APPEND `BAPI_ROLLBACK` TO gt_luw.
        RETURN.
      ENDIF.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    ELSE.
      IF gv_seams = abap_true.
        APPEND `ROLLBACK` TO gt_luw.
        RETURN.
      ENDIF.
      ROLLBACK WORK.
    ENDIF.
  ENDMETHOD.

  METHOD bapi_commit.
    " Test modunda BAPI işi de yazılmaz (satır sonunda geri alınır).
    IF is_set-commit <> `auto` OR mv_test = abap_true.
      RETURN.
    ENDIF.
    IF gv_seams = abap_true.
      APPEND `BAPI_COMMIT` TO gt_luw.
      IF go_commit IS BOUND.
        rv_error = go_commit->commit( ).
      ENDIF.
      RETURN.
    ENDIF.
    rv_error = NEW lcl_commit( )->lif_commit~commit( ).
  ENDMETHOD.

  METHOD log.
    DATA lv_no TYPE i.
    " Motorun log( ) yöntemiyle aynı numaralama.
    SELECT MAX( log_no ) FROM zdh_wf_log WHERE inst_id = @iv_inst INTO @lv_no.
    " Kim adına: örneği başlatan (resume'un sonraki adımları gibi), toplu iş kullanıcısı değil.
    SELECT SINGLE started_by FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @DATA(lv_user).
    DATA(ls_log) = VALUE zdh_wf_log( inst_id   = iv_inst
                                     log_no    = lv_no + 1
                                     logged_at = zcl_dh_wf_engine=>now( )
                                     step_id   = iv_step
                                     event     = iv_event
                                     uname     = lv_user
                                     detail    = iv_detail ).
    INSERT zdh_wf_log FROM @ls_log.
  ENDMETHOD.

  METHOD cut.
    rv = substring( val = iv_text len = nmin( val1 = strlen( iv_text ) val2 = 220 ) ).
  ENDMETHOD.
ENDCLASS.
