CLASS ltcl_setup DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS seed_is_idempotent FOR TESTING.
    "! Plan adı seed_does_not_create_db_repo_in_production (ABAP'ta en fazla 30 karakter)
    METHODS no_db_repo_in_production FOR TESTING.
    METHODS dev_client_gets_db_repo FOR TESTING.
    METHODS existing_value_is_kept FOR TESTING.
    METHODS client_category IMPORTING iv_category TYPE t000-cccategory.
    METHODS config_count RETURNING VALUE(rv) TYPE i.
ENDCLASS.

CLASS ltcl_setup IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create(
      i_dependency_list = VALUE #( ( 'ZDH_CONFIG' ) ( 'ZDH_REPO' ) ( 'T000' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD client_category.
    DATA lt_t000 TYPE STANDARD TABLE OF t000 WITH EMPTY KEY.
    lt_t000 = VALUE #( ( mandt = sy-mandt cccategory = iv_category ) ).
    go_env->insert_test_data( lt_t000 ).
  ENDMETHOD.

  METHOD config_count.
    SELECT COUNT(*) FROM zdh_config INTO @rv.
  ENDMETHOD.

  METHOD seed_is_idempotent.
    client_category( 'T' ).
    DATA(lt_first) = zcl_dh_setup=>seed( ).
    DATA(lv_after_first) = config_count( ).
    DATA(lt_second) = zcl_dh_setup=>seed( ).

    cl_abap_unit_assert=>assert_equals( act = lv_after_first exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = config_count( ) exp = 3 ).
    SELECT COUNT(*) FROM zdh_repo WHERE repo_id = @zcl_dh_setup=>gc_dev_repo INTO @DATA(lv_repos).
    cl_abap_unit_assert=>assert_equals( act = lv_repos exp = 1 ).
    cl_abap_unit_assert=>assert_not_initial( lt_first ).
    cl_abap_unit_assert=>assert_initial( lt_second ).
  ENDMETHOD.

  METHOD no_db_repo_in_production.
    client_category( 'P' ).
    zcl_dh_setup=>seed( ).
    SELECT COUNT(*) FROM zdh_repo WHERE storage_kind = 'DB' INTO @DATA(lv_db).
    cl_abap_unit_assert=>assert_equals( act = lv_db exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = config_count( ) exp = 3 ).
  ENDMETHOD.

  METHOD dev_client_gets_db_repo.
    client_category( 'C' ).
    zcl_dh_setup=>seed( ).
    SELECT SINGLE * FROM zdh_repo WHERE repo_id = @zcl_dh_setup=>gc_dev_repo INTO @DATA(ls_repo).
    cl_abap_unit_assert=>assert_subrc( ).
    cl_abap_unit_assert=>assert_equals( act = ls_repo-storage_kind exp = 'DB' ).
    cl_abap_unit_assert=>assert_equals( act = ls_repo-active exp = abap_true ).
  ENDMETHOD.

  METHOD existing_value_is_kept.
    DATA lt_conf TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    client_category( 'T' ).
    lt_conf = VALUE #( ( conf_key = zcl_dh_config=>gc_key-max_file_mb conf_value = '25' ) ).
    go_env->insert_test_data( lt_conf ).
    zcl_dh_setup=>seed( ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_config=>get_instance( )->get_max_file_mb( ) exp = 25 ).
  ENDMETHOD.
ENDCLASS.
