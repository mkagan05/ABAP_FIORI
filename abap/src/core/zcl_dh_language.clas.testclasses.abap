CLASS ltcl_language DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS pref_wins_over_logon FOR TESTING.
    METHODS logon_ru_maps_ru FOR TESTING.
    METHODS logon_tr_maps_tr FOR TESTING.
    METHODS logon_de_falls_back_en FOR TESTING.
    METHODS default_lang_when_no_pref FOR TESTING.
ENDCLASS.

CLASS ltcl_language IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_USER_PREF' ) ( 'ZDH_CONFIG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD pref_wins_over_logon.
    DATA lt_pref TYPE STANDARD TABLE OF zdh_user_pref WITH EMPTY KEY.
    lt_pref = VALUE #( ( uname = 'TESTUSER' lang = 'uz' ) ).
    go_env->insert_test_data( lt_pref ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_language=>get_user_language( iv_uname = 'TESTUSER' iv_logon_lang = 'R' )
      exp = 'uz' ).
  ENDMETHOD.

  METHOD logon_ru_maps_ru.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_language=>get_user_language( iv_uname = 'NOPREF' iv_logon_lang = 'R' ) exp = 'ru' ).
  ENDMETHOD.

  METHOD logon_tr_maps_tr.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_language=>get_user_language( iv_uname = 'NOPREF' iv_logon_lang = 'T' ) exp = 'tr' ).
  ENDMETHOD.

  METHOD logon_de_falls_back_en.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_language=>get_user_language( iv_uname = 'NOPREF' iv_logon_lang = 'D' ) exp = 'en' ).
  ENDMETHOD.

  METHOD default_lang_when_no_pref.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'DEFAULT_LANG' conf_value = 'uz' ) ).
    go_env->insert_test_data( lt_conf ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_language=>get_user_language( iv_uname = 'NOPREF' iv_logon_lang = 'R' ) exp = 'uz' ).
  ENDMETHOD.
ENDCLASS.
