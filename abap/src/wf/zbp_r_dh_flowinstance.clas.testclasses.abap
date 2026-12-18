CLASS ltcl_null_notify DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_notify.
ENDCLASS.

CLASS ltcl_null_notify IMPLEMENTATION.
  METHOD zif_dh_wf_notify~task_opened.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_overdue.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_reminder.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~step_mail.
    RETURN.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_instance DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS put_flow IMPORTING iv_owner TYPE syuname.
    "! Belge görünür; iv_wf ile türde akış başlatma (WF) izni de verilir.
    METHODS visible IMPORTING iv_wf TYPE abap_bool DEFAULT abap_true.
    METHODS start_rap RETURNING VALUE(rv_inst) TYPE zdh_uuid RAISING zcx_dh.
    METHODS commit_ok RETURNING VALUE(rv_ok) TYPE abap_bool.
    METHODS start_flow_static_action FOR TESTING.
    METHODS start_flow_invisible_doc_040 FOR TESTING.
    METHODS start_flow_twice_fails_089 FOR TESTING RAISING zcx_dh.
    METHODS start_flow_needs_wf FOR TESTING.
    METHODS remind_by_flow_owner FOR TESTING RAISING zcx_dh.
    METHODS reassign_needs_owner_or_admin FOR TESTING RAISING zcx_dh.
    METHODS reassign_by_admin FOR TESTING RAISING zcx_dh.
    "! başla → s (sap BAPI_X, onError wait) → bitiş; örnek açılır, kuyruk satırı E (resume çağrılmadı).
    METHODS start_sys
      IMPORTING iv_owner       TYPE syuname
      RETURNING VALUE(rv_inst) TYPE zdh_uuid
      RAISING   zcx_dh.
    METHODS retry_by_flow_owner FOR TESTING RAISING zcx_dh.
    METHODS retry_needs_owner_or_admin FOR TESTING RAISING zcx_dh.
    METHODS retry_not_waiting_190 FOR TESTING RAISING zcx_dh.
    METHODS skip_needs_reason_191 FOR TESTING RAISING zcx_dh.
    METHODS skip_by_admin_proceeds FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_instance IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_SUBST' )
      ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' )
      ( 'ZDH_AUDIT' ) ( 'ZDH_NOTIF' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZR_DH_FLOWINSTANCE' ) ( 'ZI_DH_USERSCOPE' )
      ( 'ZDH_DOC_GRANT' ) ( 'ZDH_WF_QUEUE' ) ( 'ZDH_WF_VAR' ) ( 'ZDH_WF_VARDEF' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = NEW ltcl_null_notify( ) iv_now = 0 ).
    zcl_dh_auth=>set_admin_double( abap_false ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' title = 'Fatura' ) ).
    go_env->insert_test_data( lt_doc ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = 0 ).
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD put_flow.
    " başla → t1 (CHECKER) → bitiş
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    lt_wf = VALUE #( ( flow_id = 'T1' ver = 1 status = 'P' owner = iv_owner ) ).
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json(
      `{"steps":[{"id":"a","kind":"start"},{"id":"t1","kind":"task","assign":"user","user":"CHECKER"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"t1"},{"src":"t1","tgt":"e"}]}` ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = 'T1'.
      <ls_step>-ver = 1.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = 'T1'.
      <ls_edge>-ver = 1.
    ENDLOOP.
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
  ENDMETHOD.

  METHOD visible.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    lt_vis = VALUE #( ( docid = c_doc uname = sy-uname ) ).
    go_env->insert_test_data( lt_vis ).
    IF iv_wf = abap_true.
      lt_scope = VALUE #( ( uname = sy-uname doctype = 'ZFI_INV' action = 'WF' conflevel = '4' ) ).
      go_env->insert_test_data( lt_scope ).
    ENDIF.
  ENDMETHOD.

  METHOD start_flow_needs_wf.
    " Belgeyi görmek yetmez: rolde bu türde WF (akış başlat) izni gerekir (plan M7a Task 7).
    put_flow( 'FLOWOWNER' ).
    visible( abap_false ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE startFlow FROM VALUE #( ( %cid = 'S' %param = VALUE #( DocId = c_doc FlowId = 'T1' ) ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-flowinstance[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '040' ).
  ENDMETHOD.

  METHOD start_rap.
    " Örnek motorla açılır; RAP'in gördüğü satır ZR_DH_FLOWINSTANCE ikizine yazılır.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_flowinstance WITH EMPTY KEY.
    rv_inst = zcl_dh_wf_engine=>start( iv_doc = c_doc iv_flow = 'T1' iv_user = 'UPLOADER' ).
    lt_rap = VALUE #( ( instid = rv_inst flowid = 'T1' ver = 1 docid = c_doc status = 'R' ) ).
    go_env->insert_test_data( lt_rap ).
  ENDMETHOD.

  METHOD commit_ok.
    COMMIT ENTITIES RESPONSE OF zr_dh_flowinstance FAILED DATA(ls_failed).
    rv_ok = xsdbool( ls_failed IS INITIAL ).
    IF rv_ok = abap_false.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD start_flow_static_action.
    put_flow( 'FLOWOWNER' ).
    visible( ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE startFlow FROM VALUE #( ( %cid = 'S' %param = VALUE #( DocId = c_doc FlowId = 'T1' ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT COUNT(*) FROM zdh_wf_inst INTO @DATA(lv_before).
    cl_abap_unit_assert=>assert_equals( act = lv_before exp = 0 msg = 'eylem yazmaz (Ruling 3)' ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT SINGLE status FROM zdh_wf_inst WHERE doc_id = @c_doc INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'R' ).
  ENDMETHOD.

  METHOD start_flow_invisible_doc_040.
    put_flow( 'FLOWOWNER' ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE startFlow FROM VALUE #( ( %cid = 'S' %param = VALUE #( DocId = c_doc FlowId = 'T1' ) ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-flowinstance[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '040' ).
  ENDMETHOD.

  METHOD start_flow_twice_fails_089.
    put_flow( 'FLOWOWNER' ).
    visible( ).
    start_rap( ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE startFlow FROM VALUE #( ( %cid = 'S' %param = VALUE #( DocId = c_doc FlowId = 'T1' ) ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-flowinstance[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '089' ).
  ENDMETHOD.

  METHOD remind_by_flow_owner.
    put_flow( sy-uname ).
    DATA(lv_inst) = start_rap( ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE remind FROM VALUE #( ( InstId = lv_inst ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT COUNT(*) FROM zdh_wf_log WHERE inst_id = @lv_inst AND event = 'REMIND' INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 1 ).
  ENDMETHOD.

  METHOD reassign_needs_owner_or_admin.
    put_flow( 'FLOWOWNER' ).
    DATA(lv_inst) = start_rap( ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE reassign FROM VALUE #( ( InstId = lv_inst %param = VALUE #( ToUser = 'OTHER' ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
  ENDMETHOD.

  METHOD reassign_by_admin.
    zcl_dh_auth=>set_admin_double( abap_true ).
    put_flow( 'FLOWOWNER' ).
    DATA(lv_inst) = start_rap( ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE reassign FROM VALUE #( ( InstId = lv_inst %param = VALUE #( ToUser = 'OTHER' ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT SINGLE assignee FROM zdh_wf_task WHERE inst_id = @lv_inst AND status = 'O' INTO @DATA(lv_to).
    cl_abap_unit_assert=>assert_equals( act = lv_to exp = 'OTHER' ).
  ENDMETHOD.

  METHOD start_sys.
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_flowinstance WITH EMPTY KEY.
    lt_wf = VALUE #( ( flow_id = 'T2' ver = 1 status = 'P' owner = iv_owner ) ).
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json(
      `{"steps":[{"id":"a","kind":"start"},{"id":"s","kind":"sap","settings":"{\"func\":\"BAPI_X\",\"onError\":\"wait\"}"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"s"},{"src":"s","tgt":"e"}]}` ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = 'T2'.
      <ls_step>-ver = 1.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = 'T2'.
      <ls_edge>-ver = 1.
    ENDLOOP.
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
    rv_inst = zcl_dh_wf_engine=>start( iv_doc = c_doc iv_flow = 'T2' iv_user = 'UPLOADER' ).
    UPDATE zdh_wf_queue SET status = 'E', last_error = 'abandoned', no_resume = @abap_true WHERE inst_id = @rv_inst.
    lt_rap = VALUE #( ( instid = rv_inst flowid = 'T2' ver = 1 docid = c_doc status = 'R' ) ).
    go_env->insert_test_data( lt_rap ).
  ENDMETHOD.

  METHOD retry_by_flow_owner.
    DATA(lv_inst) = start_sys( sy-uname ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE retrySystemStep FROM VALUE #( ( InstId = lv_inst ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT SINGLE status FROM zdh_wf_queue WHERE inst_id = @lv_inst INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'E' msg = 'eylem yazmaz (Ruling 3)' ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT SINGLE status FROM zdh_wf_queue WHERE inst_id = @lv_inst INTO @lv_status.
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'W' ).
  ENDMETHOD.

  METHOD retry_needs_owner_or_admin.
    DATA(lv_inst) = start_sys( 'FLOWOWNER' ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE retrySystemStep FROM VALUE #( ( InstId = lv_inst ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE skipSystemStep FROM VALUE #( ( InstId = lv_inst %param = VALUE #( Reason = 'SAP''de yapıldı' ) ) )
      FAILED ls_failed.
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
  ENDMETHOD.

  METHOD retry_not_waiting_190.
    DATA(lv_inst) = start_sys( sy-uname ).
    UPDATE zdh_wf_queue SET status = 'W' WHERE inst_id = @lv_inst.
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE retrySystemStep FROM VALUE #( ( InstId = lv_inst ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-flowinstance[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '190' ).
  ENDMETHOD.

  METHOD skip_needs_reason_191.
    DATA(lv_inst) = start_sys( sy-uname ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE skipSystemStep FROM VALUE #( ( InstId = lv_inst %param = VALUE #( Reason = space ) ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-flowinstance ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-flowinstance[ 1 ]-%msg->if_t100_message~t100key-msgno
                                        exp = '191' ).
  ENDMETHOD.

  METHOD skip_by_admin_proceeds.
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(lv_inst) = start_sys( 'FLOWOWNER' ).
    MODIFY ENTITIES OF zr_dh_flowinstance ENTITY FlowInstance
      EXECUTE skipSystemStep FROM VALUE #( ( InstId = lv_inst %param = VALUE #( Reason = 'SAP''de yapıldı' ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    cl_abap_unit_assert=>assert_true( commit_ok( ) ).
    SELECT SINGLE status FROM zdh_wf_queue WHERE inst_id = @lv_inst INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'S' ).
    SELECT SINGLE status FROM zdh_wf_inst WHERE inst_id = @lv_inst INTO @DATA(lv_inst_status).
    cl_abap_unit_assert=>assert_equals( act = lv_inst_status exp = 'C' ).
  ENDMETHOD.
ENDCLASS.
