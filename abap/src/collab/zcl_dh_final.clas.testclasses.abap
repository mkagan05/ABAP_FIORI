CLASS ltd_secret DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_secret.
ENDCLASS.

CLASS ltd_secret IMPLEMENTATION.
  METHOD zif_dh_secret~get.
    rv = cl_abap_codepage=>convert_to( `your-256-bit-secret` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltd_fetch DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_oo_fetch.
    DATA mt_urls TYPE string_table.
    DATA mv_convert_body TYPE string.
ENDCLASS.

CLASS ltd_fetch IMPLEMENTATION.
  METHOD zif_dh_oo_fetch~get.
    APPEND iv_url TO mt_urls.
    rv = '255044462D312E37'.
  ENDMETHOD.

  METHOD zif_dh_oo_fetch~command.
    rv = `{"error":0}`.
  ENDMETHOD.

  METHOD zif_dh_oo_fetch~convert.
    mv_convert_body = iv_body.
    rv = `{"endConvert":true,"fileType":"pdf","fileUrl":"https://oo.example.com/cache/files/k/output.pdf?md5=x",` &&
         `"percent":100}`.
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

"! Nihai sürüm işi (plan M4 Ruling 10): istek, dönüştürme ya da kopya, kilit, akışın sürmesi.
CLASS ltcl_final DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_inst TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_org  TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_now  TYPE timestampl VALUE '20261209080000'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_fetch TYPE REF TO ltd_fetch.
    DATA mv_docx TYPE xstring.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS with_onlyoffice.
    METHODS final_waits_then_resume_ends FOR TESTING RAISING zcx_dh.
    METHODS final_without_oo_copies_audits FOR TESTING RAISING zcx_dh.
    METHODS locked_after_final_129 FOR TESTING RAISING zcx_dh.
    METHODS editing_waits_next_run FOR TESTING RAISING zcx_dh.
    METHODS test_mode_writes_nothing FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_final IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_INDEX' ) ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_FINAL_REQ' )
      ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' )
      ( 'ZDH_OO_SESS' ) ( 'ZDH_CONFIG' ) ( 'ZDH_AUDIT' ) ( 'ZDH_DOC_GRANT' ) ( 'ZDH_QDOC' ) ( 'ZDH_QCR' )
      ( 'ZI_DH_USERSCOPE' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZI_DH_WFUSERVH' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_req TYPE STANDARD TABLE OF zdh_final_req WITH EMPTY KEY.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    go_env->clear_doubles( ).
    mo_fetch = NEW #( ).
    zcl_dh_oo=>set_secret_double( NEW ltd_secret( ) ).
    zcl_dh_oo=>set_fetch_double( mo_fetch ).
    zcl_dh_oo=>set_inline_for_test( abap_true ).
    zcl_dh_storage_factory=>set_test_double( iv_repo_id = 'CS' io_storage = NEW ltd_storage( ) ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = c_now ).
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->add( name    = `word/document.xml`
                 content = cl_abap_codepage=>convert_to(
                   `<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>` &&
                   `<w:p><w:r><w:t>Taraflar gizliliğe uyar.</w:t></w:r></w:p></w:body></w:document>` ) ).
    mv_docx = lo_zip->save( ).
    lt_doc = VALUE #( ( doc_id = c_doc doctype = 'ZLG_CTR' title = 'Ana sözleşme' org_id = c_org conf_level = '1'
                        status = 'A' cur_ver = 3 ) ).
    lt_ver = VALUE #( doc_id = c_doc repo_id = 'CS' file_name = 'sozlesme.docx' is_interim = abap_true
                      ( ver_no = 1 ver_label = 'v0.1' content = mv_docx )
                      ( ver_no = 2 ver_label = 'v0.2' content = mv_docx )
                      ( ver_no = 3 ver_label = 'v0.3' content = mv_docx ) ).
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json(
      `{"steps":[{"id":"s5","kind":"task","assign":"user","user":"MGR2","decisions":"A"},` &&
      `{"id":"s7","kind":"final","name":"Nihai sürüm"},{"id":"s8","kind":"end"}],` &&
      `"edges":[{"src":"s5","tgt":"s7"},{"src":"s7","tgt":"s8"}]}` ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = 'WF02'.
      <ls_step>-ver = 2.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = 'WF02'.
      <ls_edge>-ver = 2.
    ENDLOOP.
    lt_wf = VALUE #( ( flow_id = 'WF02' ver = 2 status = 'P' doctypes = 'ZLG_CTR' owner = 'FLOWOWNER' ) ).
    lt_inst = VALUE #( ( inst_id = c_inst flow_id = 'WF02' ver = 2 doc_id = c_doc status = 'R' round = 1 ) ).
    lt_req = VALUE #( ( inst_id = c_inst doc_id = c_doc step_id = 's7' req_at = c_now status = 'W' ) ).
    lt_scope = VALUE #( uname = sy-uname orgid = c_org conflevel = '4'
                        ( doctype = 'ZLG_CTR' action = 'RD' ) ( doctype = 'ZLG_CTR' action = 'CH' ) ).
    lt_vis = VALUE #( ( uname = sy-uname docid = c_doc ) ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_req ).
    go_env->insert_test_data( lt_scope ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD teardown.
    zcl_dh_oo=>set_secret_double( NEW zcl_dh_secret( ) ).
    zcl_dh_oo=>set_fetch_double( NEW zcl_dh_oo_fetch( ) ).
    zcl_dh_oo=>set_inline_for_test( abap_false ).
    zcl_dh_storage_factory=>clear_test_doubles( ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = 0 ).
  ENDMETHOD.

  METHOD with_onlyoffice.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_cfg = VALUE #( ( conf_key = 'OO_URL' conf_value = 'https://oo.example.com/' )
                      ( conf_key = 'OO_SAP_URL' conf_value = 'https://sap.example.com/sap/bc/zdh_oo' ) ).
    go_env->insert_test_data( lt_cfg ).
  ENDMETHOD.

  METHOD final_waits_then_resume_ends.
    with_onlyoffice( ).
    DATA(lt_res) = zcl_dh_final=>run( c_now ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_res ) exp = 1 ).
    DATA(ls_res) = lt_res[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = ls_res-status exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = ls_res-ver_no exp = 4 ).
    SELECT SINGLE status FROM zdh_wf_inst WHERE inst_id = @c_inst INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'C' msg = 'iş sonrası örnek tamamlanır' ).
    SELECT SINGLE * FROM zdh_doc_ver WHERE doc_id = @c_doc AND ver_no = 4 INTO @DATA(ls_ver).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-ver_label exp = 'v1.0' ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-is_locked exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-is_interim exp = abap_false ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-file_name exp = 'sozlesme.pdf' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>content( iv_doc = c_doc iv_ver = 4 )
                                        exp = CONV xstring( '255044462D312E37' ) ).
    SELECT SINGLE final_lock, cur_ver FROM zdh_doc WHERE doc_id = @c_doc INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-final_lock exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-cur_ver exp = 4 ).
    SELECT SINGLE status FROM zdh_final_req WHERE inst_id = @c_inst INTO @DATA(lv_req).
    cl_abap_unit_assert=>assert_equals( act = lv_req exp = 'D' ).
    " Dönüştürme isteği: PDF/A, imzalı; çıktı yalnız OO_URL sunucusundan indirilir.
    cl_abap_unit_assert=>assert_char_cp( act = mo_fetch->mv_convert_body exp = '*"outputtype":"pdf"*' ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_fetch->mv_convert_body exp = '*"pdfa":true*' ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_fetch->mv_convert_body exp = '*"token":"eyJ*' ).
    cl_abap_unit_assert=>assert_table_contains( line  = `https://oo.example.com/cache/files/k/output.pdf?md5=x`
                                                table = mo_fetch->mt_urls ).
    " Dönüştürme oturumu kapanır; belge düzenleniyor sayılmaz.
    cl_abap_unit_assert=>assert_false( zcl_dh_version=>is_editing( iv_doc = c_doc iv_now = c_now ) ).
  ENDMETHOD.

  METHOD final_without_oo_copies_audits.
    DATA(lt_res) = zcl_dh_final=>run( c_now ).
    cl_abap_unit_assert=>assert_equals( act = lt_res[ 1 ]-status exp = 'D' ).
    SELECT SINGLE * FROM zdh_doc_ver WHERE doc_id = @c_doc AND ver_no = 4 INTO @DATA(ls_ver).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-ver_label exp = 'v1.0' ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-is_locked exp = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-file_name exp = 'sozlesme.docx' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_version=>content( iv_doc = c_doc iv_ver = 4 ) exp = mv_docx ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @c_doc AND action = 'FINAL_NOCONV' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
    SELECT SINGLE status FROM zdh_wf_inst WHERE inst_id = @c_inst INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'C' ).
    cl_abap_unit_assert=>assert_initial( mo_fetch->mv_convert_body ).
  ENDMETHOD.

  METHOD locked_after_final_129.
    zcl_dh_final=>run( c_now ).
    TRY.
        zcl_dh_oo=>open( iv_doc = c_doc iv_mode = 'T' iv_user = sy-uname iv_now = c_now ).
        cl_abap_unit_assert=>fail( 'nihai sürümden sonra düzenleme açılmamalı' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '129' ).
    ENDTRY.
  ENDMETHOD.

  METHOD editing_waits_next_run.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000E1' doc_id = c_doc ver_no = 3 uname = 'U08'
                         edit_mode = 'T' status = 'O' expires_at = '20261209100000' ) ).
    go_env->insert_test_data( lt_sess ).
    DATA(lt_res) = zcl_dh_final=>run( c_now ).
    cl_abap_unit_assert=>assert_equals( act = lt_res[ 1 ]-status exp = 'W' ).
    SELECT SINGLE status FROM zdh_final_req WHERE inst_id = @c_inst INTO @DATA(lv_req).
    cl_abap_unit_assert=>assert_equals( act = lv_req exp = 'W' ).
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @c_doc INTO @DATA(lv_cur).
    cl_abap_unit_assert=>assert_equals( act = lv_cur exp = 3 ).
  ENDMETHOD.

  METHOD test_mode_writes_nothing.
    DATA(lt_res) = zcl_dh_final=>run( iv_now = c_now iv_test = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_res ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_res[ 1 ]-status exp = 'W' ).
    SELECT SINGLE cur_ver, final_lock FROM zdh_doc WHERE doc_id = @c_doc INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-cur_ver exp = 3 ).
    cl_abap_unit_assert=>assert_false( ls_doc-final_lock ).
  ENDMETHOD.
ENDCLASS.
