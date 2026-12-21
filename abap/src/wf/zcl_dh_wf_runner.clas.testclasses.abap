CLASS ltcl_runner DEFINITION DEFERRED.
CLASS zcl_dh_wf_runner DEFINITION LOCAL FRIENDS ltcl_runner.

CLASS ltcl_notify DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_notify.
ENDCLASS.

CLASS ltcl_notify IMPLEMENTATION.
  METHOD zif_dh_wf_notify~task_opened.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_overdue.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_reminder.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~step_mail.
  ENDMETHOD.
ENDCLASS.

"! Sahte yürütücü: sonuçları sırayla döndürür, çağrı sayısını tutar.
CLASS ltcl_exec DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES lif_exec.
    DATA mt_results TYPE STANDARD TABLE OF zcl_dh_wf_fcall=>ty_result WITH EMPTY KEY.
    DATA mv_calls TYPE i.
    "! Çalışırken bu kuyruk satırını R'ye çeker (başka koşucu sahiplenmiş gibi).
    DATA mv_flip TYPE zdh_uuid.
    "! Doluysa çalışırken bu değişkene DOC123 yazar (çıktı eşlemesi gibi).
    DATA mv_out_var TYPE zdh_wf_vname.
ENDCLASS.

CLASS ltcl_exec IMPLEMENTATION.
  METHOD lif_exec~execute.
    mv_calls = mv_calls + 1.
    IF mv_flip IS NOT INITIAL.
      UPDATE zdh_wf_queue SET status = 'R' WHERE queue_id = @mv_flip.
    ENDIF.
    IF mv_out_var IS NOT INITIAL.
      UPDATE zdh_wf_var SET value = 'DOC123' WHERE inst_id = @is_row-inst_id AND name = @mv_out_var.
    ENDIF.
    rs = VALUE #( mt_results[ mv_calls ] OPTIONAL ).
  ENDMETHOD.
ENDCLASS.

"! Sahte BAPI COMMIT: RETURN E iletisi ya da beklenmeyen istisna (sıfıra bölme).
CLASS ltcl_commit DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES lif_commit.
    DATA mv_error TYPE string.
    DATA mv_dump TYPE abap_bool.
ENDCLASS.

