"! Bildirim yazma (plan M3 Ruling 8). Bahsetme ve takipçiler Task 4'te.
CLASS ltcl_notif DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS writes_row_with_params FOR TESTING.
    METHODS no_self_notification FOR TESTING.
    METHODS no_empty_user FOR TESTING.
ENDCLASS.

CLASS ltcl_notif IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_NOTIF' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD writes_row_with_params.
    zcl_dh_notif=>add( iv_user = 'BOB' iv_kind = 'SHARE' it_params = VALUE #( ( `Fatura` ) ( `Aziza` ) )
                       iv_link = `doc/D1` iv_actor = 'ALICE' ).
    SELECT * FROM zdh_notif INTO TABLE @DATA(lt_rows).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-uname exp = 'BOB' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-kind exp = 'SHARE' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-params exp = `["Fatura","Aziza"]` ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-link exp = 'doc/D1' ).
    cl_abap_unit_assert=>assert_false( lt_rows[ 1 ]-is_read ).
    cl_abap_unit_assert=>assert_not_initial( lt_rows[ 1 ]-notif_id ).
  ENDMETHOD.

  METHOD no_self_notification.
    zcl_dh_notif=>add( iv_user = 'ALICE' iv_kind = 'SHARE' it_params = VALUE #( ) iv_link = `` iv_actor = 'ALICE' ).
    SELECT COUNT(*) FROM zdh_notif INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
  ENDMETHOD.

  METHOD no_empty_user.
    zcl_dh_notif=>add( iv_user = '' iv_kind = 'SHARE' it_params = VALUE #( ) iv_link = `` iv_actor = 'ALICE' ).
    SELECT COUNT(*) FROM zdh_notif INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
  ENDMETHOD.
ENDCLASS.
