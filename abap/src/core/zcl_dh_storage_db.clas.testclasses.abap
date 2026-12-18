CLASS ltcl_storage_db DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_cut TYPE REF TO zif_dh_storage.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS db_roundtrip FOR TESTING RAISING zcx_dh.
    METHODS db_delete_then_read_raises_021 FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_storage_db IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_CONTENT_DEV' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
    mo_cut = NEW zcl_dh_storage_db( ).
  ENDMETHOD.

  METHOD db_roundtrip.
    DATA(lv_content) = CONV xstring( '255044462D312E34' ).
    DATA(lv_id) = mo_cut->create( iv_content = lv_content iv_mime = `application/pdf` iv_file_name = `a.pdf` ).
    cl_abap_unit_assert=>assert_not_initial( lv_id ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->read( lv_id ) exp = lv_content ).
  ENDMETHOD.

  METHOD db_delete_then_read_raises_021.
    DATA(lv_id) = mo_cut->create( iv_content = CONV xstring( '01' ) iv_mime = `text/plain` iv_file_name = `a.txt` ).
    mo_cut->delete( lv_id ).
    TRY.
        mo_cut->read( lv_id ).
        cl_abap_unit_assert=>fail( 'exception expected' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '021' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
