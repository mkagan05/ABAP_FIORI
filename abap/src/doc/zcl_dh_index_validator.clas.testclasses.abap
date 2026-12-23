CLASS ltcl_validator DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS expect_error
      IMPORTING it_values TYPE zif_dh_types=>tt_index_values
                iv_msgno  TYPE symsgno.
    METHODS missing_required_010 FOR TESTING.
    METHODS numeric_field_rejects_abc_011 FOR TESTING.
    METHODS date_field_rejects_31_02_011 FOR TESTING.
    METHODS length_exceeded_012 FOR TESTING.
    METHODS value_not_in_list_013 FOR TESTING.
    METHODS optional_empty_ok FOR TESTING RAISING zcx_dh.
    METHODS valid_values_ok FOR TESTING RAISING zcx_dh.
    METHODS normalize_turkish FOR TESTING.
ENDCLASS.

CLASS ltcl_validator IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_DTFLD' ) ( 'ZDH_VLISTV' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    DATA lt_vl TYPE STANDARD TABLE OF zdh_vlistv WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_fld = VALUE #( doctype = 'INVOICE'
      ( fieldname = 'VENDOR' ftype = 'C' flen = 10 required = abap_true seq = 1 )
      ( fieldname = 'AMOUNT' ftype = 'N' flen = 15 seq = 2 )
      ( fieldname = 'DOCDATE' ftype = 'D' flen = 10 seq = 3 )
      ( fieldname = 'CITY' ftype = 'C' flen = 60 vlist = 'CITIES' seq = 4 ) ).
    lt_vl = VALUE #( vlist = 'CITIES' ( val_code = 'IST' seq = 1 ) ( val_code = 'TAS' seq = 2 ) ).
    go_env->insert_test_data( lt_fld ).
    go_env->insert_test_data( lt_vl ).
  ENDMETHOD.

  METHOD expect_error.
    TRY.
        zcl_dh_index_validator=>validate( iv_doctype = 'INVOICE' it_values = it_values ).
        cl_abap_unit_assert=>fail( |expected { iv_msgno }| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = iv_msgno ).
    ENDTRY.
  ENDMETHOD.

  METHOD missing_required_010.
    expect_error( it_values = VALUE #( ( field = 'AMOUNT' value = `12` ) ) iv_msgno = '010' ).
  ENDMETHOD.

  METHOD numeric_field_rejects_abc_011.
    expect_error( it_values = VALUE #( ( field = 'VENDOR' value = `V1` ) ( field = 'AMOUNT' value = `abc` ) )
                  iv_msgno = '011' ).
  ENDMETHOD.

  METHOD date_field_rejects_31_02_011.
    expect_error( it_values = VALUE #( ( field = 'VENDOR' value = `V1` ) ( field = 'DOCDATE' value = `2026-02-31` ) )
                  iv_msgno = '011' ).
  ENDMETHOD.

  METHOD length_exceeded_012.
    expect_error( it_values = VALUE #( ( field = 'VENDOR' value = `12345678901` ) ) iv_msgno = '012' ).
  ENDMETHOD.

  METHOD value_not_in_list_013.
    expect_error( it_values = VALUE #( ( field = 'VENDOR' value = `V1` ) ( field = 'CITY' value = `ANK` ) )
                  iv_msgno = '013' ).
  ENDMETHOD.

  METHOD optional_empty_ok.
    zcl_dh_index_validator=>validate( iv_doctype = 'INVOICE'
      it_values = VALUE #( ( field = 'VENDOR' value = `V1` ) ( field = 'AMOUNT' value = `` ) ) ).
  ENDMETHOD.

  METHOD valid_values_ok.
    zcl_dh_index_validator=>validate( iv_doctype = 'INVOICE'
      it_values = VALUE #( ( field = 'VENDOR' value = `V1` ) ( field = 'AMOUNT' value = `1250.50` )
                           ( field = 'DOCDATE' value = `2024-02-29` ) ( field = 'CITY' value = `TAS` ) ) ).
  ENDMETHOD.

  METHOD normalize_turkish.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_validator=>normalize_for_search( `istanbul` ) exp = `İSTANBUL` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_validator=>normalize_for_search( `İstanbul` ) exp = `İSTANBUL` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_validator=>normalize_for_search( ` İSTANBUL ` ) exp = `İSTANBUL` ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_validator=>normalize_for_search( `ırmak` ) exp = `IRMAK` ).
  ENDMETHOD.
ENDCLASS.
