"! Belge ilişkisi (plan M3 Ruling 14): kendine ilişki 111; değiştirme yetkisi olmadan 040.
CLASS ltcl_relation DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_d1  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_d2  TYPE zdh_uuid VALUE '000000000000000000000000000000D2'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS relate
      IMPORTING iv_from       TYPE zdh_uuid
                iv_to         TYPE zdh_uuid
      RETURNING VALUE(rv_msg) TYPE symsgno.
    METHODS relation_self_111 FOR TESTING.
    METHODS relation_needs_change_auth FOR TESTING.
ENDCLASS.

CLASS ltcl_relation IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC_REL' ) ( 'ZR_DH_DOCRELATION' ) ( 'ZDH_DOC' ) ( 'ZDH_DOC_GRANT' ) ( 'ZI_DH_DOCVISIBLE' )
      ( 'ZI_DH_USERSCOPE' ) ( 'ZDH_ORG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_org TYPE STANDARD TABLE OF zdh_org WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_doc = VALUE #( org_id = c_org doctype = 'ZFI_INV' status = 'A' conf_level = '0'
                      ( doc_id = c_d1 title = 'Sözleşme' ) ( doc_id = c_d2 title = 'Fatura' ) ).
    lt_vis = VALUE #( uname = sy-uname ( docid = c_d1 ) ( docid = c_d2 ) ).
    lt_org = VALUE #( ( org_id = c_org kind = 'U' code = 'U1' ) ).
    " Yalnız okuma: değiştirme (CH) yetkisi yok.
    lt_scope = VALUE #( ( uname = sy-uname orgid = c_org doctype = '*' conflevel = '4' action = 'RD' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_org ).
    go_env->insert_test_data( lt_scope ).
    zcl_dh_auth=>set_admin_double( abap_false ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD relate.
    MODIFY ENTITIES OF zr_dh_docrelation ENTITY DocRelation
      CREATE FIELDS ( DocId RelDocId RelKind )
      WITH VALUE #( ( %cid = 'R' DocId = iv_from RelDocId = iv_to RelKind = 'REF' ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_docrelation FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    IF ls_failed IS NOT INITIAL.
      rv_msg = ls_reported-docrelation[ 1 ]-%msg->if_t100_message~t100key-msgno.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD relation_self_111.
    cl_abap_unit_assert=>assert_equals( act = relate( iv_from = c_d1 iv_to = c_d1 ) exp = '111' ).
  ENDMETHOD.

  METHOD relation_needs_change_auth.
    cl_abap_unit_assert=>assert_equals( act = relate( iv_from = c_d1 iv_to = c_d2 ) exp = '040' ).
    SELECT COUNT(*) FROM zdh_doc_rel INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 0 ).
  ENDMETHOD.
ENDCLASS.
