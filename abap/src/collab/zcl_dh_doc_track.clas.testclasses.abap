"! Takip bölümü (plan M3 Ruling 9): denetim, akış günlüğü, paylaşım, dış açılış ve yorumlar tek zaman çizelgesinde.
CLASS ltcl_track DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_doc   TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_plain TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_inst  TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_share TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_link  TYPE zdh_uuid VALUE '000000000000000000000000000000A2'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS track_merges_sources_in_order FOR TESTING.
    METHODS track_groups_external_opens FOR TESTING.
    METHODS track_summary_open_task FOR TESTING.
    METHODS track_summary_no_flow FOR TESTING.
ENDCLASS.

CLASS ltcl_track IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_AUDIT' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_LOG' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_STEP' )
      ( 'ZDH_SHARE' ) ( 'ZDH_SHARE_OPEN' ) ( 'ZDH_COMMENT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_audit TYPE STANDARD TABLE OF zdh_audit WITH EMPTY KEY.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_log TYPE STANDARD TABLE OF zdh_wf_log WITH EMPTY KEY.
    DATA lt_task TYPE STANDARD TABLE OF zdh_wf_task WITH EMPTY KEY.
    DATA lt_step TYPE STANDARD TABLE OF zdh_wf_step WITH EMPTY KEY.
    DATA lt_share TYPE STANDARD TABLE OF zdh_share WITH EMPTY KEY.
    DATA lt_open TYPE STANDARD TABLE OF zdh_share_open WITH EMPTY KEY.
    DATA lt_comment TYPE STANDARD TABLE OF zdh_comment WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( status = 'A' doctype = 'ZFI_INV'
                      ( doc_id = c_doc title = 'Fatura' cur_ver = 2 )
                      ( doc_id = c_plain title = 'Düz' cur_ver = 1 co_by = 'BOB' ) ).
    lt_audit = VALUE #( obj_type = 'DOC' obj_id = c_doc
                        ( log_id = '0000000000000000000000000000AA01' ts = '20261209090000' uname = 'ALICE' action = 'CREATE' )
                        ( log_id = '0000000000000000000000000000AA02' ts = '20261209093000' uname = 'ALICE' action = 'INDEX_CHG'
                          detail = `AMOUNT=100` )
                        ( log_id = '0000000000000000000000000000AA03' ts = '20261209100000' uname = 'BOB' action = 'CO' )
                        ( log_id = '0000000000000000000000000000AA04' ts = '20261209110000' uname = 'BOB' action = 'NEWVER'
                          detail = `2` )
                        ( log_id = '0000000000000000000000000000AA05' ts = '20261209110100' uname = 'BOB' action = 'UPDATE'
                          detail = `Title=x` ) ).
    lt_inst = VALUE #( ( inst_id = c_inst flow_id = 'WF01' ver = 1 doc_id = c_doc status = 'R' ) ).
    lt_log = VALUE #( inst_id = c_inst
                      ( log_no = 1 logged_at = '20261209091000' event = 'START' uname = 'ALICE' )
                      ( log_no = 2 logged_at = '20261209092000' event = 'DECIDE' uname = 'MGR' detail = `A ok` step_id = 'n1' )
                      ( log_no = 3 logged_at = '20261209092001' event = 'ASSIGN' uname = 'CHECKER' step_id = 'n2' ) ).
    lt_task = VALUE #( ( task_id = '0000000000000000000000000000BB01' inst_id = c_inst step_id = 'n2' assignee = 'CHECKER'
                         status = 'O' opened_at = '20261209080000' ) ).
    lt_step = VALUE #( ( flow_id = 'WF01' ver = 1 step_id = 'n2' kind = 'task' name = 'Index check' sla_h = 8 ) ).
    lt_share = VALUE #( target_kind = 'D' target_id = c_doc created_by = 'ALICE' status = 'A'
                        ( share_id = c_share kind = 'E' recipient = 'legal@navoimetall.uz' created_at = '20261209103000' )
                        ( share_id = c_link kind = 'L' created_at = '20261209104000' ) ).
    lt_open = VALUE #( share_id = c_share ip = '1.1.1.1'
                       ( open_no = 1 opened_at = '20261209120000' open_result = 'O' )
                       ( open_no = 2 opened_at = '20261209120100' open_result = 'B' reason = 'PASSWORD' )
                       ( open_no = 3 opened_at = '20261209120500' open_result = 'O' )
                       ( open_no = 4 opened_at = '20261209121000' open_result = 'O' ) ).
    lt_comment = VALUE #( ( comment_id = '0000000000000000000000000000CC01' doc_id = c_doc uname = 'BOB'
                            created_at = '20261209105000' text = `Tutar kontrol edildi` ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_audit ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_log ).
    go_env->insert_test_data( lt_task ).
    go_env->insert_test_data( lt_step ).
    go_env->insert_test_data( lt_share ).
    go_env->insert_test_data( lt_open ).
    go_env->insert_test_data( lt_comment ).
  ENDMETHOD.

  METHOD track_merges_sources_in_order.
    DATA lt_kinds TYPE string_table.
    LOOP AT zcl_dh_doc_track=>events( c_doc ) INTO DATA(ls_event).
      APPEND CONV string( ls_event-kind ) TO lt_kinds.
    ENDLOOP.
    " UPDATE ve ASSIGN takipte görünmez; görüntüleme (erişim günlüğü) hiç girmez.
    cl_abap_unit_assert=>assert_equals(
      act = lt_kinds
      exp = VALUE string_table( ( `UPLOAD` ) ( `FLOW` ) ( `DECIDE` ) ( `INDEX` ) ( `CO` ) ( `MAIL` ) ( `LINK` )
                                ( `COMMENT` ) ( `VERSION` ) ( `OPEN` ) ) ).
  ENDMETHOD.

  METHOD track_groups_external_opens.
    DATA(lt_events) = zcl_dh_doc_track=>events( c_doc ).
    DATA(lt_open) = VALUE zcl_dh_doc_track=>tt_event( FOR e IN lt_events WHERE ( kind = 'OPEN' ) ( e ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_open ) exp = 1 ).
    DATA(ls_open) = lt_open[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = ls_open-count exp = 3 msg = 'Engellenen açılış sayılmaz' ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-detail exp = `legal@navoimetall.uz` ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-at exp = CONV timestampl( '20261209120000' ) ).
  ENDMETHOD.

  METHOD track_summary_open_task.
    DATA(ls) = zcl_dh_doc_track=>summary( iv_doc = c_doc iv_now = '20261209110000' ).
    cl_abap_unit_assert=>assert_equals( act = ls-holder exp = 'CHECKER' ).
    cl_abap_unit_assert=>assert_equals( act = ls-step_name exp = `Index check` ).
    cl_abap_unit_assert=>assert_equals( act = ls-hours_in_step exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = ls-sla_hours exp = 8 ).
    cl_abap_unit_assert=>assert_equals( act = ls-cur_ver exp = 2 ).
    cl_abap_unit_assert=>assert_initial( ls-co_by ).
  ENDMETHOD.

  METHOD track_summary_no_flow.
    DATA(ls) = zcl_dh_doc_track=>summary( iv_doc = c_plain iv_now = '20261209110000' ).
    cl_abap_unit_assert=>assert_initial( ls-holder ).
    cl_abap_unit_assert=>assert_initial( ls-step_name ).
    cl_abap_unit_assert=>assert_equals( act = ls-cur_ver exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls-co_by exp = 'BOB' ).
  ENDMETHOD.
ENDCLASS.
