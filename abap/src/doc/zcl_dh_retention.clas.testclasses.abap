CLASS ltcl_retention DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS put_type
      IMPORTING iv_months TYPE i
                iv_flag   TYPE abap_bool.
    METHODS ret_due_once_at_90 FOR TESTING.
    METHODS ret_due_skips_zero_retention FOR TESTING.
    METHODS ret_due_flag_off_skips FOR TESTING.
    METHODS ret_due_skips_trashed FOR TESTING.
    METHODS retention_skips_held FOR TESTING.
    METHODS end_date_clamps_month_end FOR TESTING.
ENDCLASS.

CLASS ltcl_retention IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DTYPE' ) ( 'ZDH_NOTIF' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZT_RET' title = 'Sözleşme 7' status = 'A'
                        created_at = '20161201101500' ) ).
    go_env->insert_test_data( lt_doc ).
    zcl_dh_trash=>set_test_seams( it_admins = VALUE #( ( 'ADMIN1' ) ( 'ADMIN2' ) ) iv_inline = abap_true ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_trash=>set_test_seams( it_admins = VALUE #( ) iv_inline = abap_false ).
  ENDMETHOD.

  METHOD put_type.
    DATA lt_type TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    lt_type = VALUE #( ( doctype = 'ZT_RET' retention_months = iv_months notif_ret90 = iv_flag ) ).
    go_env->insert_test_data( lt_type ).
  ENDMETHOD.

  METHOD ret_due_once_at_90.
    " 01.12.2016 + 120 ay = 01.12.2026; 90 gün önce 02.09.2026: o gün bir kez, ertesi gün yok.
    put_type( iv_months = 120 iv_flag = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>notify_due( '20260902' ) exp = 1 ).
    SELECT uname, kind, params, link FROM zdh_notif ORDER BY uname INTO TABLE @DATA(lt_notif).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_notif ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 1 ]-kind exp = 'RET_DUE' ).
    cl_abap_unit_assert=>assert_equals( act = lt_notif[ 1 ]-params exp = `["Sözleşme 7"]` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>notify_due( '20260903' ) exp = 0 ).
  ENDMETHOD.

  METHOD ret_due_skips_zero_retention.
    put_type( iv_months = 0 iv_flag = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>notify_due( '20160902' ) exp = 0 ).
  ENDMETHOD.

  METHOD ret_due_flag_off_skips.
    put_type( iv_months = 120 iv_flag = abap_false ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>notify_due( '20260902' ) exp = 0 ).
  ENDMETHOD.

  METHOD ret_due_skips_trashed.
    put_type( iv_months = 120 iv_flag = abap_true ).
    UPDATE zdh_doc SET status = 'T' WHERE doc_id = @c_doc.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>notify_due( '20260902' ) exp = 0 ).
  ENDMETHOD.

  METHOD end_date_clamps_month_end.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>end_date( iv_created = '20160131120000' iv_months = 1 )
                                        exp = '20160229' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>end_date( iv_created = '20161201000000' iv_months = 120 )
                                        exp = '20261201' ).
  ENDMETHOD.
  METHOD retention_skips_held.
    " Hukuki kilit altındaki belge (M8 Task 1) saklama sonu imha adayı olmaz.
    put_type( iv_months = 120 iv_flag = abap_true ).
    UPDATE zdh_doc SET hold = @abap_true WHERE doc_id = @c_doc.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_retention=>notify_due( '20260902' ) exp = 0 ).
  ENDMETHOD.
ENDCLASS.
