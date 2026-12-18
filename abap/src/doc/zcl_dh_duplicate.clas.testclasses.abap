CLASS ltd_visibility DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_visibility.
    DATA mt_visible TYPE HASHED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
ENDCLASS.

CLASS ltd_visibility IMPLEMENTATION.
  METHOD zif_dh_visibility~can_read.
    rv = xsdbool( line_exists( mt_visible[ table_line = iv_doc_id ] ) ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_duplicate DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CONSTANTS: c_doc1 TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_doc2 TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_hash TYPE zdh_sha256 VALUE 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'.
    DATA mo_vis TYPE REF TO ltd_visibility.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS same_hash_visible_gives_title FOR TESTING.
    METHODS same_hash_hidden_no_title FOR TESTING.
    METHODS index_key_match_two_fields FOR TESTING.
    METHODS index_key_partial_match_no_hit FOR TESTING.
    METHODS no_dupkey_skips_key_check FOR TESTING.
    METHODS trashed_doc_still_detected FOR TESTING.
ENDCLASS.

CLASS ltcl_duplicate IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_INDEX' ) ( 'ZDH_DUPKEY' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_idx TYPE STANDARD TABLE OF zdh_index WITH EMPTY KEY.
    DATA lt_key TYPE STANDARD TABLE OF zdh_dupkey WITH EMPTY KEY.
    go_env->clear_doubles( ).
    mo_vis = NEW #( ).
    lt_doc = VALUE #( ( doc_id = c_doc1 doctype = 'INVOICE' title = 'Fatura 1' status = 'A' cur_ver = 1 )
                      ( doc_id = c_doc2 doctype = 'CONTRACT' title = 'Sözleşme' status = 'A' cur_ver = 1 ) ).
    lt_ver = VALUE #( ( doc_id = c_doc1 ver_no = 1 sha256 = c_hash ) ).
    lt_idx = VALUE #( ( doc_id = c_doc1 fieldname = 'VENDOR' value_s = 'V100' )
                      ( doc_id = c_doc1 fieldname = 'INVNO' value_s = 'İ-7' )
                      ( doc_id = c_doc2 fieldname = 'VENDOR' value_s = 'V100' ) ).
    lt_key = VALUE #( doctype = 'INVOICE' ( fieldname = 'VENDOR' ) ( fieldname = 'INVNO' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_idx ).
    go_env->insert_test_data( lt_key ).
  ENDMETHOD.

  METHOD same_hash_visible_gives_title.
    INSERT c_doc1 INTO TABLE mo_vis->mt_visible.
    DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype = 'CONTRACT' iv_sha256 = c_hash
                                            it_values = VALUE #( ) io_visibility = mo_vis ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-kind exp = 'H' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-visible exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = c_doc1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-title exp = `Fatura 1` ).
  ENDMETHOD.

  METHOD same_hash_hidden_no_title.
    DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype = 'CONTRACT' iv_sha256 = c_hash
                                            it_values = VALUE #( ) io_visibility = mo_vis ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-visible exp = abap_false ).
    cl_abap_unit_assert=>assert_initial( lt_hits[ 1 ]-doc_id ).
    cl_abap_unit_assert=>assert_initial( lt_hits[ 1 ]-title ).
  ENDMETHOD.

  METHOD index_key_match_two_fields.
    INSERT c_doc1 INTO TABLE mo_vis->mt_visible.
    " Arama normalize edilir: 'i-7' → 'İ-7', ' v100 ' → 'V100'.
    DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype = 'INVOICE' iv_sha256 = ''
      it_values = VALUE #( ( field = 'VENDOR' value = ` v100 ` ) ( field = 'INVNO' value = `i-7` ) )
      io_visibility = mo_vis ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-kind exp = 'K' ).
    cl_abap_unit_assert=>assert_equals( act = lt_hits[ 1 ]-doc_id exp = c_doc1 ).
  ENDMETHOD.

  METHOD index_key_partial_match_no_hit.
    DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype = 'INVOICE' iv_sha256 = ''
      it_values = VALUE #( ( field = 'VENDOR' value = `V100` ) ( field = 'INVNO' value = `X-9` ) )
      io_visibility = mo_vis ).
    cl_abap_unit_assert=>assert_initial( lt_hits ).
  ENDMETHOD.

  METHOD no_dupkey_skips_key_check.
    " CONTRACT için ZDH_DUPKEY yok: aynı VENDOR değeri isabet sayılmaz.
    DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype = 'CONTRACT' iv_sha256 = ''
      it_values = VALUE #( ( field = 'VENDOR' value = `V100` ) ) io_visibility = mo_vis ).
    cl_abap_unit_assert=>assert_initial( lt_hits ).
  ENDMETHOD.

  METHOD trashed_doc_still_detected.
    UPDATE zdh_doc SET status = 'T' WHERE doc_id = @c_doc1.
    DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype = 'INVOICE' iv_sha256 = c_hash
                                            it_values = VALUE #( ) io_visibility = mo_vis ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hits ) exp = 1 ).
  ENDMETHOD.
ENDCLASS.
