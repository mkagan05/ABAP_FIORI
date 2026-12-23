"! Yetki analizi satırları (plan M7a Task 3): hesap ZCL_DH_AUTH'ta, burada eşleme ve erişim.
CLASS ltcl_query DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_r1  TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_u1  TYPE zdh_uuid VALUE '000000000000000000000000000000B1',
               c_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D1'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS query_eff_rows FOR TESTING.
    METHODS query_other_user_needs_admin FOR TESTING.
    METHODS query_step_rows_with_doc FOR TESTING.
    METHODS query_step_docno_not_found FOR TESTING.
    METHODS query_step_docid_with_dashes FOR TESTING.
    METHODS query_step_doctype_from_doc FOR TESTING.
    "! M7a: yönetici olmayan kişi göremediği belgeyi AuthStep ile yoklayamaz (başlık, birim sızmaz).
    METHODS query_step_hidden_doc_self FOR TESTING.
ENDCLASS.

CLASS ltcl_query IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_USER' ) ( 'ZDH_USER_LOCK' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_ROLE_PERM' ) ( 'ZI_DH_ROLECOVER' )
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_GRANT' ) ( 'ZDH_FLD_RULE' ) ( 'ZDH_ROLE_APP' ) ( 'ZDH_DTYPE' ) ( 'ZI_DH_DOCVISIBLE' )
      ( 'ZDH_FOLDER_DOC' ) ( 'ZI_DH_FOLDERBLOCKED' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_dt TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    DATA lt_user TYPE STANDARD TABLE OF zdh_user WITH EMPTY KEY.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_perm TYPE STANDARD TABLE OF zdh_role_perm WITH EMPTY KEY.
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_dt = VALUE #( ( doctype = 'ZFI_INV' ) ( doctype = 'ZHR_CV' ) ).
    lt_user = VALUE #( ( uname = 'ALICE' org_id = c_u1 ) ).
    lt_ur = VALUE #( ( uname = 'ALICE' role_id = c_r1 scope = 'O' conf_level = '4' ) ).
    lt_perm = VALUE #( ( role_id = c_r1 doctype = 'ZFI_INV' action = 'RD' ) ).
    lt_cover = VALUE #( ( uname = 'ALICE' roleid = c_r1 orgid = c_u1 conflevel = '4' scope = 'O' ) ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZFI_INV' org_id = c_u1 conf_level = '1' status = 'A'
                        title = 'Fatura 450004712' ) ).
    go_env->insert_test_data( lt_dt ).
    go_env->insert_test_data( lt_user ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_perm ).
    go_env->insert_test_data( lt_cover ).
    go_env->insert_test_data( lt_doc ).
    zcl_dh_auth=>set_admin_double( abap_true ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_auth=>clear_admin_double( ).
  ENDMETHOD.

  METHOD query_eff_rows.
    DATA(lt) = zcl_dh_q_auth=>eff_rows( 'ALICE' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 18 ).
    DATA(ls_rd) = lt[ doctype = 'ZFI_INV' action = 'RD' ].
    cl_abap_unit_assert=>assert_true( ls_rd-allowed ).
    cl_abap_unit_assert=>assert_equals( act = ls_rd-sources exp = |{ c_r1 }:O:{ VALUE zdh_uuid( ) }| ).
  ENDMETHOD.

  METHOD query_other_user_needs_admin.
    zcl_dh_auth=>set_admin_double( abap_false ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_q_auth=>eff_rows( 'ALICE' ) ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_q_auth=>step_rows( iv_uname = 'ALICE' iv_doctype = 'ZFI_INV'
                                                                   iv_action = 'RD' ) ).
  ENDMETHOD.

  METHOD query_step_rows_with_doc.
    DATA(lt) = zcl_dh_q_auth=>step_rows( iv_uname = 'ALICE' iv_doctype = 'ZFI_INV' iv_action = 'RD'
                                          iv_docno = 'fatura 450004712' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 7 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-verdict exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 4 ]-outcome exp = 'P' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-docid exp = c_doc ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-orgid exp = c_u1 ).
  ENDMETHOD.

  METHOD query_step_docno_not_found.
    cl_abap_unit_assert=>assert_initial( zcl_dh_q_auth=>step_rows( iv_uname = 'ALICE' iv_doctype = 'ZFI_INV'
                                                                   iv_action = 'RD' iv_docno = 'YOK-1' ) ).
  ENDMETHOD.
  METHOD query_step_docid_with_dashes.
    " Belge detayından "Yetki analizinde aç": OData kimliği tireli gelir.
    DATA(lt) = zcl_dh_q_auth=>step_rows( iv_uname = 'ALICE' iv_doctype = '' iv_action = 'RD'
                                          iv_docno = '00000000-0000-0000-0000-0000000000d1' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 7 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-docid exp = c_doc ).
  ENDMETHOD.
  METHOD query_step_doctype_from_doc.
    " "Belge ile test et": tür verilmez, belgenin türü kullanılır.
    DATA(lt) = zcl_dh_q_auth=>step_rows( iv_uname = 'ALICE' iv_doctype = '' iv_action = 'RD'
                                          iv_docno = 'fatura 450004712' ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt ) exp = 7 ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-doctype exp = 'ZFI_INV' ).
    cl_abap_unit_assert=>assert_equals( act = lt[ 1 ]-verdict exp = 'P' ).
  ENDMETHOD.

  METHOD query_step_hidden_doc_self.
    zcl_dh_auth=>set_admin_double( abap_false ).
    cl_abap_unit_assert=>assert_initial( zcl_dh_q_auth=>step_rows( iv_uname = sy-uname iv_doctype = ''
                                                                   iv_action = 'RD' iv_docno = 'fatura 450004712' ) ).
  ENDMETHOD.
ENDCLASS.
