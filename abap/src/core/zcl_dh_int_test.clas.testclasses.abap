"! Entegrasyon bağlantı testi (plan M7b Ruling 6).
CLASS ltcl_int_probe DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_http_probe.
    DATA ms_resp TYPE zif_dh_http_probe=>ty_resp.
ENDCLASS.

CLASS ltcl_int_probe IMPLEMENTATION.
  METHOD zif_dh_http_probe~get.
    rs = ms_resp.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_int DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS given_int IMPORTING iv_code TYPE csequence iv_status TYPE char1 DEFAULT 'C'.
    METHODS int_test_planned FOR TESTING.
    METHODS int_test_cs_all_servers FOR TESTING.
    METHODS int_test_mail_sender_missing FOR TESTING.
    METHODS int_test_config_only_ok FOR TESTING.
    METHODS int_test_http_401_error FOR TESTING.
ENDCLASS.

CLASS ltcl_int IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_INT_CFG' ) ( 'ZDH_INT_LOG' ) ( 'ZDH_SERVER' ) ( 'ZDH_CONFIG' ) ( 'RFCDES' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_int_log=>set_inline_for_test( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_int_log=>set_inline_for_test( abap_false ).
    zcl_dh_int_test=>set_probe_for_test( VALUE #( ) ).
  ENDMETHOD.

  METHOD int_test_http_401_error.
    " HTTP hedefi 401 dönerse bağlantı başarılı sayılmaz (final inceleme #10): yalnız 2xx/3xx başarı.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_int_cfg WITH EMPTY KEY.
    DATA lt_dest TYPE STANDARD TABLE OF rfcdes WITH EMPTY KEY.
    lt_cfg = VALUE #( ( code = 'API' status = 'C' dest = 'ZDH_API' ) ).
    lt_dest = VALUE #( ( rfcdest = 'ZDH_API' rfctype = 'G' ) ).
    go_env->insert_test_data( lt_cfg ).
    go_env->insert_test_data( lt_dest ).
    DATA(lo_probe) = NEW ltcl_int_probe( ).
    lo_probe->ms_resp = VALUE #( code = 401 ms = 12 ).
    zcl_dh_int_test=>set_probe_for_test( lo_probe ).
    DATA(ls) = zcl_dh_int_test=>run( 'API' ).
    cl_abap_unit_assert=>assert_equals( act = ls-result exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `HTTP 401` ).
  ENDMETHOD.

  METHOD given_int.
    DATA lt TYPE STANDARD TABLE OF zdh_int_cfg WITH EMPTY KEY.
    lt = VALUE #( ( code = iv_code status = iv_status ) ).
    go_env->insert_test_data( lt ).
  ENDMETHOD.

  METHOD int_test_planned.
    given_int( iv_code = 'ESIGN' iv_status = 'P' ).
    DATA(ls) = zcl_dh_int_test=>run( 'ESIGN' ).
    cl_abap_unit_assert=>assert_equals( act = ls-result exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `PROVIDER` ).
  ENDMETHOD.

  METHOD int_test_cs_all_servers.
    " Tanımlı sunucu yok: test hata, ileti NOSERVER (kurulumda ZDH_SERVER girilmeli).
    given_int( 'CS' ).
    DATA(ls) = zcl_dh_int_test=>run( 'CS' ).
    cl_abap_unit_assert=>assert_equals( act = ls-result exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `NOSERVER` ).
  ENDMETHOD.

  METHOD int_test_mail_sender_missing.
    given_int( 'MAIL' ).
    DATA(ls) = zcl_dh_int_test=>run( 'MAIL' ).
    cl_abap_unit_assert=>assert_equals( act = ls-result exp = 'E' ).
    cl_abap_unit_assert=>assert_equals( act = ls-message exp = `MAIL_SENDER` ).
    SELECT SINGLE code, log_result FROM zdh_int_log INTO @DATA(ls_log).
    cl_abap_unit_assert=>assert_equals( act = ls_log-code exp = 'MAIL' ).
    cl_abap_unit_assert=>assert_equals( act = ls_log-log_result exp = 'E' ).
  ENDMETHOD.

  METHOD int_test_config_only_ok.
    " Hedefi olmayan bağlı entegrasyon (SSO): yapılandırma var sayılır.
    given_int( 'SSO' ).
    DATA(ls) = zcl_dh_int_test=>run( 'SSO' ).
    cl_abap_unit_assert=>assert_equals( act = ls-result exp = 'S' ).
  ENDMETHOD.
ENDCLASS.
