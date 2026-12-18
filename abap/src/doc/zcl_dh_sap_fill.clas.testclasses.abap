CLASS ltcl_sap_fill DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS key_where_splits_by_dd03l FOR TESTING RAISING cx_static_check.
    METHODS key_where_partial_key FOR TESTING RAISING cx_static_check.
    METHODS key_where_quotes_value FOR TESTING RAISING cx_static_check.
    METHODS key_where_too_many_parts FOR TESTING.
    METHODS key_where_unknown_table FOR TESTING.
    METHODS fill_skips_unknown_table FOR TESTING.
    METHODS key_where_by_name_from_base FOR TESTING RAISING cx_static_check.
    METHODS key_where_base_other_key FOR TESTING.
ENDCLASS.

CLASS ltcl_sap_fill IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'DD03L' ) ( 'ZDH_DTFLD' ) ( 'ZDH_DTYPE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_dd TYPE STANDARD TABLE OF dd03l WITH EMPTY KEY.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_dd = VALUE #( as4local = 'A' tabname = 'BKPF'
      ( fieldname = 'MANDT' position = '0001' keyflag = abap_true )
      ( fieldname = 'BUKRS' position = '0002' keyflag = abap_true )
      ( fieldname = 'GJAHR' position = '0004' keyflag = abap_true )
      ( fieldname = 'BELNR' position = '0003' keyflag = abap_true )
      ( fieldname = 'BLDAT' position = '0005' keyflag = abap_false ) ).
    lt_dd = VALUE #( BASE lt_dd as4local = 'A' tabname = 'BSEG'
      ( fieldname = 'MANDT' position = '0001' keyflag = abap_true )
      ( fieldname = 'BUKRS' position = '0002' keyflag = abap_true )
      ( fieldname = 'BELNR' position = '0003' keyflag = abap_true )
      ( fieldname = 'GJAHR' position = '0004' keyflag = abap_true )
      ( fieldname = 'BUZEI' position = '0005' keyflag = abap_true ) ).
    lt_dd = VALUE #( BASE lt_dd as4local = 'A' tabname = 'LFA1'
      ( fieldname = 'MANDT' position = '0001' keyflag = abap_true )
      ( fieldname = 'LIFNR' position = '0002' keyflag = abap_true ) ).
    go_env->insert_test_data( lt_dd ).
    lt_fld = VALUE #( ( doctype = 'ZFI_INV' fieldname = 'XBLNR' sap_src = 'ZNOPE-XBLNR' ) ).
    go_env->insert_test_data( lt_fld ).
  ENDMETHOD.

  METHOD key_where_splits_by_dd03l.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_sap_fill=>key_where( iv_table = 'BKPF' iv_key = '2000  5100014756 2026' )
      exp = `BUKRS = '2000' AND BELNR = '5100014756' AND GJAHR = '2026'` ).
  ENDMETHOD.

  METHOD key_where_partial_key.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_sap_fill=>key_where( iv_table = 'bkpf' iv_key = '2000' )
                                        exp = `BUKRS = '2000'` ).
  ENDMETHOD.

  METHOD key_where_quotes_value.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_sap_fill=>key_where( iv_table = 'BKPF' iv_key = `20'0` )
                                        exp = `BUKRS = '20''0'` ).
  ENDMETHOD.

  METHOD key_where_too_many_parts.
    TRY.
        zcl_dh_sap_fill=>key_where( iv_table = 'BKPF' iv_key = '2000 5100014756 2026 X' ).
        cl_abap_unit_assert=>fail( 'zcx_dh beklenirdi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '011' ).
    ENDTRY.
  ENDMETHOD.

  METHOD key_where_unknown_table.
    TRY.
        zcl_dh_sap_fill=>key_where( iv_table = 'ZNOPE' iv_key = '1' ).
        cl_abap_unit_assert=>fail( 'zcx_dh beklenirdi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '011' ).
    ENDTRY.
  ENDMETHOD.

  METHOD fill_skips_unknown_table.
    cl_abap_unit_assert=>assert_initial( zcl_dh_sap_fill=>fill( iv_doctype = 'ZFI_INV' iv_key = '1' ) ).
  ENDMETHOD.

  METHOD key_where_by_name_from_base.
    " Belge türünün nesnesi BKPF: BSEG anahtarı adla eşlenir, BUZEI parçası yok (kısmi anahtar).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_dh_sap_fill=>key_where( iv_table = 'BSEG' iv_key = '2000 5100014756 2026' iv_base = 'BKPF' )
      exp = `BUKRS = '2000' AND BELNR = '5100014756' AND GJAHR = '2026'` ).
  ENDMETHOD.

  METHOD key_where_base_other_key.
    " LFA1 anahtarı (LIFNR) BKPF anahtarında yok: yanlış satır okunmasın diye tablo atlanır.
    TRY.
        zcl_dh_sap_fill=>key_where( iv_table = 'LFA1' iv_key = '2000 5100014756 2026' iv_base = 'BKPF' ).
        cl_abap_unit_assert=>fail( 'zcx_dh beklenirdi' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '011' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
