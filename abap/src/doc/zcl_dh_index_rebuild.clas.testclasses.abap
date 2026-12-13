CLASS ltcl_rebuild DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_doc1 TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_doc2 TYPE zdh_uuid VALUE '000000000000000000000000000000D2'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS rebuild_updates_value_s FOR TESTING.
    METHODS rebuild_only_doctype FOR TESTING.
    METHODS rebuild_in_packages FOR TESTING.
ENDCLASS.

CLASS ltcl_rebuild IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_DOC' ) ( 'ZDH_INDEX' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_idx TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc1 doctype = 'ZT_A' ) ( doc_id = c_doc2 doctype = 'ZT_B' ) ).
    lt_idx = VALUE #( ( doc_id = c_doc1 fieldname = 'NAME1' value_c = ' Ab  Ç ' )
                      ( doc_id = c_doc2 fieldname = 'NAME1' value_c = 'Xy' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_idx ).
  ENDMETHOD.

  METHOD rebuild_updates_value_s.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_rebuild=>run( ) exp = 2 ).
    SELECT SINGLE value_s FROM zdh_index WHERE doc_id = @c_doc1 INTO @DATA(lv_s).
    cl_abap_unit_assert=>assert_equals( act = lv_s exp = zcl_dh_index_validator=>normalize_for_search( `Ab  Ç` ) ).
    " İkinci çalıştırmada değişen satır yok.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_rebuild=>run( ) exp = 0 ).
  ENDMETHOD.

  METHOD rebuild_only_doctype.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_rebuild=>run( iv_doctype = 'ZT_B' ) exp = 1 ).
    SELECT SINGLE value_s FROM zdh_index WHERE doc_id = @c_doc1 INTO @DATA(lv_s).
    cl_abap_unit_assert=>assert_initial( lv_s ).
  ENDMETHOD.

  METHOD rebuild_in_packages.
    " Paket boyu 1: tablo tek seferde belleğe alınmaz; tüm satırlar yine işlenir.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_index_rebuild=>run( iv_package = 1 ) exp = 2 ).
    SELECT SINGLE value_s FROM zdh_index WHERE doc_id = @c_doc2 INTO @DATA(lv_s).
    cl_abap_unit_assert=>assert_equals( act = lv_s exp = zcl_dh_index_validator=>normalize_for_search( `Xy` ) ).
  ENDMETHOD.
ENDCLASS.
