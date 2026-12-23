CLASS ltcl_suggest DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS suggest_skips_existing_mandt FOR TESTING.
    METHODS suggest_unknown_table_empty FOR TESTING.
    METHODS suggest_date_type_d FOR TESTING.
ENDCLASS.

CLASS ltcl_suggest IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'DD03L' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_dd TYPE STANDARD TABLE OF dd03l WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_dd = VALUE #( as4local = 'A' tabname = 'BKPF'
      ( fieldname = 'MANDT' position = '0001' keyflag = abap_true inttype = 'C' leng = '000003' )
      ( fieldname = 'BUKRS' position = '0002' keyflag = abap_true inttype = 'C' leng = '000004' )
      ( fieldname = 'BELNR' position = '0003' keyflag = abap_true inttype = 'C' leng = '000010' )
      ( fieldname = 'GJAHR' position = '0004' keyflag = abap_true inttype = 'N' leng = '000004' )
      ( fieldname = 'BLART' position = '0005' keyflag = abap_false inttype = 'C' leng = '000002' )
      ( fieldname = 'BLDAT' position = '0006' keyflag = abap_false inttype = 'D' leng = '000008' ) ).
    go_env->insert_test_data( lt_dd ).
  ENDMETHOD.

  METHOD suggest_skips_existing_mandt.
    DATA(lt_sug) = zcl_dh_dtype_suggest=>for_object( iv_obj = 'BKPF' it_existing = VALUE #( ( `BUKRS` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_sug ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 1 ]-fieldname exp = 'BELNR' ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 2 ]-fieldname exp = 'GJAHR' ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 2 ]-ftype exp = 'N' ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 3 ]-fieldname exp = 'BLART' ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 3 ]-sap_src exp = 'BKPF-BLART' ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 1 ]-flen exp = 10 ).
  ENDMETHOD.

  METHOD suggest_unknown_table_empty.
    cl_abap_unit_assert=>assert_initial( zcl_dh_dtype_suggest=>for_object( iv_obj = 'ZNOPE' it_existing = VALUE #( ) ) ).
  ENDMETHOD.
  METHOD suggest_date_type_d.
    DATA(lt_sug) = zcl_dh_dtype_suggest=>for_object( iv_obj = 'BKPF' it_existing = VALUE #(
      ( `BUKRS` ) ( `BELNR` ) ( `GJAHR` ) ( `BLART` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_sug ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 1 ]-ftype exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = lt_sug[ 1 ]-flen exp = 8 ).
  ENDMETHOD.
ENDCLASS.