CLASS ltcl_commit IMPLEMENTATION.
  METHOD lif_commit~commit.
    DATA lv_zero TYPE i.
    IF mv_dump = abap_true.
      lv_zero = 1 / lv_zero.
    ENDIF.
    rv_error = mv_error.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_runner DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_u1  TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_d1  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_now TYPE timestampl VALUE '20261218080000'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_exec TYPE REF TO ltcl_exec.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS put_flow
      IMPORTING iv_flow TYPE zdh_wf_id
                iv_json TYPE string.
    "! start → sistem adımı s (tür iv_kind, ayar iv_settings) → [hata kenarı → fix] → end.
    METHODS sys_json
      IMPORTING iv_settings TYPE string
                iv_kind     TYPE string DEFAULT `sap`
                iv_vars     TYPE string OPTIONAL
      RETURNING VALUE(rv)   TYPE string.
    METHODS start
      IMPORTING iv_flow        TYPE zdh_wf_id
      RETURNING VALUE(rv_inst) TYPE zdh_uuid
      RAISING   zcx_dh.
    METHODS inst
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_inst.
    METHODS row
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rs) TYPE zdh_wf_queue.
    METHODS events
      IMPORTING iv_inst   TYPE zdh_uuid
                iv_event  TYPE zdh_wf_event
      RETURNING VALUE(rv) TYPE i.
    METHODS claim_is_conditional FOR TESTING RAISING zcx_dh.
    METHODS success_resumes_and_marks_done FOR TESTING RAISING zcx_dh.
    METHODS retry_then_error FOR TESTING RAISING zcx_dh.
    METHODS cancelled_instance_skipped FOR TESTING RAISING zcx_dh.
    METHODS stale_running_abandoned FOR TESTING RAISING zcx_dh.
    METHODS test_mode_only_rolls_back FOR TESTING RAISING zcx_dh.
    METHODS commit_none_plain_rollback FOR TESTING RAISING zcx_dh.
    METHODS code_step_sample_sets_var FOR TESTING RAISING zcx_dh.
    METHODS value_error_text_name_only FOR TESTING.
    METHODS bapi_commit_return_fails FOR TESTING RAISING zcx_dh.
    METHODS dump_after_success_row_error FOR TESTING RAISING zcx_dh.
    METHODS old_round_row_skipped FOR TESTING RAISING zcx_dh.
    METHODS return_var_kept_on_failure FOR TESTING RAISING zcx_dh.
    METHODS log_user_is_initiator FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_runner IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_DOC_OBJ' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' )
      ( 'ZDH_SUBST' ) ( 'ZDH_DTYPE' ) ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_VARDEF' )
      ( 'ZDH_WF_INST' ) ( 'ZDH_WF_VAR' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' ) ( 'ZDH_WF_QUEUE' )
      ( 'ZDH_DOC_VER' ) ( 'ZDH_OO_SESS' ) ( 'ZDH_FINAL_REQ' ) ( 'ZDH_WF_ACTION' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_flat TYPE STANDARD TABLE OF zdh_org_flat WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_org = VALUE #( ( org_id = c_u1 kind = 'U' code = 'U1' manager = 'UNITMGR' ) ).
    lt_flat = VALUE #( ( ancestor_id = c_u1 org_id = c_u1 depth = 0 ) ).
    lt_doc = VALUE #( ( doc_id = c_d1 doctype = 'ZFI_INV' title = 'Fatura' org_id = c_u1 status = 'A' cur_ver = 1 ) ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_flat ).
    go_env->insert_test_data( lt_doc ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = NEW ltcl_notify( ) iv_now = c_now ).
    mo_exec = NEW #( ).
    zcl_dh_wf_runner=>set_test_seams( io_exec = mo_exec ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = 0 ).
    zcl_dh_wf_runner=>set_test_seams( iv_on = abap_false ).
  ENDMETHOD.

  METHOD put_flow.
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    DATA lt_def TYPE STANDARD TABLE OF zdh_wf_vardef WITH EMPTY KEY.
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json( iv_json ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = iv_flow.
      <ls_step>-ver = 1.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = iv_flow.
      <ls_edge>-ver = 1.
    ENDLOOP.
    lt_def = VALUE #( FOR v IN ls_graph-vars ( flow_id = iv_flow ver = 1 name = v-name vtype = v-vtype init = v-init ) ).
    lt_wf = VALUE #( ( flow_id = iv_flow ver = 1 status = 'P' owner = 'FLOWOWNER' ) ).
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
    IF lt_def IS NOT INITIAL.
      go_env->insert_test_data( lt_def ).
    ENDIF.
  ENDMETHOD.

  METHOD sys_json.
    rv = `{"steps":[{"id":"a","kind":"start"},` &&
         |\{"id":"s","kind":"{ iv_kind }","settings":"{ escape( val = iv_settings format = cl_abap_format=>e_json_string ) }"\},| &&
         `{"id":"fix","kind":"task","assign":"user","user":"CHECKER","decisions":"A,B"},{"id":"e","kind":"end"}],` &&
         `"edges":[{"src":"a","tgt":"s"},{"src":"s","tgt":"fix","label":"Hata","err":true},{"src":"s","tgt":"e"},` &&
         |\{"src":"fix","tgt":"e"\}]{ COND string( WHEN iv_vars IS NOT INITIAL THEN |,"vars":{ iv_vars }| ) }\}|.
  ENDMETHOD.

  METHOD start.
    rv_inst = zcl_dh_wf_engine=>start( iv_doc = c_d1 iv_flow = iv_flow iv_user = 'UPLOADER' ).
  ENDMETHOD.

  METHOD inst.
    SELECT SINGLE * FROM zdh_wf_inst WHERE inst_id = @iv_inst INTO @rs.
  ENDMETHOD.

  METHOD row.
    SELECT SINGLE * FROM zdh_wf_queue WHERE inst_id = @iv_inst INTO @rs.
  ENDMETHOD.

  METHOD events.
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @iv_inst AND event = @iv_event INTO @rv.
  ENDMETHOD.

  METHOD claim_is_conditional.
    " İki satır seçilir; birincisi çalışırken ikincisini başka bir koşucu R'ye çeker:
    " koşullu UPDATE 0 satır etkiler, ikinci satır çalışmaz ve sahiplenme COMMIT'i yazılmaz.
    DATA lt_other TYPE zcl_dh_wf_engine=>tt_queue.
    put_flow( iv_flow = 'R1' iv_json = sys_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'R1' ).
    lt_other = VALUE #( ( queue_id = 'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF' inst_id = c_u1 step_id = 's' round = 1
                          kind = 'sap' status = 'W' next_at = c_now created_at = c_now ) ).
    go_env->insert_test_data( lt_other ).
    mo_exec->mv_flip = 'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF'.
    mo_exec->mt_results = VALUE #( ( ok = abap_true ) ( ok = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>run( ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_exec->mv_calls exp = 1 msg = 'ikinci satır çalışmaz' ).
    cl_abap_unit_assert=>assert_equals( act = row( lv_inst )-status exp = 'D' ).
    SELECT SINGLE status FROM zdh_wf_queue WHERE queue_id = 'FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF'
      INTO @DATA(lv_other).
    cl_abap_unit_assert=>assert_equals( act = lv_other exp = 'R' ).
    " Yalnız birinci satırın LUW'ları.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>gt_luw
                                        exp = VALUE string_table( ( `COMMIT` ) ( `BAPI_COMMIT` ) ( `COMMIT` ) ) ).
  ENDMETHOD.

  METHOD success_resumes_and_marks_done.
    put_flow( iv_flow = 'R2' iv_json = sys_json( `{"func":"BAPI_X","onError":"branch"}` ) ).
    DATA(lv_inst) = start( 'R2' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>run( ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_exec->mv_calls exp = 1 ).
    DATA(ls_row) = row( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-finished_at exp = c_now ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' msg = 'normal kenar' ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSOK' ) exp = 1 ).
    " Sahiplenme COMMIT, commit:auto ile BAPI COMMIT, sonra satır D ile COMMIT.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>gt_luw
                                        exp = VALUE string_table( ( `COMMIT` ) ( `BAPI_COMMIT` ) ( `COMMIT` ) ) ).
  ENDMETHOD.

  METHOD retry_then_error.
    put_flow( iv_flow = 'R3' iv_json = sys_json( `{"func":"BAPI_X","retry":1,"waitMin":5,"onError":"stop"}` ) ).
    DATA(lv_inst) = start( 'R3' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_false message = `E KI 1` ) ( ok = abap_false message = `E KI 2` ) ).
    zcl_dh_wf_runner=>run( ).
    DATA(ls_row) = row( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'W' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-attempts exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-next_at exp = cl_abap_tstmp=>add( tstmp = c_now secs = 300 ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-last_error exp = `E KI 1` ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSRETRY' ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>gt_luw
                                        exp = VALUE string_table( ( `COMMIT` ) ( `BAPI_ROLLBACK` ) ( `COMMIT` ) ) ).
    " Bekleme dolmadan ikinci çalıştırma satırı almaz.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>run( ) exp = 0 ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = NEW ltcl_notify( )
                                      iv_now    = cl_abap_tstmp=>add( tstmp = c_now secs = 600 ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>run( ) exp = 1 ).
    ls_row = row( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-attempts exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-last_error exp = `E KI 2` ).
    cl_abap_unit_assert=>assert_initial( act = ls_row-no_resume msg = 'resume çağrıldı' ).
    " resume( ok = false ): SYSERR, onError stop → örnek X.
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSERR' ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
  ENDMETHOD.

  METHOD cancelled_instance_skipped.
    put_flow( iv_flow = 'R4' iv_json = sys_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'R4' ).
    UPDATE zdh_wf_inst SET status = 'X' WHERE inst_id = @lv_inst.
    zcl_dh_wf_runner=>run( ).
    cl_abap_unit_assert=>assert_equals( act = mo_exec->mv_calls exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = row( lv_inst )-status exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSSKIP' ) exp = 1 ).
  ENDMETHOD.

  METHOD stale_running_abandoned.
    " İş süreci çöktü (BAPI COMMIT edilmiş olabilir): 30 dakikadan uzun R → E 'abandoned', SYSERR;
    " resume yok: örnek adımda bekler, hata kenarına gidilmez.
    put_flow( iv_flow = 'R5' iv_json = sys_json( `{"func":"BAPI_X","onError":"branch"}` ) ).
    DATA(lv_inst) = start( 'R5' ).
    DATA(lv_old) = cl_abap_tstmp=>subtractsecs( tstmp = c_now secs = 31 * 60 ).
    UPDATE zdh_wf_queue SET status = 'R', next_at = @lv_old WHERE inst_id = @lv_inst.
    zcl_dh_wf_runner=>run( ).
    cl_abap_unit_assert=>assert_equals( act = mo_exec->mv_calls exp = 0 ).
    DATA(ls_row) = row( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-last_error exp = `abandoned` ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-no_resume exp = abap_true msg = 'yönetici yeniden dener/atlar' ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSERR' ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
    SELECT COUNT(*) FROM zdh_wf_task WHERE inst_id = @lv_inst AND status = 'O' INTO @DATA(lv_open).
    cl_abap_unit_assert=>assert_equals( act = lv_open exp = 0 msg = 'hata kenarı yok' ).
  ENDMETHOD.

  METHOD test_mode_only_rolls_back.
    put_flow( iv_flow = 'R6' iv_json = sys_json( `{"func":"BAPI_X"}` ) ).
    start( 'R6' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>run( iv_test = abap_true ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>gt_luw exp = VALUE string_table( ( `ROLLBACK` ) ) ).
  ENDMETHOD.

  METHOD commit_none_plain_rollback.
    put_flow( iv_flow = 'R7' iv_json = sys_json( `{"func":"BAPI_X","commit":"none"}` ) ).
    DATA(lv_inst) = start( 'R7' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_false message = `boom` ) ).
    zcl_dh_wf_runner=>run( ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>gt_luw
                                        exp = VALUE string_table( ( `COMMIT` ) ( `ROLLBACK` ) ( `COMMIT` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = row( lv_inst )-status exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
  ENDMETHOD.

  METHOD code_step_sample_sets_var.
    " Gerçek yürütücü, örnek sınıf: SUM = A + B → TOPLAM; eşlenmemiş O parametresi de bağlama verilir.
    DATA lt_action TYPE STANDARD TABLE OF zdh_wf_action WITH EMPTY KEY.
    lt_action = VALUE #( ( classname = 'ZCL_DH_WF_ACT_SAMPLE' active = abap_true ) ).
    go_env->insert_test_data( lt_action ).
    zcl_dh_wf_runner=>set_test_seams( io_exec = VALUE #( ) ).
    put_flow( iv_flow = 'R8' iv_json = sys_json(
      iv_kind     = `code`
      iv_settings = `{"class":"ZCL_DH_WF_ACT_SAMPLE","in":[{"param":"A","expr":"2"},{"param":"B","expr":"X + 1"}],` &&
                    `"out":[{"param":"SUM","var":"TOPLAM"}]}`
      iv_vars     = `[{"name":"X","type":"N","init":"2"},{"name":"TOPLAM","type":"N"}]` ) ).
    DATA(lv_inst) = start( 'R8' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>run( ) exp = 1 ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'TOPLAM' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = `5` ).
    cl_abap_unit_assert=>assert_equals( act = row( lv_inst )-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'C' ).
  ENDMETHOD.

  METHOD value_error_text_name_only.
    " 192 değeri &2'de taşır: hata metnine yalnız değişken adı girer.
    DATA(lv_text) = zcl_dh_wf_runner=>safe_text( ix_error = zcx_dh=>create( iv_msgno = '192' iv_v1 = 'PAROLA'
                                                                             iv_v2 = 'GIZLI123' )
                                                 iv_class = 'ZCL_X' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text exp = '*PAROLA*' ).
    cl_abap_unit_assert=>assert_false( xsdbool( lv_text CS 'GIZLI123' ) ).
    lv_text = zcl_dh_wf_runner=>safe_text( ix_error = zcx_dh=>create( iv_msgno = '178' iv_v1 = '3'
                                                                        iv_v2 = 'GIZLI123' )
                                           iv_class = 'ZCL_X' ).
    cl_abap_unit_assert=>assert_false( xsdbool( lv_text CS 'GIZLI123' ) ).
  ENDMETHOD.

  METHOD bapi_commit_return_fails.
    " BAPI_TRANSACTION_COMMIT RETURN E (güncelleme görevi hatası) → adım hatası.
    DATA(lo_commit) = NEW ltcl_commit( ).
    lo_commit->mv_error = `Update failed`.
    zcl_dh_wf_runner=>set_test_seams( io_exec = mo_exec io_commit = lo_commit ).
    put_flow( iv_flow = 'R9' iv_json = sys_json(
      iv_settings = `{"func":"BAPI_X","out":[{"param":"BELNR","var":"BELNR"}]}`
      iv_vars     = `[{"name":"BELNR","type":"S","init":"OLD"}]` ) ).
    DATA(lv_inst) = start( 'R9' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_true ) ).
    mo_exec->mv_out_var = 'BELNR'.
    zcl_dh_wf_runner=>run( ).
    DATA(ls_row) = row( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-last_error exp = `Update failed` ).
    " Çıktı değişkeni adım öncesi değerine döner (BAPI belgesi oluşmadı).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'BELNR' INTO @DATA(lv_belnr).
    cl_abap_unit_assert=>assert_equals( act = lv_belnr exp = `OLD` ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSOK' ) exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSERR' ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'X' ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_wf_runner=>gt_luw
      exp = VALUE string_table( ( `COMMIT` ) ( `BAPI_COMMIT` ) ( `BAPI_ROLLBACK` ) ( `COMMIT` ) ) ).
  ENDMETHOD.

  METHOD dump_after_success_row_error.
    " Başarıdan sonra beklenmeyen istisna: ROLLBACK WORK, satır E (189 + istisna sınıfı), resume yok;
    " toplu çalıştırma durmaz.
    DATA(lo_commit) = NEW ltcl_commit( ).
    lo_commit->mv_dump = abap_true.
    zcl_dh_wf_runner=>set_test_seams( io_exec = mo_exec io_commit = lo_commit ).
    put_flow( iv_flow = 'RA' iv_json = sys_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'RA' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_wf_runner=>run( ) exp = 1 ).
    DATA(ls_row) = row( lv_inst ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'E' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_row-last_error exp = '*CX_SY_*' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-no_resume exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSOK' ) exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = inst( lv_inst )-status exp = 'R' ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_wf_runner=>gt_luw
      exp = VALUE string_table( ( `COMMIT` ) ( `BAPI_COMMIT` ) ( `ROLLBACK` ) ( `COMMIT` ) ) ).
  ENDMETHOD.

  METHOD old_round_row_skipped.
    " Örnek geri dönüşle yeni tura geçti: eski turun satırı çalışmaz, S olur.
    put_flow( iv_flow = 'RB' iv_json = sys_json( `{"func":"BAPI_X"}` ) ).
    DATA(lv_inst) = start( 'RB' ).
    UPDATE zdh_wf_inst SET round = 2 WHERE inst_id = @lv_inst.
    zcl_dh_wf_runner=>run( ).
    cl_abap_unit_assert=>assert_equals( act = mo_exec->mv_calls exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = row( lv_inst )-status exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = events( iv_inst = lv_inst iv_event = 'SYSSKIP' ) exp = 1 ).
  ENDMETHOD.

  METHOD return_var_kept_on_failure.
    " Geri alma (dikişte gerçek ROLLBACK yok; sahte yürütücü değişkene yazmaz) sonrası returnVar yalnız
    " son hatada RETURN metniyle yazılır; hata dalındaki adım onu görür.
    put_flow( iv_flow = 'RC' iv_json = sys_json(
      iv_settings = `{"func":"BAPI_X","returnVar":"MSG","retry":1,"onError":"branch"}`
      iv_vars     = `[{"name":"MSG","type":"S"}]` ) ).
    DATA(lv_inst) = start( 'RC' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_false message = `Account locked` return_text = `Account locked` )
                                   ( ok = abap_false message = `Account locked` return_text = `Account locked` ) ).
    zcl_dh_wf_runner=>run( ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'MSG' INTO @DATA(lv_msg).
    cl_abap_unit_assert=>assert_initial( act = lv_msg msg = 'yeniden denemede yazılmaz' ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = NEW ltcl_notify( )
                                      iv_now    = cl_abap_tstmp=>add( tstmp = c_now secs = 600 ) ).
    zcl_dh_wf_runner=>run( ).
    cl_abap_unit_assert=>assert_equals( act = row( lv_inst )-status exp = 'E' ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @lv_inst AND name = 'MSG' INTO @lv_msg.
    cl_abap_unit_assert=>assert_equals( act = lv_msg exp = `Account locked` ).
    SELECT SINGLE step_id FROM zdh_wf_task WHERE inst_id = @lv_inst AND status = 'O' INTO @DATA(lv_step).
    cl_abap_unit_assert=>assert_equals( act = lv_step exp = 'fix' ).
  ENDMETHOD.

  METHOD log_user_is_initiator.
    " Koşucunun günlük satırları örneği başlatan adına (toplu iş kullanıcısı değil).
    put_flow( iv_flow = 'RD' iv_json = sys_json( `{"func":"BAPI_X","retry":1,"onError":"stop"}` ) ).
    DATA(lv_inst) = start( 'RD' ).
    mo_exec->mt_results = VALUE #( ( ok = abap_false message = `E KI 1` ) ).
    zcl_dh_wf_runner=>run( ).
    SELECT SINGLE uname FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'SYSRETRY' INTO @DATA(lv_user).
    cl_abap_unit_assert=>assert_equals( act = lv_user exp = 'UPLOADER' ).
  ENDMETHOD.
ENDCLASS.
