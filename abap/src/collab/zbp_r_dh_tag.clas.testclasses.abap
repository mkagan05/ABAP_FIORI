"! Etiket (plan M3 Ruling 14): belge başına en çok 20 (110); küçük harf, # yok (011); yalnız ekleyen ya da yönetici siler.
CLASS ltcl_tag DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS tag_limit_110 FOR TESTING.
    METHODS tag_delete_only_creator FOR TESTING.
    METHODS tag_lowercase_no_hash_011 FOR TESTING.
ENDCLASS.

CLASS ltcl_tag IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_TAG' ) ( 'ZR_DH_TAG' ) ( 'ZDH_DOC' ) ( 'ZI_DH_DOCVISIBLE' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( ( doc_id = c_doc title = 'Fatura' status = 'A' ) ).
    lt_vis = VALUE #( ( docid = c_doc uname = sy-uname ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    zcl_dh_auth=>set_admin_double( abap_false ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD tag_limit_110.
    DATA lt_tag TYPE STANDARD TABLE OF zdh_tag WITH EMPTY KEY.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_tag WITH EMPTY KEY.
    DO 19 TIMES.
      APPEND VALUE #( doc_id = c_doc tag = |t{ sy-index }| created_by = sy-uname ) TO lt_tag.
      APPEND VALUE #( docid = c_doc tag = |t{ sy-index }| createdby = sy-uname ) TO lt_rap.
    ENDDO.
    go_env->insert_test_data( lt_tag ).
    go_env->insert_test_data( lt_rap ).
    MODIFY ENTITIES OF zr_dh_tag ENTITY Tag
      CREATE FIELDS ( DocId Tag ) WITH VALUE #( ( %cid = 'A' DocId = c_doc Tag = 'onay' )
                                                ( %cid = 'B' DocId = c_doc Tag = 'acil' ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_tag FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-tag ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-tag[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '110' ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    SELECT COUNT(*) FROM zdh_tag INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 19 ).
  ENDMETHOD.

  METHOD tag_delete_only_creator.
    DATA lt_tag TYPE STANDARD TABLE OF zdh_tag WITH EMPTY KEY.
    DATA lt_rap TYPE STANDARD TABLE OF zr_dh_tag WITH EMPTY KEY.
    lt_tag = VALUE #( ( doc_id = c_doc tag = 'gizli' created_by = 'OTHER' ) ).
    lt_rap = VALUE #( ( docid = c_doc tag = 'gizli' createdby = 'OTHER' ) ).
    go_env->insert_test_data( lt_tag ).
    go_env->insert_test_data( lt_rap ).
    MODIFY ENTITIES OF zr_dh_tag ENTITY Tag
      DELETE FROM VALUE #( ( DocId = c_doc Tag = 'gizli' ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed-tag ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-tag[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '040' ).
    " Yönetici silebilir.
    zcl_dh_auth=>set_admin_double( abap_true ).
    MODIFY ENTITIES OF zr_dh_tag ENTITY Tag
      DELETE FROM VALUE #( ( DocId = c_doc Tag = 'gizli' ) )
      FAILED ls_failed.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
  ENDMETHOD.

  METHOD tag_lowercase_no_hash_011.
    MODIFY ENTITIES OF zr_dh_tag ENTITY Tag
      CREATE FIELDS ( DocId Tag ) WITH VALUE #( ( %cid = 'U' DocId = c_doc Tag = 'Bakım' )
                                                ( %cid = 'H' DocId = c_doc Tag = '#bakım' ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_tag FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_equals( act = lines( ls_failed-tag ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_reported-tag[ 1 ]-%msg->if_t100_message~t100key-msgno exp = '011' ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.
ENDCLASS.
