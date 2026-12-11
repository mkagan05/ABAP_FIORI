CLASS ltcl_config DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_cut TYPE REF TO zcl_dh_config.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS default_max_file_is_100 FOR TESTING.
    METHODS config_overrides_default FOR TESTING.
    METHODS extensions_lowercased FOR TESTING.
    METHODS default_extensions FOR TESTING.
    METHODS default_trash_days_is_30 FOR TESTING.
    METHODS inactive_repo_raises_020 FOR TESTING.
    METHODS unknown_repo_raises_020 FOR TESTING.
    METHODS active_repo_returned FOR TESTING RAISING zcx_dh.
    METHODS config_defaults_new_keys FOR TESTING.
    METHODS config_new_keys_override FOR TESTING.
    METHODS config_new_keys_invalid FOR TESTING.
ENDCLASS.

CLASS ltcl_config IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_CONFIG' ) ( 'ZDH_REPO' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    mo_cut = zcl_dh_config=>get_instance( ).
  ENDMETHOD.

  METHOD default_max_file_is_100.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_max_file_mb( ) exp = 100 ).
  ENDMETHOD.

  METHOD config_overrides_default.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'MAX_FILE_MB' conf_value = '25' ) ).
    go_env->insert_test_data( lt_conf ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_max_file_mb( ) exp = 25 ).
  ENDMETHOD.

  METHOD extensions_lowercased.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'ALLOWED_EXTENSIONS' conf_value = 'PDF, Tif' ) ).
    go_env->insert_test_data( lt_conf ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_allowed_extensions( )
                                        exp = VALUE string_table( ( `pdf` ) ( `tif` ) ) ).
  ENDMETHOD.

  METHOD default_extensions.
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->get_allowed_extensions( )
      exp = VALUE string_table( ( `pdf` ) ( `tif` ) ( `tiff` ) ( `jpg` ) ( `jpeg` ) ( `png` ) ( `docx` ) ( `xlsx` ) ( `dwg` ) ) ).
  ENDMETHOD.

  METHOD default_trash_days_is_30.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_trash_days( ) exp = 30 ).
  ENDMETHOD.

  METHOD inactive_repo_raises_020.
    DATA lt_repo TYPE STANDARD TABLE OF zdh_repo WITH EMPTY KEY.
    lt_repo = VALUE #( ( repo_id = 'Z1' storage_kind = 'CS' active = abap_false ) ).
    go_env->insert_test_data( lt_repo ).
    TRY.
        mo_cut->get_repo( 'Z1' ).
        cl_abap_unit_assert=>fail( 'exception expected' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '020' ).
    ENDTRY.
  ENDMETHOD.

  METHOD unknown_repo_raises_020.
    TRY.
        mo_cut->get_repo( 'Q9' ).
        cl_abap_unit_assert=>fail( 'exception expected' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '020' ).
    ENDTRY.
  ENDMETHOD.

  METHOD active_repo_returned.
    DATA lt_repo TYPE STANDARD TABLE OF zdh_repo WITH EMPTY KEY.
    lt_repo = VALUE #( ( repo_id = 'Z2' storage_kind = 'CS' active = abap_true ) ).
    go_env->insert_test_data( lt_repo ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_repo( 'Z2' )-storage_kind exp = 'CS' ).
  ENDMETHOD.

  METHOD config_defaults_new_keys.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_share_days( ) exp = 7 ).
    cl_abap_unit_assert=>assert_initial( mo_cut->get_default_lang( ) ).
  ENDMETHOD.

  METHOD config_new_keys_override.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'SHARE_DEFAULT_DAYS' conf_value = '14' )
                       ( conf_key = 'DEFAULT_LANG' conf_value = 'UZ' ) ).
    go_env->insert_test_data( lt_conf ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_share_days( ) exp = 14 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_default_lang( ) exp = 'uz' ).
  ENDMETHOD.

  METHOD config_new_keys_invalid.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_conf = VALUE #( ( conf_key = 'SHARE_DEFAULT_DAYS' conf_value = '900' )
                       ( conf_key = 'DEFAULT_LANG' conf_value = 'de' ) ).
    go_env->insert_test_data( lt_conf ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->get_share_days( ) exp = 7 ).
    cl_abap_unit_assert=>assert_initial( mo_cut->get_default_lang( ) ).
  ENDMETHOD.
ENDCLASS.
