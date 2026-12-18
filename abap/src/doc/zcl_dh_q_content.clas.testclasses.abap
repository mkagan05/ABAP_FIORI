CLASS ltd_storage DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_storage.
    DATA mv_reads TYPE i.
ENDCLASS.

CLASS ltd_storage IMPLEMENTATION.
  METHOD zif_dh_storage~create.
    rv_storage_id = 'X'.
  ENDMETHOD.

  METHOD zif_dh_storage~read.
    mv_reads = mv_reads + 1.
    rv_content = 'CAFE'.
  ENDMETHOD.

  METHOD zif_dh_storage~delete.
    RETURN.
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_content DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_kvkk_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_plain_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_pend_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D3'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_storage TYPE REF TO ltd_storage.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! Belge görünür; iv_dw ile türde indirme (DW) izni de verilir.
    METHODS make_visible IMPORTING iv_doc_id TYPE zdh_uuid iv_dw TYPE abap_bool DEFAULT abap_false.
    METHODS log_actions IMPORTING iv_doc_id TYPE zdh_uuid RETURNING VALUE(rt) TYPE string_table.
    METHODS unauthorized_no_row_no_read FOR TESTING.
    METHODS kvkk_type_logs_prev FOR TESTING.
    METHODS kvkk_download_logs_down FOR TESTING.
    METHODS download_needs_dw FOR TESTING.
    METHODS download_by_share_grant FOR TESTING.
    METHODS non_kvkk_type_logs_nothing FOR TESTING.
    METHODS pending_content_read_from_db FOR TESTING.
    METHODS register_view_logs_view FOR TESTING.
    METHODS register_view_non_kvkk_no_log FOR TESTING.
    METHODS denied_read_is_audited FOR TESTING.
    METHODS allowed_read_not_denied FOR TESTING.
    METHODS interim_reader_gets_released FOR TESTING.
    METHODS interim_only_reader_not_found FOR TESTING.
    METHODS interim_editor_gets_interim FOR TESTING.
    METHODS add_interim.
ENDCLASS.

