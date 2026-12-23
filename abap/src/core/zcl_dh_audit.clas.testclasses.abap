CLASS ltcl_audit DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS log_inserts_row FOR TESTING.
    METHODS access_log_inserts_row FOR TESTING.
    METHODS teardown.
    "! M7b: varsayılan kanal Fiori (OData); ICF işleyicisi kanalı API ve istemci IP'siyle değiştirir.
    METHODS audit_default_channel_fiori FOR TESTING.
    METHODS audit_set_channel_api_ip FOR TESTING.
ENDCLASS.

CLASS ltcl_audit IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_AUDIT' ) ( 'ZDH_ACCESS_LOG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD log_inserts_row.
    DATA lv_obj TYPE zdh_uuid VALUE '0102030405060708090A0B0C0D0E0F10'.
    zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = lv_obj iv_action = 'CREATE' iv_detail = `v1` ).
    SELECT * FROM zdh_audit INTO TABLE @DATA(lt_rows).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-uname exp = sy-uname ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-obj_id exp = lv_obj ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-action exp = 'CREATE' ).
    cl_abap_unit_assert=>assert_not_initial( lt_rows[ 1 ]-ts ).
    cl_abap_unit_assert=>assert_not_initial( lt_rows[ 1 ]-log_id ).
  ENDMETHOD.

  METHOD access_log_inserts_row.
    DATA lv_doc TYPE zdh_uuid VALUE '0102030405060708090A0B0C0D0E0F10'.
    zcl_dh_audit=>log_access( iv_doc_id = lv_doc iv_ver_no = 2 iv_action = 'PREV' ).
    SELECT * FROM zdh_access_log INTO TABLE @DATA(lt_rows).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-ver_no exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-action exp = 'PREV' ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_audit=>clear_channel( ).
  ENDMETHOD.

  METHOD audit_default_channel_fiori.
    DATA lv_obj TYPE zdh_uuid VALUE '0102030405060708090A0B0C0D0E0F10'.
    zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = lv_obj iv_action = 'CREATE' ).
    SELECT SINGLE channel FROM zdh_audit INTO @DATA(lv_channel).
    cl_abap_unit_assert=>assert_equals( act = lv_channel exp = 'F' ).
  ENDMETHOD.

  METHOD audit_set_channel_api_ip.
    DATA lv_obj TYPE zdh_uuid VALUE '0102030405060708090A0B0C0D0E0F10'.
    zcl_dh_audit=>set_channel( iv_channel = 'A' iv_ip = `10.1.2.3` ).
    zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = lv_obj iv_action = 'VIEW' ).
    zcl_dh_audit=>log_access( iv_doc_id = lv_obj iv_ver_no = 1 iv_action = 'PREV' ).
    SELECT SINGLE channel, ip FROM zdh_audit INTO @DATA(ls_audit).
    SELECT SINGLE channel, ip FROM zdh_access_log INTO @DATA(ls_access).
    cl_abap_unit_assert=>assert_equals( act = ls_audit-channel exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls_audit-ip exp = '10.1.2.3' ).
    cl_abap_unit_assert=>assert_equals( act = ls_access-channel exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls_access-ip exp = '10.1.2.3' ).
  ENDMETHOD.
ENDCLASS.
