CLASS ltd_secret DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_secret.
ENDCLASS.

CLASS ltd_secret IMPLEMENTATION.
  METHOD zif_dh_secret~get.
    rv = cl_abap_codepage=>convert_to( `your-256-bit-secret` ).
  ENDMETHOD.
ENDCLASS.

"! ICF yönlendirmesi (plan M4 Ruling 6): yalnız GET /file ve POST /callback; dosya isteği
"! Document Server JWT'si ister.
CLASS ltcl_route DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_now TYPE timestampl VALUE '20261209100000'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS unknown_path_404 FOR TESTING.
    METHODS file_without_jwt_403 FOR TESTING.
    METHODS file_signed_unknown_token_404 FOR TESTING.
    METHODS callback_wrong_method_404 FOR TESTING.
    METHODS callback_unsigned_error_1 FOR TESTING.
ENDCLASS.

CLASS ltcl_route IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_OO_SESS' ) ( 'ZDH_AUDIT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    zcl_dh_oo=>set_secret_double( NEW ltd_secret( ) ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_oo=>set_secret_double( NEW zcl_dh_secret( ) ).
  ENDMETHOD.

  METHOD unknown_path_404.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_oo_http=>route( iv_method = `GET` iv_path = `/admin` iv_token = `` iv_body = `` iv_auth = `` iv_now = c_now )-status
      exp = 404 ).
  ENDMETHOD.

  METHOD file_without_jwt_403.
    DATA(ls) = zcl_dh_oo_http=>route( iv_method = `GET` iv_path = `/file` iv_token = `abc` iv_body = `` iv_auth = `` iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 403 ).
    cl_abap_unit_assert=>assert_initial( ls-xdata ).
    ls = zcl_dh_oo_http=>route( iv_method = `GET` iv_path = `/file` iv_token = `abc` iv_body = ``
                                iv_auth = |Bearer { zcl_dh_jwt=>sign( iv_payload = `{}` iv_key = cl_abap_codepage=>convert_to( `baska` ) ) }|
                                iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 403 ).
  ENDMETHOD.

  METHOD file_signed_unknown_token_404.
    DATA(ls) = zcl_dh_oo_http=>route(
      iv_method = `GET` iv_path = `/file` iv_token = `bilinmeyen` iv_body = ``
      iv_auth   = |Bearer { zcl_dh_jwt=>sign( iv_payload = `{}` iv_key = cl_abap_codepage=>convert_to( `your-256-bit-secret` ) ) }|
      iv_now    = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 404 ).
  ENDMETHOD.

  METHOD callback_wrong_method_404.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_oo_http=>route( iv_method = `GET` iv_path = `/callback` iv_token = `` iv_body = `` iv_auth = `` iv_now = c_now )-status
      exp = 404 ).
  ENDMETHOD.

  METHOD callback_unsigned_error_1.
    DATA(ls) = zcl_dh_oo_http=>route( iv_method = `POST` iv_path = `/callback` iv_token = ``
                                      iv_body = `{"key":"x","status":2,"url":"https://oo/x"}` iv_auth = `` iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls-status exp = 200 ).
    cl_abap_unit_assert=>assert_equals( act = ls-cdata exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = ls-content_type exp = `application/json` ).
  ENDMETHOD.
ENDCLASS.