CLASS ltcl_content IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_DTYPE' ) ( 'ZDH_ACCESS_LOG' ) ( 'ZDH_REPO' ) ( 'T000' )
      ( 'ZI_DH_DOCVISIBLE' ) ( 'ZDH_AUDIT' ) ( 'ZI_DH_USERSCOPE' ) ( 'ZDH_DOC_GRANT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_dtype TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    go_env->clear_doubles( ).
    zcl_dh_audit=>set_access_log_inline_for_test( abap_true ).
    mo_storage = NEW #( ).
    zcl_dh_storage_factory=>set_test_double( iv_repo_id = 'CS' io_storage = mo_storage ).
    lt_dtype = VALUE #( ( doctype = 'HR' repo_id = 'CS' kvkk = abap_true active = abap_true )
                        ( doctype = 'INVOICE' repo_id = 'CS' active = abap_true ) ).
    lt_doc = VALUE #( status = 'A' cur_ver = 1
                      ( doc_id = c_kvkk_doc doctype = 'HR' )
                      ( doc_id = c_plain_doc doctype = 'INVOICE' )
                      ( doc_id = c_pend_doc doctype = 'INVOICE' ) ).
    lt_ver = VALUE #( ver_no = 1 repo_id = 'CS' mime = 'application/pdf'
                      ( doc_id = c_kvkk_doc file_name = 'cv.pdf' storage_id = 'S1' )
                      ( doc_id = c_plain_doc file_name = 'inv.pdf' storage_id = 'S2' )
                      ( doc_id = c_pend_doc file_name = 'p.pdf' content = 'BEEF' ) ).
    go_env->insert_test_data( lt_dtype ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_storage_factory=>clear_test_doubles( ).
    zcl_dh_audit=>set_access_log_inline_for_test( abap_false ).
  ENDMETHOD.

  METHOD make_visible.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    lt_vis = VALUE #( ( docid = iv_doc_id uname = sy-uname ) ).
    go_env->insert_test_data( lt_vis ).
    IF iv_dw = abap_true.
      lt_scope = VALUE #( ( uname = sy-uname doctype = '*' action = 'DW' conflevel = '4' ) ).
      go_env->insert_test_data( lt_scope ).
    ENDIF.
  ENDMETHOD.

  METHOD log_actions.
    SELECT action FROM zdh_access_log WHERE doc_id = @iv_doc_id INTO TABLE @rt.
  ENDMETHOD.

  METHOD unauthorized_no_row_no_read.
    DATA(ls_content) = zcl_dh_q_content=>read_content( iv_doc_id = c_kvkk_doc iv_ver_no = 1 ).
    cl_abap_unit_assert=>assert_false( ls_content-found ).
    cl_abap_unit_assert=>assert_initial( ls_content-content ).
    cl_abap_unit_assert=>assert_equals( act = mo_storage->mv_reads exp = 0 ).
    cl_abap_unit_assert=>assert_initial( log_actions( c_kvkk_doc ) ).
  ENDMETHOD.

  METHOD download_needs_dw.
    " Önizleme RD ile; indirme rolde DW ister (plan M7a Task 7). İzin yoksa saklama yeri okunmaz.
    make_visible( c_plain_doc ).
    DATA(ls_content) = zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 1 iv_download = abap_true ).
    cl_abap_unit_assert=>assert_false( ls_content-found ).
    cl_abap_unit_assert=>assert_equals( act = mo_storage->mv_reads exp = 0 ).
    cl_abap_unit_assert=>assert_true( zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 1 )-found ).
  ENDMETHOD.

  METHOD download_by_share_grant.
    " İç paylaşımla "indirebilir" (D) izni verilen kişi rolde DW olmadan da indirir.
    DATA lt_grant TYPE STANDARD TABLE OF zdh_doc_grant WITH EMPTY KEY.
    make_visible( c_plain_doc ).
    lt_grant = VALUE #( ( doc_id = c_plain_doc uname = sy-uname perm = 'D' valid_to = '99991231' ) ).
    go_env->insert_test_data( lt_grant ).
    cl_abap_unit_assert=>assert_true( zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 1
                                                                       iv_download = abap_true )-found ).
  ENDMETHOD.

  METHOD kvkk_type_logs_prev.
    make_visible( c_kvkk_doc ).
    DATA(ls_content) = zcl_dh_q_content=>read_content( iv_doc_id = c_kvkk_doc iv_ver_no = 1 ).
    cl_abap_unit_assert=>assert_true( ls_content-found ).
    cl_abap_unit_assert=>assert_equals( act = ls_content-content exp = 'CAFE' ).
    cl_abap_unit_assert=>assert_equals( act = ls_content-file_name exp = 'cv.pdf' ).
    cl_abap_unit_assert=>assert_equals( act = log_actions( c_kvkk_doc ) exp = VALUE string_table( ( `PREV` ) ) ).
  ENDMETHOD.

  METHOD kvkk_download_logs_down.
    make_visible( iv_doc_id = c_kvkk_doc iv_dw = abap_true ).
    zcl_dh_q_content=>read_content( iv_doc_id = c_kvkk_doc iv_ver_no = 1 iv_download = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = log_actions( c_kvkk_doc ) exp = VALUE string_table( ( `DOWN` ) ) ).
  ENDMETHOD.

  METHOD non_kvkk_type_logs_nothing.
    make_visible( c_plain_doc ).
    DATA(ls_content) = zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 1 ).
    cl_abap_unit_assert=>assert_true( ls_content-found ).
    cl_abap_unit_assert=>assert_initial( log_actions( c_plain_doc ) ).
  ENDMETHOD.

  METHOD pending_content_read_from_db.
    make_visible( c_pend_doc ).
    DATA(ls_content) = zcl_dh_q_content=>read_content( iv_doc_id = c_pend_doc iv_ver_no = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_content-content exp = 'BEEF' ).
    cl_abap_unit_assert=>assert_equals( act = mo_storage->mv_reads exp = 0 ).
  ENDMETHOD.

  METHOD register_view_logs_view.
    make_visible( c_kvkk_doc ).
    cl_abap_unit_assert=>assert_true( zcl_dh_q_content=>register_view( c_kvkk_doc ) ).
    cl_abap_unit_assert=>assert_equals( act = log_actions( c_kvkk_doc ) exp = VALUE string_table( ( `VIEW` ) ) ).
  ENDMETHOD.

  METHOD register_view_non_kvkk_no_log.
    make_visible( c_plain_doc ).
    cl_abap_unit_assert=>assert_false( zcl_dh_q_content=>register_view( c_plain_doc ) ).
    cl_abap_unit_assert=>assert_initial( log_actions( c_plain_doc ) ).
  ENDMETHOD.

  METHOD denied_read_is_audited.
    " Görünmeyen belgeyi okuma denemesi güvenlik raporu için DENY olarak kaydedilir.
    zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 1 ).
    SELECT action, obj_type FROM zdh_audit WHERE obj_id = @c_plain_doc INTO TABLE @DATA(lt_audit).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_audit ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_audit[ 1 ]-action exp = 'DENY' ).
    cl_abap_unit_assert=>assert_equals( act = lt_audit[ 1 ]-obj_type exp = 'DOC' ).
  ENDMETHOD.

  METHOD allowed_read_not_denied.
    make_visible( c_plain_doc ).
    zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 1 ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @c_plain_doc AND action = 'DENY' INTO @DATA(lv_cnt).
    cl_abap_unit_assert=>assert_equals( act = lv_cnt exp = 0 ).
  ENDMETHOD.
  METHOD add_interim.
    " Nihai akıştaki belge: v1.0 yayımlı, v0.1 (sürüm 2) ara sürüm ve güncel.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    lt_ver = VALUE #( ( doc_id = c_plain_doc ver_no = 2 repo_id = 'CS' mime = 'application/pdf' file_name = 'inv-taslak.pdf'
                        storage_id = 'S3' is_interim = abap_true ) ).
    go_env->insert_test_data( lt_ver ).
    UPDATE zdh_doc SET cur_ver = 2 WHERE doc_id = @c_plain_doc.
    make_visible( c_plain_doc ).
  ENDMETHOD.

  METHOD interim_reader_gets_released.
    " Okuyucu (CH yok) ara sürümü göremez: en son yayımlanmış sürüm verilir.
    add_interim( ).
    DATA(ls_content) = zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 2 ).
    cl_abap_unit_assert=>assert_true( ls_content-found ).
    cl_abap_unit_assert=>assert_equals( act = ls_content-file_name exp = 'inv.pdf' ).
  ENDMETHOD.

  METHOD interim_only_reader_not_found.
    UPDATE zdh_doc_ver SET is_interim = @abap_true WHERE doc_id = @c_pend_doc.
    make_visible( c_pend_doc ).
    cl_abap_unit_assert=>assert_false( zcl_dh_q_content=>read_content( iv_doc_id = c_pend_doc iv_ver_no = 1 )-found ).
  ENDMETHOD.

  METHOD interim_editor_gets_interim.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    add_interim( ).
    SELECT SINGLE org_id, conf_level FROM zdh_doc WHERE doc_id = @c_plain_doc INTO @DATA(ls_doc).
    lt_scope = VALUE #( ( uname = sy-uname orgid = ls_doc-org_id conflevel = '4' doctype = 'INVOICE' action = 'CH' ) ).
    go_env->insert_test_data( lt_scope ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_q_content=>read_content( iv_doc_id = c_plain_doc iv_ver_no = 2 )-file_name
                                        exp = 'inv-taslak.pdf' ).
  ENDMETHOD.
ENDCLASS.
