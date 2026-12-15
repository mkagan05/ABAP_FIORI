"! Sunucu testi (plan M7b Ruling 4): HTTP yanıtı dublörden; ZDH_SERVER ve ZDH_INT_LOG OSQL ikizi.
CLASS ltcl_probe DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_http_probe.
    DATA ms_resp TYPE zif_dh_http_probe=>ty_resp.
    DATA mv_calls TYPE i.
ENDCLASS.

CLASS ltcl_probe IMPLEMENTATION.
  METHOD zif_dh_http_probe~get.
    mv_calls = mv_calls + 1.
    rs = ms_resp.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_server DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_probe TYPE REF TO ltcl_probe.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS given_servers IMPORTING iv_count TYPE i DEFAULT 1.
    METHODS answer
      IMPORTING iv_ms   TYPE i
                iv_body TYPE string OPTIONAL
                iv_err  TYPE string OPTIONAL.
    METHODS server_test_online FOR TESTING.
    METHODS server_test_slow_warn FOR TESTING.
    METHODS server_test_disk_warn FOR TESTING.
    METHODS server_test_unreachable FOR TESTING.
    METHODS server_test_all_counts FOR TESTING.
ENDCLASS.

CLASS ltcl_server IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_SERVER' ) ( 'ZDH_INT_LOG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    mo_probe = NEW #( ).
    zcl_dh_server=>set_probe_for_test( mo_probe ).
    zcl_dh_int_log=>set_inline_for_test( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_server=>set_probe_for_test( VALUE #( ) ).
    zcl_dh_int_log=>set_inline_for_test( abap_false ).
  ENDMETHOD.

  METHOD given_servers.
    DATA lt TYPE STANDARD TABLE OF zdh_server WITH EMPTY KEY.
    DO iv_count TIMES.
      APPEND VALUE #( server_id = |CS-PRD-0{ sy-index }| dest = |ZDH_CS{ sy-index }| ) TO lt.
    ENDDO.
    go_env->insert_test_data( lt ).
  ENDMETHOD.

  METHOD answer.
    mo_probe->ms_resp = VALUE #( code = COND #( WHEN iv_err IS INITIAL THEN 200 ) body = iv_body ms = iv_ms
                                 error = iv_err ).
  ENDMETHOD.

  METHOD server_test_online.
    given_servers( ).
    answer( iv_ms = 40 iv_body = |serverStatus="running";serverVendorId="SAP AG";serverVersion="6.50";| ).
    DATA(ls) = zcl_dh_server=>test( 'CS-PRD-01' ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = ls-ms exp = 40 ).
    cl_abap_unit_assert=>assert_equals( act = ls-version exp = `6.50` ).
    SELECT SINGLE status, last_ms, version FROM zdh_server WHERE server_id = 'CS-PRD-01' INTO @DATA(ls_row).
    cl_abap_unit_assert=>assert_equals( act = ls_row-status exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-last_ms exp = 40 ).
    SELECT SINGLE code, log_result, server_id FROM zdh_int_log INTO @DATA(ls_log).
    cl_abap_unit_assert=>assert_equals( act = ls_log-code exp = 'CS' ).
    cl_abap_unit_assert=>assert_equals( act = ls_log-log_result exp = 'S' ).
    cl_abap_unit_assert=>assert_equals( act = ls_log-server_id exp = 'CS-PRD-01' ).
  ENDMETHOD.

  METHOD server_test_slow_warn.
    given_servers( ).
    answer( iv_ms = 700 iv_body = |serverStatus="running";| ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_server=>test( 'CS-PRD-01' )-status exp = 'W' ).
  ENDMETHOD.

  METHOD server_test_disk_warn.
    given_servers( ).
    answer( iv_ms = 40 iv_body = |serverStatus="running";diskUsagePercent="92";| ).
    DATA(ls) = zcl_dh_server=>test( 'CS-PRD-01' ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 'W' ).
    cl_abap_unit_assert=>assert_equals( act = ls-disk exp = 92 ).
  ENDMETHOD.

  METHOD server_test_unreachable.
    given_servers( ).
    answer( iv_ms = 5012 iv_err = `HTTP_COMMUNICATION_FAILURE` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_server=>test( 'CS-PRD-01' )-status exp = 'F' ).
    SELECT SINGLE log_result, msg FROM zdh_int_log INTO @DATA(ls_log).
    cl_abap_unit_assert=>assert_equals( act = ls_log-log_result exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls_log-msg exp = 'HTTP_COMMUNICATION_FAILURE' ).
  ENDMETHOD.

  METHOD server_test_all_counts.
    given_servers( 3 ).
    answer( iv_ms = 700 iv_body = |serverStatus="running";| ).
    DATA(ls) = zcl_dh_server=>test_all( ).
    cl_abap_unit_assert=>assert_equals( act = ls-warn exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = ls-ok exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = mo_probe->mv_calls exp = 3 ).
  ENDMETHOD.
ENDCLASS.
