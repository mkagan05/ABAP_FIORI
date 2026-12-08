CLASS ltcl_factory DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS set_client_category IMPORTING iv_category TYPE t000-cccategory.
    METHODS db_in_production_raises_022 FOR TESTING.
    METHODS factory_db_in_dev_returns_db FOR TESTING RAISING zcx_dh.
    METHODS factory_cs_returns_cs FOR TESTING RAISING zcx_dh.
    METHODS unknown_repo_raises_020 FOR TESTING.
    METHODS injected_double_wins FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_factory IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_REPO' ) ( 'T000' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_repo TYPE STANDARD TABLE OF zdh_repo WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_repo = VALUE #( ( repo_id = 'ZD' storage_kind = 'DB' active = abap_true )
                       ( repo_id = 'Z1' storage_kind = 'CS' active = abap_true ) ).
    go_env->insert_test_data( lt_repo ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_storage_factory=>clear_test_doubles( ).
  ENDMETHOD.

  METHOD set_client_category.
    DATA lt_t000 TYPE STANDARD TABLE OF t000 WITH EMPTY KEY.
    lt_t000 = VALUE #( ( mandt = sy-mandt cccategory = iv_category ) ).
    go_env->insert_test_data( lt_t000 ).
  ENDMETHOD.

  METHOD db_in_production_raises_022.
    set_client_category( 'P' ).
    TRY.
        zcl_dh_storage_factory=>get( 'ZD' ).
        cl_abap_unit_assert=>fail( 'exception expected' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '022' ).
    ENDTRY.
  ENDMETHOD.

  METHOD factory_db_in_dev_returns_db.
    set_client_category( 'C' ).
    DATA(lo) = zcl_dh_storage_factory=>get( 'ZD' ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo IS INSTANCE OF zcl_dh_storage_db ) ).
  ENDMETHOD.

  METHOD factory_cs_returns_cs.
    DATA(lo) = zcl_dh_storage_factory=>get( 'Z1' ).
    cl_abap_unit_assert=>assert_true( xsdbool( lo IS INSTANCE OF zcl_dh_storage_cs ) ).
  ENDMETHOD.

  METHOD unknown_repo_raises_020.
    TRY.
        zcl_dh_storage_factory=>get( 'Q9' ).
        cl_abap_unit_assert=>fail( 'exception expected' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '020' ).
    ENDTRY.
  ENDMETHOD.

  METHOD injected_double_wins.
    DATA(lo_double) = NEW zcl_dh_storage_db( ).
    zcl_dh_storage_factory=>set_test_double( iv_repo_id = 'Z1' io_storage = lo_double ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_storage_factory=>get( 'Z1' ) exp = lo_double ).
  ENDMETHOD.
ENDCLASS.
