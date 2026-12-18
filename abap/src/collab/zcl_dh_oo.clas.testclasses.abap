CLASS ltd_secret DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_secret.
    DATA mv_missing TYPE abap_bool.
ENDCLASS.

CLASS ltd_secret IMPLEMENTATION.
  METHOD zif_dh_secret~get.
    IF mv_missing = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '127' ).
    ENDIF.
    rv = cl_abap_codepage=>convert_to( `your-256-bit-secret` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltd_fetch DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_oo_fetch.
    DATA mt_urls TYPE string_table.
    DATA mv_content TYPE xstring VALUE '504B0304AA'.
ENDCLASS.

CLASS ltd_fetch IMPLEMENTATION.
  METHOD zif_dh_oo_fetch~get.
    APPEND iv_url TO mt_urls.
    rv = mv_content.
  ENDMETHOD.

  METHOD zif_dh_oo_fetch~command.
    rv = `{"error":0}`.
  ENDMETHOD.

  METHOD zif_dh_oo_fetch~convert.
    rv = `{"error":-1}`.
  ENDMETHOD.
ENDCLASS.

CLASS ltd_storage DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_storage.
    DATA mt_store TYPE HASHED TABLE OF zdh_content_dev WITH UNIQUE KEY storage_id.
ENDCLASS.

CLASS ltd_storage IMPLEMENTATION.
  METHOD zif_dh_storage~create.
    rv_storage_id = |NEW{ lines( mt_store ) }|.
    INSERT VALUE #( storage_id = rv_storage_id content = iv_content ) INTO TABLE mt_store.
  ENDMETHOD.

  METHOD zif_dh_storage~read.
    rv_content = VALUE #( mt_store[ storage_id = iv_storage_id ]-content OPTIONAL ).
  ENDMETHOD.

  METHOD zif_dh_storage~delete.
    RETURN.
  ENDMETHOD.
ENDCLASS.

"! OnlyOffice oturumu, dosya jetonu ve geri çağırma (plan M4 Ruling 4–6, Review Focus 1–2).
CLASS ltcl_oo DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_org  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_docx TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_pdf  TYPE zdh_uuid VALUE '000000000000000000000000000000D2',
               c_memo TYPE zdh_uuid VALUE '000000000000000000000000000000D3',
               c_now  TYPE timestampl VALUE '20261209100000',
               c_cb   TYPE string VALUE `https://oo.example.com/cache/files/data/output.docx`.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_secret TYPE REF TO ltd_secret.
    DATA mo_fetch TYPE REF TO ltd_fetch.
    DATA mo_storage TYPE REF TO ltd_storage.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS opened
      IMPORTING iv_doc    TYPE zdh_uuid DEFAULT c_docx
      RETURNING VALUE(rs) TYPE zcl_dh_oo=>ty_open
      RAISING   zcx_dh.
    METHODS expect
      IMPORTING iv_doc   TYPE zdh_uuid
                iv_mode  TYPE char1
                iv_msgno TYPE symsgno.
    METHODS callback
      IMPORTING iv_key    TYPE string
                iv_status TYPE i
                iv_url    TYPE string DEFAULT c_cb
                iv_secret TYPE string DEFAULT `your-256-bit-secret`
                iv_header TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(rv) TYPE string.
    METHODS versions RETURNING VALUE(rv) TYPE i.
    METHODS audits RETURNING VALUE(rv) TYPE i.
    METHODS holder RETURNING VALUE(rv) TYPE syuname.
    METHODS session_status IMPORTING iv_key TYPE string RETURNING VALUE(rv) TYPE char1.
    METHODS open_docx_track_config FOR TESTING RAISING zcx_dh.
    METHODS open_pdf_125 FOR TESTING.
    METHODS open_no_url_126 FOR TESTING.
    METHODS open_no_secret_127 FOR TESTING.
    METHODS open_view_needs_rd_only FOR TESTING RAISING zcx_dh.
    METHODS second_editor_shares_key FOR TESTING RAISING zcx_dh.
    METHODS other_without_session_098 FOR TESTING.
    METHODS open_locked_129 FOR TESTING RAISING zcx_dh.
    METHODS file_token_single_use FOR TESTING RAISING zcx_dh.
    METHODS file_token_expired FOR TESTING RAISING zcx_dh.
    METHODS callback_save_releases_lock FOR TESTING RAISING zcx_dh.
    METHODS callback_forcesave_keeps_lock FOR TESTING RAISING zcx_dh.
    METHODS callback_nochange_closes FOR TESTING RAISING zcx_dh.
    METHODS callback_convert_key_rejected FOR TESTING RAISING zcx_dh.
    METHODS callback_error_audited FOR TESTING RAISING zcx_dh.
    METHODS callback_bad_sig_rejected FOR TESTING RAISING zcx_dh.
    METHODS callback_alg_none_rejected FOR TESTING RAISING zcx_dh.
    METHODS callback_foreign_url_rejected FOR TESTING RAISING zcx_dh.
    METHODS callback_body_token_accepted FOR TESTING RAISING zcx_dh.
    METHODS callback_retry_idempotent FOR TESTING RAISING zcx_dh.
    METHODS callback_after_expiry_saves FOR TESTING RAISING zcx_dh.
    METHODS callback_after_final_rejected FOR TESTING RAISING zcx_dh.
    METHODS forcesave_keeps_shared_key FOR TESTING RAISING zcx_dh.
    METHODS view_session_not_editing FOR TESTING RAISING zcx_dh.
    METHODS view_close_keeps_checkout FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_oo IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_OO_SESS' ) ( 'ZDH_CONFIG' ) ( 'ZDH_AUDIT' ) ( 'ZDH_DOC_GRANT' )
      ( 'ZI_DH_USERSCOPE' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZI_DH_WFUSERVH' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_STEP' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    DATA lt_names TYPE STANDARD TABLE OF zi_dh_wfuservh WITH EMPTY KEY.
    go_env->clear_doubles( ).
    mo_secret = NEW #( ).
    mo_fetch = NEW #( ).
    mo_storage = NEW #( ).
    INSERT VALUE #( storage_id = 'S1' content = '504B030401' ) INTO TABLE mo_storage->mt_store.
    zcl_dh_oo=>set_secret_double( mo_secret ).
    zcl_dh_oo=>set_fetch_double( mo_fetch ).
    zcl_dh_storage_factory=>set_test_double( iv_repo_id = 'CS' io_storage = mo_storage ).
    lt_doc = VALUE #( org_id = c_org conf_level = '1' status = 'A' cur_ver = 1
                      ( doc_id = c_docx doctype = 'CONTRACT' title = 'Satış sözleşmesi' )
                      ( doc_id = c_pdf doctype = 'CONTRACT' title = 'Tarama' )
                      ( doc_id = c_memo doctype = 'MEMO' title = 'Not' ) ).
    lt_ver = VALUE #( ver_no = 1 repo_id = 'CS' storage_id = 'S1' ver_label = 'v1.0'
                      ( doc_id = c_docx file_name = 'sozlesme.docx' )
                      ( doc_id = c_pdf file_name = 'tarama.pdf' )
                      ( doc_id = c_memo file_name = 'not.docx' ) ).
    lt_cfg = VALUE #( ( conf_key = 'OO_URL' conf_value = 'https://oo.example.com/' )
                      ( conf_key = 'OO_SAP_URL' conf_value = 'https://sap.example.com/sap/bc/zdh_oo' ) ).
    lt_scope = VALUE #( uname = sy-uname orgid = c_org conflevel = '4'
                        ( doctype = 'CONTRACT' action = 'RD' ) ( doctype = 'CONTRACT' action = 'CH' )
                        ( doctype = 'MEMO' action = 'RD' ) ).
    lt_vis = VALUE #( uname = sy-uname ( docid = c_docx ) ( docid = c_pdf ) ( docid = c_memo ) ).
    lt_names = VALUE #( ( uname = sy-uname name = 'Zeynep Koç' ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_cfg ).
    go_env->insert_test_data( lt_scope ).
    go_env->insert_test_data( lt_vis ).
    go_env->insert_test_data( lt_names ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_oo=>set_secret_double( NEW zcl_dh_secret( ) ).
    zcl_dh_oo=>set_fetch_double( NEW zcl_dh_oo_fetch( ) ).
    zcl_dh_storage_factory=>clear_test_doubles( ).
  ENDMETHOD.

  METHOD opened.
    " Ekrandaki akış: aç (oturum satırı + teslim alma kaydetmede yazılır).
    rs = zcl_dh_oo=>open( iv_doc = iv_doc iv_mode = 'T' iv_user = sy-uname iv_now = c_now ).
    zcl_dh_oo=>persist( rs ).
  ENDMETHOD.

  METHOD expect.
    TRY.
        zcl_dh_oo=>open( iv_doc = iv_doc iv_mode = iv_mode iv_user = sy-uname iv_now = c_now ).
        cl_abap_unit_assert=>fail( |{ iv_msgno } bekleniyordu| ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = iv_msgno ).
    ENDTRY.
  ENDMETHOD.

  METHOD callback.
    DATA(lv_body) = |\{"key":"{ iv_key }","status":{ iv_status },"url":"{ iv_url }","users":["{ sy-uname }"]\}|.
    DATA(lv_key) = cl_abap_codepage=>convert_to( iv_secret ).
    IF iv_header = abap_true.
      rv = zcl_dh_oo=>callback( iv_body = lv_body
                                iv_auth = |Bearer { zcl_dh_jwt=>sign( iv_payload = |\{"payload":{ lv_body }\}| iv_key = lv_key ) }|
                                iv_now  = c_now ).
    ELSE.
      " Gövdedeki "token" alanı: yükü gövdenin kendisidir.
      rv = zcl_dh_oo=>callback(
        iv_body = |{ substring( val = lv_body len = strlen( lv_body ) - 1 ) },"token":"{ zcl_dh_jwt=>sign( iv_payload = lv_body iv_key = lv_key ) }"\}|
        iv_auth = ``
        iv_now  = c_now ).
    ENDIF.
  ENDMETHOD.

  METHOD versions.
    SELECT COUNT(*) FROM zdh_doc_ver WHERE doc_id = @c_docx INTO @rv.
  ENDMETHOD.

  METHOD audits.
    SELECT COUNT(*) FROM zdh_audit WHERE action = 'OO_ERR' INTO @rv.
  ENDMETHOD.

  METHOD holder.
    SELECT SINGLE co_by FROM zdh_doc WHERE doc_id = @c_docx INTO @rv.
  ENDMETHOD.

  METHOD session_status.
    SELECT SINGLE status FROM zdh_oo_sess WHERE doc_key = @iv_key INTO @rv.
  ENDMETHOD.

  METHOD open_docx_track_config.
    DATA(ls_open) = zcl_dh_oo=>open( iv_doc = c_docx iv_mode = 'T' iv_user = sy-uname iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-api_url exp = `https://oo.example.com/web-apps/apps/api/documents/api.js` ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-session-doc_key exp = |{ c_docx }-1-*| ).
    cl_abap_unit_assert=>assert_equals( act = strlen( ls_open-session-doc_key ) exp = 45 ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-session-edit_mode exp = 'T' ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-session-status exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-session-expires_at exp = '20261209180000' ).
    cl_abap_unit_assert=>assert_true( ls_open-check_out ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"documentType":"word"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"fileType":"docx"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"mode":"edit"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"edit":true*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"review":true*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"trackChanges":true*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"callbackUrl":"https://sap.example.com/sap/bc/zdh_oo/callback"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = |*"url":"https://sap.example.com/sap/bc/zdh_oo/file?token={ ls_open-file_token }"*| ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"name":"Zeynep Koç"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"title":"Satış sözleşmesi"*' ).
    " Jeton yapılandırmanın kendisini imzalar (jeton alanı hariç).
    FIND PCRE `"token":"([^"]+)"` IN ls_open-config SUBMATCHES DATA(lv_jwt).
    DATA(lv_payload) = zcl_dh_jwt=>verify( iv_token = lv_jwt iv_key = cl_abap_codepage=>convert_to( `your-256-bit-secret` )
                                           iv_now = c_now ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_payload exp = |*"key":"{ ls_open-session-doc_key }"*| ).
    cl_abap_unit_assert=>assert_false( xsdbool( contains( val = lv_payload sub = `"token"` ) ) ).
    " Jetonun kendisi saklanmaz, yalnız özeti.
    cl_abap_unit_assert=>assert_equals( act = ls_open-session-token_hash
                                        exp = zcl_dh_oo=>token_hash( ls_open-file_token ) ).
  ENDMETHOD.

  METHOD open_pdf_125.
    expect( iv_doc = c_pdf iv_mode = 'T' iv_msgno = '125' ).
  ENDMETHOD.

  METHOD open_no_url_126.
    DELETE FROM zdh_config WHERE conf_key = 'OO_URL'.
    expect( iv_doc = c_docx iv_mode = 'T' iv_msgno = '126' ).
  ENDMETHOD.

  METHOD open_no_secret_127.
    mo_secret->mv_missing = abap_true.
    expect( iv_doc = c_docx iv_mode = 'T' iv_msgno = '127' ).
  ENDMETHOD.

  METHOD open_view_needs_rd_only.
    DATA(ls_open) = zcl_dh_oo=>open( iv_doc = c_memo iv_mode = 'V' iv_user = sy-uname iv_now = c_now ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"mode":"view"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"edit":false*' ).
    cl_abap_unit_assert=>assert_false( ls_open-check_out ).
    expect( iv_doc = c_memo iv_mode = 'T' iv_msgno = '040' ).
    expect( iv_doc = c_memo iv_mode = 'S' iv_msgno = '040' ).
  ENDMETHOD.

  METHOD second_editor_shares_key.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000B1' doc_id = c_docx ver_no = 1
                         doc_key = |{ c_docx }-1-a1b2c3d4e5| uname = 'MURAT' edit_mode = 'T' status = 'O'
                         expires_at = '20261209170000' ) ).
    go_env->insert_test_data( lt_sess ).
    UPDATE zdh_doc SET co_by = 'MURAT' WHERE doc_id = @c_docx.
    DATA(ls_open) = zcl_dh_oo=>open( iv_doc = c_docx iv_mode = 'T' iv_user = sy-uname iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-session-doc_key exp = |{ c_docx }-1-a1b2c3d4e5| ).
    cl_abap_unit_assert=>assert_false( ls_open-check_out ).
    " Önerili kip de ortak oturuma katılır.
    ls_open = zcl_dh_oo=>open( iv_doc = c_docx iv_mode = 'S' iv_user = sy-uname iv_now = c_now ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"edit":false*' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"review":true*' ).
  ENDMETHOD.

  METHOD other_without_session_098.
    UPDATE zdh_doc SET co_by = 'OTHER' WHERE doc_id = @c_docx.
    expect( iv_doc = c_docx iv_mode = 'T' iv_msgno = '098' ).
  ENDMETHOD.

  METHOD open_locked_129.
    UPDATE zdh_doc SET final_lock = @abap_true WHERE doc_id = @c_docx.
    expect( iv_doc = c_docx iv_mode = 'T' iv_msgno = '129' ).
    DATA(ls_open) = zcl_dh_oo=>open( iv_doc = c_docx iv_mode = 'V' iv_user = sy-uname iv_now = c_now ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_open-config exp = '*"mode":"view"*' ).
  ENDMETHOD.

  METHOD file_token_single_use.
    DATA(ls_open) = opened( ).
    cl_abap_unit_assert=>assert_equals( act = holder( ) exp = sy-uname ).
    DATA(ls_file) = zcl_dh_oo=>file( iv_token = ls_open-file_token iv_now = c_now ).
    cl_abap_unit_assert=>assert_true( ls_file-found ).
    cl_abap_unit_assert=>assert_equals( act = ls_file-content exp = CONV xstring( '504B030401' ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_file-file_name exp = `sozlesme.docx` ).
    ls_file = zcl_dh_oo=>file( iv_token = ls_open-file_token iv_now = c_now ).
    cl_abap_unit_assert=>assert_false( ls_file-found ).
    cl_abap_unit_assert=>assert_true( ls_file-gone ).
    cl_abap_unit_assert=>assert_initial( ls_file-content ).
    ls_file = zcl_dh_oo=>file( iv_token = `bilinmeyen` iv_now = c_now ).
    cl_abap_unit_assert=>assert_false( ls_file-found ).
    cl_abap_unit_assert=>assert_false( ls_file-gone ).
  ENDMETHOD.

  METHOD file_token_expired.
    DATA(ls_open) = opened( ).
    DATA(ls_file) = zcl_dh_oo=>file( iv_token = ls_open-file_token iv_now = '20261209180001' ).
    cl_abap_unit_assert=>assert_false( ls_file-found ).
    cl_abap_unit_assert=>assert_true( ls_file-gone ).
  ENDMETHOD.

  METHOD callback_save_releases_lock.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 ) exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = mo_fetch->mt_urls exp = VALUE string_table( ( c_cb ) ) ).
    SELECT SINGLE ver_label, uploaded_by, file_name FROM zdh_doc_ver WHERE doc_id = @c_docx AND ver_no = 2 INTO @DATA(ls_ver).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-ver_label exp = 'v2.0' ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-uploaded_by exp = sy-uname ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-file_name exp = 'sozlesme.docx' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>content( iv_doc = c_docx iv_ver = 2 ) exp = mo_fetch->mv_content ).
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @c_docx INTO @DATA(lv_cur).
    cl_abap_unit_assert=>assert_equals( act = lv_cur exp = 2 ).
    cl_abap_unit_assert=>assert_initial( holder( ) ).
    cl_abap_unit_assert=>assert_equals( act = session_status( lv_key ) exp = 'S' ).
  ENDMETHOD.

  METHOD callback_forcesave_keeps_lock.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 6 ) exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = holder( ) exp = sy-uname ).
    cl_abap_unit_assert=>assert_equals( act = session_status( lv_key ) exp = 'O' ).
  ENDMETHOD.

  METHOD callback_nochange_closes.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 4 ) exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
    cl_abap_unit_assert=>assert_initial( holder( ) ).
    cl_abap_unit_assert=>assert_equals( act = session_status( lv_key ) exp = 'C' ).
    cl_abap_unit_assert=>assert_initial( mo_fetch->mt_urls ).
  ENDMETHOD.

  METHOD callback_convert_key_rejected.
    " Nihai sürüm dönüştürmesinin oturumu (C) geri çağırmayla sürüm yazdıramaz.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000E9' doc_id = c_docx ver_no = 1 doc_key = 'conv-key'
                         uname = sy-uname edit_mode = 'C' status = 'O' expires_at = '20261209100000' ) ).
    go_env->insert_test_data( lt_sess ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = `conv-key` iv_status = 2 ) exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
    cl_abap_unit_assert=>assert_initial( mo_fetch->mt_urls ).
  ENDMETHOD.

  METHOD callback_error_audited.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 3 ) exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = holder( ) exp = sy-uname ).
    cl_abap_unit_assert=>assert_equals( act = session_status( lv_key ) exp = 'X' ).
    cl_abap_unit_assert=>assert_equals( act = audits( ) exp = 1 ).
  ENDMETHOD.

  METHOD callback_bad_sig_rejected.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 iv_secret = `sahte-anahtar` )
                                        exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
    cl_abap_unit_assert=>assert_initial( mo_fetch->mt_urls ).
    cl_abap_unit_assert=>assert_equals( act = session_status( lv_key ) exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = audits( ) exp = 1 ).
  ENDMETHOD.

  METHOD callback_alg_none_rejected.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    DATA(lv_body) = |\{"key":"{ lv_key }","status":2,"url":"{ c_cb }"\}|.
    DATA(lv_token) = |eyJhbGciOiJub25lIiwidHlwIjoiSldUIn0.{ zcl_dh_jwt=>b64url_encode(
                        cl_abap_codepage=>convert_to( |\{"payload":{ lv_body }\}| ) ) }.|.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_oo=>callback( iv_body = lv_body iv_auth = |Bearer { lv_token }| iv_now = c_now )
                                        exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = audits( ) exp = 1 ).
    " İmzasız gövde de kabul edilmez.
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_oo=>callback( iv_body = lv_body iv_auth = `` iv_now = c_now )
                                        exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
  ENDMETHOD.

  METHOD callback_foreign_url_rejected.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 iv_url = `https://evil.example.net/output.docx` )
                                        exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 iv_url = `http://oo.example.com/output.docx` )
                                        exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 iv_url = `https://oo.example.com.evil.net/x` )
                                        exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_initial( mo_fetch->mt_urls ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = audits( ) exp = 3 ).
  ENDMETHOD.

  METHOD callback_body_token_accepted.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 iv_header = abap_false ) exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 2 ).
  ENDMETHOD.
  METHOD callback_retry_idempotent.
    " Document Server yanıtı kaybolunca durum 2'yi yineler: ikinci kez sürüm yazılmaz.
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    callback( iv_key = lv_key iv_status = 2 ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 ) exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 2 ).
  ENDMETHOD.

  METHOD callback_after_expiry_saves.
    " Sekme oturum süresinden uzun açık kaldı: açık oturumun kaydı yine yazılır (değişiklik kaybolmaz).
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    UPDATE zdh_oo_sess SET expires_at = '20261209090000' WHERE doc_key = @lv_key.
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 ) exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 2 ).
  ENDMETHOD.

  METHOD callback_after_final_rejected.
    " Açık kalmış sekme nihai sürümden sonra kaydedemez (129 → error 1, denetimde).
    DATA(lv_key) = CONV string( opened( )-session-doc_key ).
    UPDATE zdh_doc SET final_lock = @abap_true WHERE doc_id = @c_docx.
    DATA(lv_audits) = audits( ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = lv_key iv_status = 2 ) exp = `{"error":1}` ).
    cl_abap_unit_assert=>assert_equals( act = versions( ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = audits( ) exp = lv_audits + 1 ).
  ENDMETHOD.

  METHOD forcesave_keeps_shared_key.
    " Ara kayıttan (durum 6) sonra güncel sürüm ilerler; ortak düzenleme anahtarı yine paylaşılır.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000B2' doc_id = c_docx ver_no = 1
                         doc_key = |{ c_docx }-1-f0f0f0f0f0| uname = 'MURAT' edit_mode = 'T' status = 'O'
                         expires_at = '20261209170000' ) ).
    lt_ver = VALUE #( ( doc_id = c_docx ver_no = 2 repo_id = 'CS' storage_id = 'S1' ver_label = 'v1.1'
                        file_name = 'sozlesme.docx' ) ).
    go_env->insert_test_data( lt_sess ).
    go_env->insert_test_data( lt_ver ).
    UPDATE zdh_doc SET co_by = 'MURAT', cur_ver = 2 WHERE doc_id = @c_docx.
    DATA(ls_open) = zcl_dh_oo=>open( iv_doc = c_docx iv_mode = 'T' iv_user = sy-uname iv_now = c_now ).
    cl_abap_unit_assert=>assert_equals( act = ls_open-session-doc_key exp = |{ c_docx }-1-f0f0f0f0f0| ).
    cl_abap_unit_assert=>assert_false( ls_open-check_out ).
  ENDMETHOD.

  METHOD view_session_not_editing.
    " Yalnız görüntüleme oturumu düzenleme sayılmaz: 128'i tetiklemez, teslim alınmış belgeye anahtar vermez.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000B3' doc_id = c_docx ver_no = 1
                         doc_key = |{ c_docx }-1-0a0a0a0a0a| uname = 'OTHER' edit_mode = 'V' status = 'O'
                         expires_at = '20261209170000' ) ).
    go_env->insert_test_data( lt_sess ).
    cl_abap_unit_assert=>assert_false( zcl_dh_version=>is_editing( iv_doc = c_docx iv_now = c_now ) ).
    UPDATE zdh_doc SET co_by = 'OTHER' WHERE doc_id = @c_docx.
    expect( iv_doc = c_docx iv_mode = 'T' iv_msgno = '098' ).
  ENDMETHOD.

  METHOD view_close_keeps_checkout.
    " Görüntüleme oturumunun kapanması (durum 4) masaüstü teslim almasını bırakmaz; kendi anahtarıyla açılır.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000B4' doc_id = c_docx ver_no = 1
                         doc_key = |{ c_docx }-1-0b0b0b0b0b| uname = 'MURAT' edit_mode = 'T' status = 'O'
                         expires_at = '20261209170000' ) ).
    go_env->insert_test_data( lt_sess ).
    DATA(ls_open) = zcl_dh_oo=>open( iv_doc = c_docx iv_mode = 'V' iv_user = sy-uname iv_now = c_now ).
    cl_abap_unit_assert=>assert_differs( act = ls_open-session-doc_key exp = |{ c_docx }-1-0b0b0b0b0b| ).
    zcl_dh_oo=>persist( ls_open ).
    UPDATE zdh_doc SET co_by = @sy-uname WHERE doc_id = @c_docx.
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = CONV #( ls_open-session-doc_key ) iv_status = 4 )
                                        exp = `{"error":0}` ).
    cl_abap_unit_assert=>assert_equals( act = holder( ) exp = sy-uname ).
    cl_abap_unit_assert=>assert_equals( act = callback( iv_key = CONV #( ls_open-session-doc_key ) iv_status = 2 )
                                        exp = `{"error":1}` ).
  ENDMETHOD.
ENDCLASS.
