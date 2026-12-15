CLASS ltd_storage DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_storage.
    DATA mv_creates TYPE i.
    DATA mt_store TYPE HASHED TABLE OF zdh_content_dev WITH UNIQUE KEY storage_id.
    DATA mt_deleted TYPE string_table.
    DATA mv_fail_delete TYPE abap_bool.
ENDCLASS.

CLASS ltd_storage IMPLEMENTATION.
  METHOD zif_dh_storage~create.
    mv_creates = mv_creates + 1.
    rv_storage_id = |TEST{ mv_creates }|.
    INSERT VALUE #( storage_id = rv_storage_id content = iv_content ) INTO TABLE mt_store.
  ENDMETHOD.

  METHOD zif_dh_storage~read.
    rv_content = VALUE #( mt_store[ storage_id = iv_storage_id ]-content OPTIONAL ).
  ENDMETHOD.

  METHOD zif_dh_storage~delete.
    IF mv_fail_delete = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '021' ).
    ENDIF.
    APPEND CONV string( iv_storage_id ) TO mt_deleted.
  ENDMETHOD.
ENDCLASS.

CLASS ltd_secret DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_secret.
ENDCLASS.

CLASS ltd_secret IMPLEMENTATION.
  METHOD zif_dh_secret~get.
    rv = cl_abap_codepage=>convert_to( `your-256-bit-secret` ).
  ENDMETHOD.
ENDCLASS.

CLASS ltd_wf_notify DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_notify.
ENDCLASS.

CLASS ltd_wf_notify IMPLEMENTATION.
  METHOD zif_dh_wf_notify~task_opened.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_overdue.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~task_reminder.
    RETURN.
  ENDMETHOD.

  METHOD zif_dh_wf_notify~step_mail.
    RETURN.
  ENDMETHOD.
ENDCLASS.

"! Belge iş nesnesi: EML ile oluştur/eylem + COMMIT; tablolar ve yetki CDS'leri OSQL dublörü.
CLASS ltcl_document DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_result,
             ok     TYPE abap_bool,
             doc_id TYPE zdh_uuid,
             msgnos TYPE string_table,
           END OF ty_result.
    CONSTANTS: c_org     TYPE zdh_uuid VALUE '000000000000000000000000000000A1',
               c_folder  TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_old_doc TYPE zdh_uuid VALUE '000000000000000000000000000000D0',
               c_cab_role TYPE zdh_uuid VALUE '000000000000000000000000000000E1',
               c_hash    TYPE zdh_sha256 VALUE 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    DATA mo_storage TYPE REF TO ltd_storage.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    "! iv_cab_bits: kişinin c_folder kabinetindeki V/C/U/A/X bitleri (M7d Ruling 7).
    METHODS given_scope IMPORTING iv_with_upload TYPE abap_bool DEFAULT abap_true
                                  iv_cab_bits    TYPE i DEFAULT 31.
    METHODS create_doc
      IMPORTING iv_doctype TYPE zdh_doctype DEFAULT 'INVOICE'
                iv_vendor  TYPE string DEFAULT `V1`
                iv_content TYPE xstring DEFAULT 'CAFE'
                iv_reason  TYPE string OPTIONAL
                iv_mime    TYPE string DEFAULT `application/pdf`
                iv_ver_no  TYPE i DEFAULT 1
                iv_file    TYPE string DEFAULT `a.pdf`
                iv_status  TYPE zdh_doc_status OPTIONAL
      RETURNING VALUE(rs)  TYPE ty_result.
    METHODS run_action
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_action TYPE string
      RETURNING VALUE(rs) TYPE ty_result.
    METHODS doc_count RETURNING VALUE(rv) TYPE i.
    METHODS create_with_index_folder_ok FOR TESTING.
    "! Derin oluşturma yerine tek eylem (7.57): belge, ilk sürüm, indeks, klasör ve nesne bağı.
    METHODS create_with_file_creates_all FOR TESTING.
    METHODS create_with_file_needs_up_040 FOR TESTING.
    "! M7d: taslak, arşivle, durum denetimi, kabinette belge ekleme izni.
    METHODS create_draft_no_autostart FOR TESTING.
    METHODS archive_starts_flow FOR TESTING.
    METHODS archive_active_fails_171 FOR TESTING.
    METHODS status_x_rejected FOR TESTING.
    METHODS folder_link_needs_u FOR TESTING.
    METHODS missing_required_index_010 FOR TESTING.
    METHODS duplicate_without_reason_033 FOR TESTING.
    METHODS duplicate_with_reason_saved FOR TESTING.
    METHODS repo_missing_020_nothing_saved FOR TESTING.
    METHODS new_version_increments_cur_ver FOR TESTING.
    METHODS trash_then_restore FOR TESTING.
    METHODS restore_active_doc_fails_050 FOR TESTING.
    METHODS restore_keeps_draft FOR TESTING.
    METHODS restore_after_half_purge_176 FOR TESTING.
    METHODS no_up_permission_fails_040 FOR TESTING.
    METHODS client_mime_is_ignored FOR TESTING.
    METHODS org_and_conf_fixed_on_update FOR TESTING.
    METHODS version_by_assoc_unauthorized FOR TESTING.
    METHODS wrong_first_ver_no_fails_034 FOR TESTING.
    METHODS dup_reason_and_title_audited FOR TESTING.
    METHODS auto_start_on_upload FOR TESTING.
    METHODS auto_start_error_keeps_doc FOR TESTING.
    METHODS given_auto_flow IMPORTING iv_published TYPE abap_bool.
    " Teslim al / teslim et (plan M3 Task 2)
    METHODS checked_out_by_other IMPORTING iv_doc_id TYPE zdh_uuid.
    METHODS check_out_sets_holder_audited FOR TESTING.
    METHODS other_user_upload_blocked FOR TESTING.
    METHODS other_user_index_blocked FOR TESTING.
    "! M7a: alan kuralı (R/M/H) olan alan silinip yeniden yaratılarak değiştirilemez.
    METHODS given_field_rule IMPORTING iv_rule TYPE char1.
    METHODS field_rule_blocks_index_delete FOR TESTING.
    METHODS field_rule_blocks_index_create FOR TESTING.
    METHODS other_user_trash_blocked FOR TESTING.
    METHODS holder_upload_releases FOR TESTING.
    METHODS check_in_releases FOR TESTING.
    METHODS admin_force_check_in_audited FOR TESTING.
    " Sürüm etiketi ve nihai kilit (plan M4 Ruling 7).
    METHODS versions_get_major_labels FOR TESTING.
    METHODS locked_upload_129 FOR TESTING.
    METHODS locked_index_129 FOR TESTING.
    METHODS locked_trash_has_no_129 FOR TESTING.
    " DOCX değişiklik kararı (plan M4 Ruling 8).
    METHODS tracked_docx RETURNING VALUE(rv) TYPE xstring.
    METHODS decide
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_ids    TYPE string DEFAULT ``
                iv_ver    TYPE i DEFAULT 0
      RETURNING VALUE(rs) TYPE ty_result.
    METHODS decide_writes_interim_version FOR TESTING.
    METHODS decide_stale_version_133 FOR TESTING.
    METHODS decide_while_editing_128 FOR TESTING.
    METHODS decide_xlsx_134 FOR TESTING.
    METHODS decide_unknown_id_133 FOR TESTING.
    " OnlyOffice ve işaretli PDF eylemleri (plan M4 Ruling 2, 4, 5).
    METHODS given_onlyoffice.
    METHODS visible IMPORTING iv_doc_id TYPE zdh_uuid.
    METHODS edit_online
      IMPORTING iv_doc_id TYPE zdh_uuid
                iv_mode   TYPE char1 DEFAULT 'T'
      EXPORTING es_config TYPE za_dh_ooconfig
      RETURNING VALUE(rs) TYPE ty_result.
    METHODS edit_online_checks_out FOR TESTING.
    METHODS edit_online_pdf_125 FOR TESTING.
    METHODS view_does_not_check_out FOR TESTING.
    METHODS marked_pdf_logged FOR TESTING.
    METHODS purge_admin_deletes FOR TESTING.
    METHODS purge_non_admin_040 FOR TESTING.
    METHODS purge_active_157 FOR TESTING.
    METHODS purge_storage_error_keeps_doc FOR TESTING.
    METHODS request_purge_notifies FOR TESTING.
    METHODS purge_removes_links FOR TESTING.
    METHODS purge_linked_registry_158 FOR TESTING.
    METHODS purge_running_flow_158 FOR TESTING.
ENDCLASS.

CLASS ltcl_document IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #(
      ( 'ZDH_DOC' ) ( 'ZDH_DOC_VER' ) ( 'ZDH_INDEX' ) ( 'ZDH_FOLDER_DOC' ) ( 'ZDH_DOC_OBJ' )
      ( 'ZDH_DTYPE' ) ( 'ZDH_DTFLD' ) ( 'ZDH_VLISTV' ) ( 'ZDH_DUPKEY' ) ( 'ZDH_REPO' ) ( 'ZDH_CONFIG' )
      ( 'ZDH_FOLDER' ) ( 'ZDH_AUDIT' ) ( 'T000' ) ( 'ZI_DH_USERSCOPE' ) ( 'ZI_DH_DOCVISIBLE' ) ( 'ZDH_DOC_GRANT' ) ( 'ZDH_NOTIF' )
      ( 'ZDH_WF' ) ( 'ZDH_WF_STEP' ) ( 'ZDH_WF_EDGE' ) ( 'ZDH_WF_INST' ) ( 'ZDH_WF_TASK' ) ( 'ZDH_WF_LOG' )
      ( 'ZDH_ORG' ) ( 'ZDH_ORG_FLAT' ) ( 'ZDH_USER_ROLE' ) ( 'ZDH_FLD_RULE' ) ( 'ZDH_SUBST' ) ( 'ZDH_OO_SESS' ) ( 'ZDH_ACCESS_LOG' ) ( 'ZI_DH_WFUSERVH' )
      ( 'ZDH_USER' ) ( 'ZDH_COMMENT' ) ( 'ZDH_TAG' ) ( 'ZDH_FAV' )
      ( 'ZDH_SHARE' ) ( 'ZDH_DOC_REL' ) ( 'ZDH_MARKUP' ) ( 'ZDH_FOLLOW' ) ( 'ZDH_FINAL_REQ' )
      ( 'ZDH_REG_DOC' ) ( 'ZDH_QDOC' )
      ( 'ZDH_ROLE' ) ( 'ZDH_ROLE_APP' ) ( 'ZI_DH_ROLECOVER' ) ( 'ZDH_FOLDER_ACL' ) ( 'ZDH_FOLDER_EFF' ) ( 'ZDH_FOLDERT' )
      ( 'ZI_DH_FOLDERTEXT' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_repo TYPE STANDARD TABLE OF zdh_repo WITH EMPTY KEY.
    DATA lt_dtype TYPE STANDARD TABLE OF zdh_dtype WITH EMPTY KEY.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    DATA lt_folder TYPE STANDARD TABLE OF zdh_folder WITH EMPTY KEY.
    DATA lt_doc TYPE STANDARD TABLE OF zdh_doc WITH EMPTY KEY.
    DATA lt_ver TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.

    go_env->clear_doubles( ).
    mo_storage = NEW #( ).
    zcl_dh_storage_factory=>set_test_double( iv_repo_id = 'CS' io_storage = mo_storage ).

    lt_repo = VALUE #( ( repo_id = 'CS' storage_kind = 'CS' active = abap_true ) ).
    lt_dtype = VALUE #( ( doctype = 'INVOICE' repo_id = 'CS' conf_default = '1' version_mode = 'M' active = abap_true )
                        ( doctype = 'NOREPO' repo_id = 'XX' active = abap_true ) ).
    lt_fld = VALUE #( ( doctype = 'INVOICE' fieldname = 'VENDOR' ftype = 'C' flen = 10 required = abap_true seq = 1 ) ).
    lt_folder = VALUE #( ( folder_id = c_folder org_id = c_org code = 'F1' ) ).
    " Aynı içerik (SHA-256 'abc') daha önce yüklenmiş bir belge:
    lt_doc = VALUE #( ( doc_id = c_old_doc doctype = 'INVOICE' title = 'Old' org_id = c_org status = 'A' cur_ver = 1 ) ).
    lt_ver = VALUE #( ( doc_id = c_old_doc ver_no = 1 sha256 = c_hash storage_id = 'OLD' ) ).
    lt_vis = VALUE #( ( docid = c_old_doc uname = sy-uname ) ).
    go_env->insert_test_data( lt_repo ).
    go_env->insert_test_data( lt_dtype ).
    go_env->insert_test_data( lt_fld ).
    go_env->insert_test_data( lt_folder ).
    go_env->insert_test_data( lt_doc ).
    go_env->insert_test_data( lt_ver ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    zcl_dh_storage_factory=>clear_test_doubles( ).
    zcl_dh_oo=>set_inline_for_test( abap_false ).
    zcl_dh_audit=>set_access_log_inline_for_test( abap_false ).
    zcl_dh_wf_engine=>set_test_seams( io_notify = VALUE #( ) iv_now = 0 ).
  ENDMETHOD.

  METHOD given_scope.
    DATA lt_scope TYPE STANDARD TABLE OF zi_dh_userscope WITH EMPTY KEY.
    lt_scope = VALUE #( uname = sy-uname orgid = c_org conflevel = '4'
                        ( doctype = '*' action = 'RD' ) ( doctype = '*' action = 'CH' ) ( doctype = '*' action = 'DL' ) ).
    IF iv_with_upload = abap_true.
      APPEND VALUE #( uname = sy-uname orgid = c_org conflevel = '4' doctype = '*' action = 'UP' ) TO lt_scope.
    ENDIF.
    go_env->insert_test_data( lt_scope ).
    DATA lt_cover TYPE STANDARD TABLE OF zi_dh_rolecover WITH EMPTY KEY.
    DATA lt_app TYPE STANDARD TABLE OF zdh_role_app WITH EMPTY KEY.
    lt_cover = VALUE #( ( Uname = sy-uname RoleId = c_cab_role OrgId = c_org ) ).
    lt_app = VALUE #( ( role_id = c_cab_role area = 'CAB' code = zcl_dh_cab_auth=>code( c_folder ) value = iv_cab_bits ) ).
    go_env->insert_test_data( lt_cover ).
    go_env->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD create_doc.
    MODIFY ENTITIES OF zr_dh_document
      ENTITY Document
        CREATE FIELDS ( Doctype Title Status )
          WITH VALUE #( ( %cid = 'D' Doctype = iv_doctype Title = 'Test' Status = iv_status ) )
        CREATE BY \_Versions FIELDS ( VerNo FileName Mime Content DupReason )
          WITH VALUE #( ( %cid_ref = 'D'
                          %target  = VALUE #( ( %cid = 'V' VerNo = iv_ver_no FileName = iv_file Mime = iv_mime
                                                Content = iv_content DupReason = iv_reason ) ) ) )
        CREATE BY \_Index FIELDS ( Fieldname ValueC )
          WITH VALUE #( ( %cid_ref = 'D' %target = VALUE #( ( %cid = 'I' Fieldname = 'VENDOR' ValueC = iv_vendor ) ) ) )
        CREATE BY \_Folders FIELDS ( FolderId )
          WITH VALUE #( ( %cid_ref = 'D' %target = VALUE #( ( %cid = 'F' FolderId = c_folder ) ) ) )
      MAPPED DATA(ls_mapped)
      FAILED DATA(ls_failed)
      REPORTED DATA(ls_reported).

    LOOP AT ls_reported-document INTO DATA(ls_rd) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_rd-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    IF ls_failed IS NOT INITIAL.
      RETURN.
    ENDIF.

    COMMIT ENTITIES RESPONSE OF zr_dh_document FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-document INTO DATA(ls_d) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_d-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    LOOP AT ls_cr-version INTO DATA(ls_v) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_v-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    LOOP AT ls_cr-indexvalue INTO DATA(ls_i) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_i-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    LOOP AT ls_cr-docfolder INTO DATA(ls_f) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_f-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    rs-ok = xsdbool( ls_cf IS INITIAL ).
    IF rs-ok = abap_true.
      rs-doc_id = ls_mapped-document[ 1 ]-DocId.
    ELSE.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
  ENDMETHOD.

  METHOD run_action.
    DATA ls_failed TYPE RESPONSE FOR FAILED EARLY zr_dh_document.
    DATA ls_reported TYPE RESPONSE FOR REPORTED EARLY zr_dh_document.
    CASE iv_action.
      WHEN 'CO'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE checkOut FROM VALUE #( ( DocId = iv_doc_id ) )
          FAILED ls_failed REPORTED ls_reported.
      WHEN 'CI'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE checkIn FROM VALUE #( ( DocId = iv_doc_id ) )
          FAILED ls_failed REPORTED ls_reported.
      WHEN 'NEWVER'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE uploadNewVersion FROM VALUE #( ( DocId = iv_doc_id
            %param = VALUE #( FileName = 'b.pdf' Mime = 'application/pdf' Content = 'BEEF' ) ) )
          FAILED ls_failed REPORTED ls_reported.
      WHEN 'TRASH'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE moveToTrash FROM VALUE #( ( DocId = iv_doc_id ) )
          FAILED ls_failed REPORTED ls_reported.
      WHEN 'RESTORE'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE restore FROM VALUE #( ( DocId = iv_doc_id ) )
          FAILED ls_failed REPORTED ls_reported.
      WHEN 'PURGE'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE purge FROM VALUE #( ( DocId = iv_doc_id ) )
          FAILED ls_failed REPORTED ls_reported.
      WHEN 'ARCHIVE'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE archive FROM VALUE #( ( DocId = iv_doc_id ) )
          FAILED ls_failed REPORTED ls_reported.
      WHEN 'REQPURGE'.
        MODIFY ENTITIES OF zr_dh_document ENTITY Document
          EXECUTE requestPurge FROM VALUE #( ( DocId = iv_doc_id ) )
          FAILED ls_failed REPORTED ls_reported.
    ENDCASE.
    LOOP AT ls_reported-document INTO DATA(ls_rd) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_rd-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    IF ls_failed IS NOT INITIAL.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
      RETURN.
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_dh_document FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-document INTO DATA(ls_d) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_d-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    rs-ok = xsdbool( ls_cf IS INITIAL ).
    rs-doc_id = iv_doc_id.
  ENDMETHOD.

  METHOD doc_count.
    SELECT COUNT(*) FROM zdh_doc INTO @rv.
  ENDMETHOD.

  METHOD create_with_index_folder_ok.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( act = ls_res-ok msg = concat_lines_of( table = ls_res-msgnos sep = `,` ) ).
    SELECT SINGLE * FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-status exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-cur_ver exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-org_id exp = c_org ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-conf_level exp = '1' ).
    SELECT SINGLE * FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_ver).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-storage_id exp = 'TEST1' ).
    cl_abap_unit_assert=>assert_initial( ls_ver-content ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-file_size exp = 2 ).
    cl_abap_unit_assert=>assert_not_initial( ls_ver-sha256 ).
    SELECT SINGLE value_s FROM zdh_index WHERE doc_id = @ls_res-doc_id AND fieldname = 'VENDOR' INTO @DATA(lv_value_s).
    cl_abap_unit_assert=>assert_equals( act = lv_value_s exp = 'V1' ).
    SELECT COUNT(*) FROM zdh_folder_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_links).
    cl_abap_unit_assert=>assert_equals( act = lv_links exp = 1 ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'CREATE' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.

  METHOD create_with_file_creates_all.
    given_scope( ).
    MODIFY ENTITIES OF zr_dh_document
      ENTITY Document
        EXECUTE createWithFile FROM VALUE #( ( %cid   = 'N'
                                               %param = VALUE #( Doctype   = 'INVOICE'
                                                                 Title     = 'Fatura'
                                                                 FileName  = 'a.pdf'
                                                                 Content   = 'CAFE'
                                                                 FolderId  = c_folder
                                                                 IndexJson = `[{"field":"VENDOR","value":"V7"}]`
                                                                 BoType    = 'BKPF'
                                                                 BoKey     = '100051000000012026' ) ) )
      MAPPED DATA(ls_mapped)
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    COMMIT ENTITIES RESPONSE OF zr_dh_document FAILED DATA(ls_cf).
    cl_abap_unit_assert=>assert_initial( ls_cf ).
    DATA(lv_doc) = ls_mapped-document[ 1 ]-DocId.
    SELECT SINGLE * FROM zdh_doc WHERE doc_id = @lv_doc INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-title exp = 'Fatura' ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-status exp = 'A' ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-cur_ver exp = 1 ).
    " Birim klasörden, gizlilik türün varsayılanından.
    cl_abap_unit_assert=>assert_equals( act = ls_doc-org_id exp = c_org ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-conf_level exp = '1' ).
    SELECT SINGLE storage_id, ver_label FROM zdh_doc_ver WHERE doc_id = @lv_doc AND ver_no = 1 INTO @DATA(ls_ver).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-storage_id exp = 'TEST1' ).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-ver_label exp = 'v1.0' ).
    SELECT SINGLE value_s FROM zdh_index WHERE doc_id = @lv_doc AND fieldname = 'VENDOR' INTO @DATA(lv_value_s).
    cl_abap_unit_assert=>assert_equals( act = lv_value_s exp = 'V7' ).
    SELECT COUNT(*) FROM zdh_folder_doc WHERE doc_id = @lv_doc AND folder_id = @c_folder INTO @DATA(lv_links).
    cl_abap_unit_assert=>assert_equals( act = lv_links exp = 1 ).
    SELECT COUNT(*) FROM zdh_doc_obj WHERE doc_id = @lv_doc AND bo_type = 'BKPF' INTO @DATA(lv_objects).
    cl_abap_unit_assert=>assert_equals( act = lv_objects exp = 1 ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @lv_doc AND action = 'CREATE' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.

  METHOD create_with_file_needs_up_040.
    " Yükleme (UP) kapsamı olmayan kişi eylemi çağıramaz (genel yetki); hiçbir satır yazılmaz.
    given_scope( iv_with_upload = abap_false ).
    DATA(lv_before) = doc_count( ).
    MODIFY ENTITIES OF zr_dh_document
      ENTITY Document
        EXECUTE createWithFile FROM VALUE #( ( %cid   = 'N'
                                               %param = VALUE #( Doctype   = 'INVOICE'
                                                                 Title     = 'Fatura'
                                                                 FileName  = 'a.pdf'
                                                                 Content   = 'CAFE'
                                                                 IndexJson = `[{"field":"VENDOR","value":"V7"}]` ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    cl_abap_unit_assert=>assert_equals( act = doc_count( ) exp = lv_before ).
  ENDMETHOD.

  METHOD missing_required_index_010.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_vendor = `` ).
    cl_abap_unit_assert=>assert_false( ls_res-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `010` table = ls_res-msgnos ).
  ENDMETHOD.

  METHOD duplicate_without_reason_033.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_content = '616263' ).
    cl_abap_unit_assert=>assert_false( ls_res-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `033` table = ls_res-msgnos ).
  ENDMETHOD.

  METHOD duplicate_with_reason_saved.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_content = '616263' iv_reason = `Yeniden taranmış nüsha` ).
    cl_abap_unit_assert=>assert_true( ls_res-ok ).
    SELECT SINGLE dup_reason FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_reason).
    cl_abap_unit_assert=>assert_equals( act = lv_reason exp = `Yeniden taranmış nüsha` ).
  ENDMETHOD.

  METHOD repo_missing_020_nothing_saved.
    given_scope( ).
    DATA(lv_before) = doc_count( ).
    DATA(ls_res) = create_doc( iv_doctype = 'NOREPO' ).
    cl_abap_unit_assert=>assert_false( ls_res-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `020` table = ls_res-msgnos ).
    cl_abap_unit_assert=>assert_equals( act = doc_count( ) exp = lv_before ).
    cl_abap_unit_assert=>assert_equals( act = mo_storage->mv_creates exp = 0 ).
  ENDMETHOD.

  METHOD new_version_increments_cur_ver.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'NEWVER' ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_cur).
    cl_abap_unit_assert=>assert_equals( act = lv_cur exp = 2 ).
    SELECT COUNT(*) FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_versions).
    cl_abap_unit_assert=>assert_equals( act = lv_versions exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = mo_storage->mv_creates exp = 2 ).
  ENDMETHOD.

  METHOD trash_then_restore.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' )-ok ).
    SELECT SINGLE status, trashed_at FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_trashed).
    cl_abap_unit_assert=>assert_equals( act = ls_trashed-status exp = 'T' ).
    cl_abap_unit_assert=>assert_not_initial( ls_trashed-trashed_at ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'RESTORE' )-ok ).
    SELECT SINGLE status FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'A' ).
  ENDMETHOD.

  METHOD restore_keeps_draft.
    " Taslak çöpe atılıp geri yüklenince yine taslaktır: arşivleme (ve otomatik akış) atlanamaz.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_status = 'D' ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' )-ok ).
    SELECT SINGLE status, status_prev FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_trashed).
    cl_abap_unit_assert=>assert_equals( act = ls_trashed-status exp = 'T' ).
    cl_abap_unit_assert=>assert_equals( act = ls_trashed-status_prev exp = 'D' ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'RESTORE' )-ok ).
    SELECT SINGLE status, status_prev FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_restored).
    cl_abap_unit_assert=>assert_equals( act = ls_restored-status exp = 'D' ).
    cl_abap_unit_assert=>assert_initial( ls_restored-status_prev ).
  ENDMETHOD.

  METHOD restore_after_half_purge_176.
    " Kalıcı silme yarıda kaldıysa (bir sürümün içeriği depodan silinmiş) belge geri yüklenemez.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    UPDATE zdh_doc_ver SET storage_id = @space WHERE doc_id = @ls_res-doc_id AND ver_no = 1.
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'RESTORE' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `176` table = ls_act-msgnos ).
    SELECT SINGLE status FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'T' ).
  ENDMETHOD.

  METHOD restore_active_doc_fails_050.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'RESTORE' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `050` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD no_up_permission_fails_040.
    given_scope( iv_with_upload = abap_false ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_false( ls_res-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `040` table = ls_res-msgnos ).
  ENDMETHOD.

  METHOD client_mime_is_ignored.
    " Saklı XSS: istemcinin bildirdiği MIME değil, uzantıdan türetilen tip saklanır.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_mime = `text/html` ).
    cl_abap_unit_assert=>assert_true( ls_res-ok ).
    SELECT SINGLE mime FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_mime).
    cl_abap_unit_assert=>assert_equals( act = lv_mime exp = `application/pdf` ).
  ENDMETHOD.

  METHOD org_and_conf_fixed_on_update.
    " Birim ve gizlilik düzeyi yalnız oluştururken belirlenir; değişiklik yetkisi
    " olan kullanıcı belgeyi başka birime/düzeye taşıyamaz.
    CONSTANTS c_other_org TYPE zdh_uuid VALUE '000000000000000000000000000000A2'.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    MODIFY ENTITIES OF zr_dh_document ENTITY Document
      UPDATE FIELDS ( OrgId ConfLevel )
      WITH VALUE #( ( DocId = ls_res-doc_id OrgId = c_other_org ConfLevel = '0' ) )
      FAILED DATA(ls_failed).
    IF ls_failed IS INITIAL.
      COMMIT ENTITIES.
    ELSE.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
    ENDIF.
    SELECT SINGLE org_id, conf_level FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-org_id exp = c_org ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-conf_level exp = '1' ).
  ENDMETHOD.

  METHOD version_by_assoc_unauthorized.
    " Var olan belgeye sürüm yalnız uploadNewVersion ile eklenir (CurVer ile uyumlu).
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    MODIFY ENTITIES OF zr_dh_document ENTITY Document
      CREATE BY \_Versions FIELDS ( VerNo FileName Content )
      WITH VALUE #( ( DocId = ls_res-doc_id
                      %target = VALUE #( ( %cid = 'X' VerNo = 5 FileName = 'x.pdf' Content = 'BEEF' ) ) ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    SELECT COUNT(*) FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_versions).
    cl_abap_unit_assert=>assert_equals( act = lv_versions exp = 1 ).
  ENDMETHOD.

  METHOD wrong_first_ver_no_fails_034.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_ver_no = 7 ).
    cl_abap_unit_assert=>assert_false( ls_res-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `034` table = ls_res-msgnos ).
  ENDMETHOD.

  METHOD dup_reason_and_title_audited.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_content = '616263' iv_reason = `Yeniden taranmış nüsha` ).
    cl_abap_unit_assert=>assert_true( ls_res-ok ).
    SELECT SINGLE detail FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'CREATE' INTO @DATA(lv_detail).
    cl_abap_unit_assert=>assert_char_cp( act = lv_detail exp = `*Yeniden taranmış nüsha*` ).
    MODIFY ENTITIES OF zr_dh_document ENTITY Document
      UPDATE FIELDS ( Title ) WITH VALUE #( ( DocId = ls_res-doc_id Title = 'Yeni başlık' ) ).
    COMMIT ENTITIES.
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'UPDATE' INTO @DATA(lv_updates).
    cl_abap_unit_assert=>assert_equals( act = lv_updates exp = 1 ).
  ENDMETHOD.
  METHOD given_auto_flow.
    " INVOICE türü akış T1'e bağlı ve otomatik başlar (M2 Ruling 5): başla → t1 (CHECKER) → bitiş.
    DATA lt_wf TYPE STANDARD TABLE OF zdh_wf WITH EMPTY KEY.
    zcl_dh_wf_engine=>set_test_seams( io_notify = NEW ltd_wf_notify( ) iv_now = 0 ).
    UPDATE zdh_dtype SET wf_id = 'T1', wf_start = 'A' WHERE doctype = 'INVOICE'.
    IF iv_published = abap_false.
      RETURN.
    ENDIF.
    lt_wf = VALUE #( ( flow_id = 'T1' ver = 1 status = 'P' doctypes = 'INVOICE' owner = 'FLOWOWNER' ) ).
    DATA(ls_graph) = zcl_dh_wf_graph=>from_json(
      `{"steps":[{"id":"a","kind":"start"},{"id":"t1","kind":"task","assign":"user","user":"CHECKER"},` &&
      `{"id":"e","kind":"end"}],"edges":[{"src":"a","tgt":"t1"},{"src":"t1","tgt":"e"}]}` ).
    LOOP AT ls_graph-steps ASSIGNING FIELD-SYMBOL(<ls_step>).
      <ls_step>-flow_id = 'T1'.
      <ls_step>-ver = 1.
    ENDLOOP.
    LOOP AT ls_graph-edges ASSIGNING FIELD-SYMBOL(<ls_edge>).
      <ls_edge>-flow_id = 'T1'.
      <ls_edge>-ver = 1.
    ENDLOOP.
    go_env->insert_test_data( lt_wf ).
    go_env->insert_test_data( ls_graph-steps ).
    go_env->insert_test_data( ls_graph-edges ).
  ENDMETHOD.

  METHOD auto_start_on_upload.
    given_scope( ).
    given_auto_flow( abap_true ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( act = ls_res-ok msg = concat_lines_of( table = ls_res-msgnos sep = `,` ) ).
    SELECT SINGLE inst_id FROM zdh_wf_inst WHERE doc_id = @ls_res-doc_id AND status = 'R' INTO @DATA(lv_inst).
    cl_abap_unit_assert=>assert_not_initial( lv_inst ).
    SELECT SINGLE assignee FROM zdh_wf_task WHERE inst_id = @lv_inst AND status = 'O' INTO @DATA(lv_assignee).
    cl_abap_unit_assert=>assert_equals( act = lv_assignee exp = 'CHECKER' ).
  ENDMETHOD.

  METHOD create_draft_no_autostart.
    given_scope( ).
    given_auto_flow( abap_true ).
    DATA(ls_res) = create_doc( iv_status = 'D' ).
    cl_abap_unit_assert=>assert_true( act = ls_res-ok msg = concat_lines_of( table = ls_res-msgnos sep = `,` ) ).
    SELECT SINGLE status FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'D' ).
    SELECT COUNT(*) FROM zdh_wf_inst WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_inst).
    cl_abap_unit_assert=>assert_equals( act = lv_inst exp = 0 ).
  ENDMETHOD.

  METHOD archive_starts_flow.
    given_scope( ).
    given_auto_flow( abap_true ).
    DATA(ls_res) = create_doc( iv_status = 'D' ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'ARCHIVE' ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT SINGLE status FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'A' ).
    SELECT COUNT(*) FROM zdh_wf_inst WHERE doc_id = @ls_res-doc_id AND status = 'R' INTO @DATA(lv_inst).
    cl_abap_unit_assert=>assert_equals( act = lv_inst exp = 1 ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'ARCHIVE' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.

  METHOD archive_active_fails_171.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'ARCHIVE' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `171` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD status_x_rejected.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_status = 'X' ).
    cl_abap_unit_assert=>assert_false( ls_res-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `170` table = ls_res-msgnos ).
  ENDMETHOD.

  METHOD folder_link_needs_u.
    " Kökte yalnız V (1): belge klasöre konamaz (166).
    zcl_dh_auth=>set_admin_double( abap_false ).
    given_scope( iv_cab_bits = 1 ).
    DATA(ls_res) = create_doc( ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_false( ls_res-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `166` table = ls_res-msgnos ).
  ENDMETHOD.

  METHOD auto_start_error_keeps_doc.
    " Yayında sürüm yok: belge kaydedilir, akış hatası denetim kaydında kalır.
    given_scope( ).
    given_auto_flow( abap_false ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( act = ls_res-ok msg = concat_lines_of( table = ls_res-msgnos sep = `,` ) ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'WF_ERR' INTO @DATA(lv_errors).
    cl_abap_unit_assert=>assert_equals( act = lv_errors exp = 1 ).
  ENDMETHOD.
  METHOD versions_get_major_labels.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'NEWVER' )-ok ).
    SELECT ver_no, ver_label, is_interim FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id
      ORDER BY ver_no INTO TABLE @DATA(lt_ver).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_ver ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_ver[ 1 ]-ver_label exp = 'v1.0' ).
    cl_abap_unit_assert=>assert_equals( act = lt_ver[ 2 ]-ver_label exp = 'v2.0' ).
    cl_abap_unit_assert=>assert_false( lt_ver[ 2 ]-is_interim ).
  ENDMETHOD.

  METHOD locked_upload_129.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    UPDATE zdh_doc SET final_lock = @abap_true WHERE doc_id = @ls_res-doc_id.
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'NEWVER' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `129` table = ls_act-msgnos ).
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_cur).
    cl_abap_unit_assert=>assert_equals( act = lv_cur exp = 1 ).
  ENDMETHOD.

  METHOD locked_trash_has_no_129.
    " Nihai sürümü alınmış belge çöpe atılabilir: izinli kalan eylemde 129 hata iletisi dönmez.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    UPDATE zdh_doc SET final_lock = @abap_true WHERE doc_id = @ls_res-doc_id.
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    cl_abap_unit_assert=>assert_true( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_not_contains( line = `129` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD locked_index_129.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    UPDATE zdh_doc SET final_lock = @abap_true WHERE doc_id = @ls_res-doc_id.
    MODIFY ENTITIES OF zr_dh_document ENTITY IndexValue
      UPDATE FIELDS ( ValueC ) WITH VALUE #( ( DocId = ls_res-doc_id Fieldname = 'VENDOR' ValueC = 'V2' ) )
      FAILED DATA(ls_failed) REPORTED DATA(ls_reported).
    cl_abap_unit_assert=>assert_not_initial( ls_failed ).
    DATA(lv_129) = abap_false.
    LOOP AT ls_reported-document INTO DATA(ls_rep) WHERE %msg IS BOUND.
      IF CAST if_t100_message( ls_rep-%msg )->t100key-msgno = '129'.
        lv_129 = abap_true.
      ENDIF.
    ENDLOOP.
    cl_abap_unit_assert=>assert_true( lv_129 ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
  ENDMETHOD.

  METHOD tracked_docx.
    DATA(lo_zip) = NEW cl_abap_zip( ).
    lo_zip->add( name = `word/document.xml` content = cl_abap_codepage=>convert_to(
      `<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p>` &&
      `<w:r><w:t xml:space="preserve">Ödeme </w:t></w:r>` &&
      `<w:del w:id="1" w:author="Zeynep Koç"><w:r><w:delText>30 (otuz)</w:delText></w:r></w:del>` &&
      `<w:ins w:id="2" w:author="Zeynep Koç"><w:r><w:t>45 (kırk beş)</w:t></w:r></w:ins>` &&
      `<w:r><w:t xml:space="preserve"> gün.</w:t></w:r></w:p></w:body></w:document>` ) ).
    rv = lo_zip->save( ).
  ENDMETHOD.

  METHOD decide.
    DATA ls_reported TYPE RESPONSE FOR REPORTED EARLY zr_dh_document.
    MODIFY ENTITIES OF zr_dh_document ENTITY Document
      EXECUTE decideChanges FROM VALUE #( ( DocId = iv_doc_id
                                            %param = VALUE #( Ids = iv_ids Accept = abap_true Note = `Hukuk turu 2`
                                                              VerNo = iv_ver ) ) )
      FAILED DATA(ls_failed) REPORTED ls_reported.
    LOOP AT ls_reported-document INTO DATA(ls_rd) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_rd-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    IF ls_failed IS NOT INITIAL.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
      RETURN.
    ENDIF.
    COMMIT ENTITIES RESPONSE OF zr_dh_document FAILED DATA(ls_cf) REPORTED DATA(ls_cr).
    LOOP AT ls_cr-document INTO DATA(ls_d) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_d-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    rs-ok = xsdbool( ls_cf IS INITIAL ).
  ENDMETHOD.

  METHOD decide_writes_interim_version.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    DATA lt_step TYPE STANDARD TABLE OF zdh_wf_step WITH EMPTY KEY.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_file = `sozlesme.docx` iv_content = tracked_docx( )
                               iv_mime = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` ).
    cl_abap_unit_assert=>assert_true( act = ls_res-ok msg = concat_lines_of( table = ls_res-msgnos sep = `,` ) ).
    UPDATE zdh_doc_ver SET ver_label = 'v0.4', is_interim = @abap_true WHERE doc_id = @ls_res-doc_id.
    lt_inst = VALUE #( ( inst_id = '000000000000000000000000000000A9' flow_id = 'WF02' ver = 1
                         doc_id = ls_res-doc_id status = 'R' ) ).
    lt_step = VALUE #( ( flow_id = 'WF02' ver = 1 step_id = 's6' kind = 'final' ) ).
    go_env->insert_test_data( lt_inst ).
    go_env->insert_test_data( lt_step ).

    DATA(ls_act) = decide( ls_res-doc_id ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT SINGLE ver_label, is_interim, note FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id AND ver_no = 2
      INTO @DATA(ls_ver).
    cl_abap_unit_assert=>assert_equals( act = ls_ver-ver_label exp = 'v0.5' ).
    cl_abap_unit_assert=>assert_true( ls_ver-is_interim ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_ver-note exp = '2 *Hukuk turu 2*' ).
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_cur).
    cl_abap_unit_assert=>assert_equals( act = lv_cur exp = 2 ).
    DATA(lv_new) = zcl_dh_version=>content( iv_doc = ls_res-doc_id iv_ver = 2 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>count( lv_new ) exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_dh_docx=>paragraphs( lv_new ) exp = VALUE string_table( ( `Ödeme 45 (kırk beş) gün.` ) ) ).
  ENDMETHOD.

  METHOD decide_while_editing_128.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_file = `sozlesme.docx` iv_content = tracked_docx( )
                               iv_mime = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` ).
    lt_sess = VALUE #( ( sess_id = '000000000000000000000000000000B1' doc_id = ls_res-doc_id ver_no = 1
                         uname = 'OTHER' edit_mode = 'T' status = 'O' expires_at = '99991231235959' ) ).
    go_env->insert_test_data( lt_sess ).
    DATA(ls_act) = decide( ls_res-doc_id ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `128` table = ls_act-msgnos ).
    SELECT COUNT(*) FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 1 ).
  ENDMETHOD.

  METHOD decide_stale_version_133.
    " Ekran eski sürümün listesine bakıyorsa (bu arada OnlyOffice kaydı geldi) karar uygulanmaz.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_file = `sozlesme.docx` iv_content = tracked_docx( )
                               iv_mime = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` ).
    DATA(ls_act) = decide( iv_doc_id = ls_res-doc_id iv_ids = `2` iv_ver = 9 ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `133` table = ls_act-msgnos ).
    SELECT COUNT(*) FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 1 ).
    cl_abap_unit_assert=>assert_true( decide( iv_doc_id = ls_res-doc_id iv_ids = `2` iv_ver = 1 )-ok ).
  ENDMETHOD.

  METHOD decide_xlsx_134.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_file = `tablo.xlsx`
                               iv_mime = `application/vnd.openxmlformats-officedocument.spreadsheetml.sheet` ).
    DATA(ls_act) = decide( ls_res-doc_id ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `134` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD decide_unknown_id_133.
    given_scope( ).
    DATA(ls_res) = create_doc( iv_file = `sozlesme.docx` iv_content = tracked_docx( )
                               iv_mime = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` ).
    DATA(ls_act) = decide( iv_doc_id = ls_res-doc_id iv_ids = `2,77` ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `133` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD given_onlyoffice.
    DATA lt_cfg TYPE STANDARD TABLE OF zdh_config WITH EMPTY KEY.
    lt_cfg = VALUE #( ( conf_key = 'OO_URL' conf_value = 'https://oo.example.com' )
                      ( conf_key = 'OO_SAP_URL' conf_value = 'https://sap.example.com/sap/bc/zdh_oo' ) ).
    go_env->insert_test_data( lt_cfg ).
    zcl_dh_oo=>set_secret_double( NEW ltd_secret( ) ).
    zcl_dh_oo=>set_inline_for_test( abap_true ).
    zcl_dh_audit=>set_access_log_inline_for_test( abap_true ).
  ENDMETHOD.

  METHOD visible.
    DATA lt_vis TYPE STANDARD TABLE OF zi_dh_docvisible WITH EMPTY KEY.
    lt_vis = VALUE #( ( docid = iv_doc_id uname = sy-uname ) ).
    go_env->insert_test_data( lt_vis ).
  ENDMETHOD.

  METHOD edit_online.
    DATA ls_reported TYPE RESPONSE FOR REPORTED EARLY zr_dh_document.
    MODIFY ENTITIES OF zr_dh_document ENTITY Document
      EXECUTE editOnline FROM VALUE #( ( DocId = iv_doc_id %param-EditMode = iv_mode ) )
      RESULT DATA(lt_result)
      FAILED DATA(ls_failed) REPORTED ls_reported.
    LOOP AT ls_reported-document INTO DATA(ls_rd) WHERE %msg IS BOUND.
      APPEND CAST if_t100_message( ls_rd-%msg )->t100key-msgno TO rs-msgnos.
    ENDLOOP.
    IF ls_failed IS NOT INITIAL.
      ROLLBACK ENTITIES.                               "#EC CI_ROLLBACK
      RETURN.
    ENDIF.
    es_config = CORRESPONDING #( VALUE #( lt_result[ 1 ]-%param OPTIONAL ) ).
    COMMIT ENTITIES RESPONSE OF zr_dh_document FAILED DATA(ls_cf).
    rs-ok = xsdbool( ls_cf IS INITIAL ).
  ENDMETHOD.

  METHOD edit_online_checks_out.
    given_scope( ).
    given_onlyoffice( ).
    DATA(ls_res) = create_doc( iv_file = `sozlesme.docx` iv_content = tracked_docx( )
                               iv_mime = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` ).
    visible( ls_res-doc_id ).
    DATA(ls_act) = edit_online( EXPORTING iv_doc_id = ls_res-doc_id IMPORTING es_config = DATA(ls_config) ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_config-config exp = '*"trackChanges":true*' ).
    cl_abap_unit_assert=>assert_equals( act = ls_config-apiurl exp = `https://oo.example.com/web-apps/apps/api/documents/api.js` ).
    SELECT SINGLE co_by FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_holder).
    cl_abap_unit_assert=>assert_equals( act = lv_holder exp = sy-uname ).
    SELECT SINGLE edit_mode, status FROM zdh_oo_sess WHERE sess_id = @ls_config-sessionid INTO @DATA(ls_sess).
    cl_abap_unit_assert=>assert_equals( act = ls_sess-edit_mode exp = 'T' ).
    cl_abap_unit_assert=>assert_equals( act = ls_sess-status exp = 'O' ).
  ENDMETHOD.

  METHOD edit_online_pdf_125.
    given_scope( ).
    given_onlyoffice( ).
    DATA(ls_res) = create_doc( ).
    visible( ls_res-doc_id ).
    DATA(ls_act) = edit_online( ls_res-doc_id ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `125` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD view_does_not_check_out.
    given_scope( ).
    given_onlyoffice( ).
    DATA(ls_res) = create_doc( iv_file = `sozlesme.docx` iv_content = tracked_docx( )
                               iv_mime = `application/vnd.openxmlformats-officedocument.wordprocessingml.document` ).
    visible( ls_res-doc_id ).
    checked_out_by_other( ls_res-doc_id ).
    " Başkası teslim almış olsa da salt okunur açılır.
    DATA(ls_act) = edit_online( iv_doc_id = ls_res-doc_id iv_mode = 'V' ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT SINGLE co_by FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_holder).
    cl_abap_unit_assert=>assert_equals( act = lv_holder exp = 'OTHER' ).
  ENDMETHOD.

  METHOD marked_pdf_logged.
    given_scope( ).
    given_onlyoffice( ).
    DATA(ls_res) = create_doc( ).
    visible( ls_res-doc_id ).
    MODIFY ENTITIES OF zr_dh_document ENTITY Document
      EXECUTE logMarkedPdf FROM VALUE #( ( DocId = ls_res-doc_id %param-VerNo = 1 ) )
      FAILED DATA(ls_failed).
    COMMIT ENTITIES.
    cl_abap_unit_assert=>assert_initial( ls_failed ).
    SELECT COUNT(*) FROM zdh_access_log WHERE doc_id = @ls_res-doc_id AND action = 'MPDF' AND ver_no = 1 INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 1 ).
  ENDMETHOD.

  METHOD purge_admin_deletes.
    " Kalıcı silme (M7b Ruling 5): içerik depodan, belge ve alt satırları tablolardan; denetimde PURGE.
    " Belge yöneticiye görünür değil (visible çağrılmaz): yönetici yine de siler (final inceleme #6).
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' )-ok ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'PURGE' ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT COUNT(*) FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_docs).
    SELECT COUNT(*) FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_vers).
    SELECT COUNT(*) FROM zdh_index WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_idx).
    SELECT COUNT(*) FROM zdh_folder_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_links).
    cl_abap_unit_assert=>assert_equals( act = lv_docs + lv_vers + lv_idx + lv_links exp = 0 ).
    cl_abap_unit_assert=>assert_table_contains( line = `TEST1` table = mo_storage->mt_deleted ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'PURGE' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.

  METHOD purge_non_admin_040.
    " Belgeyi gören ama yönetici olmayan kişi: eylem yetkisi açık, eylem 040 verir.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    visible( ls_res-doc_id ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    zcl_dh_auth=>set_admin_double( abap_false ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'PURGE' ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `040` table = ls_act-msgnos ).
    SELECT COUNT(*) FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_docs).
    cl_abap_unit_assert=>assert_equals( act = lv_docs exp = 1 ).
  ENDMETHOD.

  METHOD purge_active_157.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'PURGE' ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `157` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD purge_storage_error_keeps_doc.
    " İçerik silinemezse belge silinmez: çöpte kalır, denetimde PURGE_ERR.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    mo_storage->mv_fail_delete = abap_true.
    zcl_dh_auth=>set_admin_double( abap_true ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'PURGE' ).
    zcl_dh_auth=>clear_admin_double( ).
    SELECT SINGLE status FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'T' ).
    SELECT COUNT(*) FROM zdh_doc_ver WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_vers).
    cl_abap_unit_assert=>assert_equals( act = lv_vers exp = 1 ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'PURGE_ERR' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.

  METHOD request_purge_notifies.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    zcl_dh_trash=>set_test_seams( it_admins = VALUE #( ( 'ADMIN1' ) ) iv_inline = abap_true ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'REQPURGE' ).
    zcl_dh_trash=>set_test_seams( it_admins = VALUE #( ) iv_inline = abap_false ).
    cl_abap_unit_assert=>assert_true( ls_act-ok ).
    SELECT COUNT(*) FROM zdh_notif WHERE uname = 'ADMIN1' AND kind = 'PURGE_REQ' INTO @DATA(lv_notif).
    cl_abap_unit_assert=>assert_equals( act = lv_notif exp = 1 ).
  ENDMETHOD.

  METHOD purge_removes_links.
    " Kalıcı silmede belgeye bağlı paylaşım, ilişki (iki yön), işaretleme, takip, oturum ve nihai sürüm istekleri de silinir.
    DATA lt_share TYPE STANDARD TABLE OF zdh_share WITH EMPTY KEY.
    DATA lt_rel TYPE STANDARD TABLE OF zdh_doc_rel WITH EMPTY KEY.
    DATA lt_mark TYPE STANDARD TABLE OF zdh_markup WITH EMPTY KEY.
    DATA lt_follow TYPE STANDARD TABLE OF zdh_follow WITH EMPTY KEY.
    DATA lt_final TYPE STANDARD TABLE OF zdh_final_req WITH EMPTY KEY.
    DATA lt_sess TYPE STANDARD TABLE OF zdh_oo_sess WITH EMPTY KEY.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    lt_share = VALUE #( ( share_id = '00000000000000000000000000000AA1' target_kind = 'D' target_id = ls_res-doc_id ) ).
    lt_rel = VALUE #( ( doc_id = ls_res-doc_id rel_doc_id = '00000000000000000000000000000BB1' )
                      ( doc_id = '00000000000000000000000000000BB2' rel_doc_id = ls_res-doc_id ) ).
    lt_mark = VALUE #( ( mark_id = '00000000000000000000000000000CC1' doc_id = ls_res-doc_id ) ).
    lt_follow = VALUE #( ( uname = 'ALICE' obj_kind = 'D' obj_id = ls_res-doc_id ) ).
    lt_final = VALUE #( ( inst_id = '00000000000000000000000000000DD1' doc_id = ls_res-doc_id ) ).
    lt_sess = VALUE #( ( sess_id = '00000000000000000000000000000EE1' doc_id = ls_res-doc_id ) ).
    go_env->insert_test_data( lt_share ).
    go_env->insert_test_data( lt_rel ).
    go_env->insert_test_data( lt_mark ).
    go_env->insert_test_data( lt_follow ).
    go_env->insert_test_data( lt_final ).
    go_env->insert_test_data( lt_sess ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'PURGE' ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT COUNT(*) FROM zdh_share WHERE target_kind = 'D' AND target_id = @ls_res-doc_id INTO @DATA(lv_share).
    SELECT COUNT(*) FROM zdh_doc_rel WHERE doc_id = @ls_res-doc_id OR rel_doc_id = @ls_res-doc_id INTO @DATA(lv_rel).
    SELECT COUNT(*) FROM zdh_markup WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_mark).
    SELECT COUNT(*) FROM zdh_follow WHERE obj_kind = 'D' AND obj_id = @ls_res-doc_id INTO @DATA(lv_follow).
    SELECT COUNT(*) FROM zdh_final_req WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_final).
    SELECT COUNT(*) FROM zdh_oo_sess WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_sess).
    cl_abap_unit_assert=>assert_equals( act = lv_share + lv_rel + lv_mark + lv_follow + lv_final + lv_sess exp = 0 ).
  ENDMETHOD.

  METHOD purge_linked_registry_158.
    " Evraka ya da kalite dokümanına bağlı belge kalıcı silinemez (158); belge çöpte kalır.
    DATA lt_reg TYPE STANDARD TABLE OF zdh_reg_doc WITH EMPTY KEY.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    lt_reg = VALUE #( ( reg_id = '00000000000000000000000000000FF1' doc_id = ls_res-doc_id ) ).
    go_env->insert_test_data( lt_reg ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'PURGE' ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `158` table = ls_act-msgnos ).
    SELECT SINGLE status FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_status).
    cl_abap_unit_assert=>assert_equals( act = lv_status exp = 'T' ).
  ENDMETHOD.

  METHOD purge_running_flow_158.
    DATA lt_inst TYPE STANDARD TABLE OF zdh_wf_inst WITH EMPTY KEY.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    lt_inst = VALUE #( ( inst_id = '00000000000000000000000000000AB1' doc_id = ls_res-doc_id status = 'R' ) ).
    go_env->insert_test_data( lt_inst ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'PURGE' ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_table_contains( line = `158` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD checked_out_by_other.
    UPDATE zdh_doc SET co_by = 'OTHER', co_at = '20261209080000' WHERE doc_id = @iv_doc_id.
  ENDMETHOD.

  METHOD check_out_sets_holder_audited.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'CO' ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT SINGLE co_by, co_at FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-co_by exp = sy-uname ).
    cl_abap_unit_assert=>assert_not_initial( ls_doc-co_at ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'CO' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
    ls_act = run_action( iv_doc_id = ls_res-doc_id iv_action = 'CO' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `098` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD other_user_upload_blocked.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    checked_out_by_other( ls_res-doc_id ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'NEWVER' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `097` table = ls_act-msgnos ).
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_cur).
    cl_abap_unit_assert=>assert_equals( act = lv_cur exp = 1 ).
  ENDMETHOD.

  METHOD other_user_index_blocked.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    checked_out_by_other( ls_res-doc_id ).
    MODIFY ENTITIES OF zr_dh_document ENTITY IndexValue
      UPDATE FIELDS ( ValueC ) WITH VALUE #( ( DocId = ls_res-doc_id Fieldname = 'VENDOR' ValueC = 'V2' ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    SELECT SINGLE value_c FROM zdh_index WHERE doc_id = @ls_res-doc_id AND fieldname = 'VENDOR' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = 'V1' ).
  ENDMETHOD.

  METHOD given_field_rule.
    DATA lt_ur TYPE STANDARD TABLE OF zdh_user_role WITH EMPTY KEY.
    DATA lt_rule TYPE STANDARD TABLE OF zdh_fld_rule WITH EMPTY KEY.
    DATA lt_fld TYPE STANDARD TABLE OF zdh_dtfld WITH EMPTY KEY.
    lt_ur = VALUE #( ( uname = sy-uname role_id = '000000000000000000000000000000E1' valid_to = '99991231' ) ).
    lt_rule = VALUE #( ( role_id = '000000000000000000000000000000E1' doctype = 'INVOICE' fieldname = 'VENDOR' fld_rule = iv_rule )
                       ( role_id = '000000000000000000000000000000E1' doctype = 'INVOICE' fieldname = 'IBAN' fld_rule = iv_rule ) ).
    lt_fld = VALUE #( ( doctype = 'INVOICE' fieldname = 'IBAN' ftype = 'C' flen = 34 seq = 2 ) ).
    go_env->insert_test_data( lt_ur ).
    go_env->insert_test_data( lt_rule ).
    go_env->insert_test_data( lt_fld ).
  ENDMETHOD.

  METHOD field_rule_blocks_index_delete.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    given_field_rule( 'R' ).
    MODIFY ENTITIES OF zr_dh_document ENTITY IndexValue
      DELETE FROM VALUE #( ( DocId = ls_res-doc_id Fieldname = 'VENDOR' ) )
      FAILED DATA(ls_failed).
    cl_abap_unit_assert=>assert_not_initial( ls_failed ).
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    SELECT SINGLE value_c FROM zdh_index WHERE doc_id = @ls_res-doc_id AND fieldname = 'VENDOR' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = 'V1' ).
  ENDMETHOD.

  METHOD field_rule_blocks_index_create.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    given_field_rule( 'H' ).
    MODIFY ENTITIES OF zr_dh_document ENTITY Document
      CREATE BY \_Index FIELDS ( Fieldname ValueC )
      WITH VALUE #( ( DocId = ls_res-doc_id %target = VALUE #( ( %cid = 'I2' Fieldname = 'IBAN' ValueC = 'TR00' ) ) ) )
      FAILED DATA(ls_failed).
    IF ls_failed IS INITIAL.
      COMMIT ENTITIES RESPONSE OF zr_dh_document FAILED DATA(ls_cf).
      cl_abap_unit_assert=>assert_not_initial( ls_cf ).
    ENDIF.
    ROLLBACK ENTITIES.                                 "#EC CI_ROLLBACK
    SELECT COUNT( * ) FROM zdh_index WHERE doc_id = @ls_res-doc_id AND fieldname = 'IBAN' INTO @DATA(lv_count).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 0 ).
  ENDMETHOD.

  METHOD other_user_trash_blocked.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    checked_out_by_other( ls_res-doc_id ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'TRASH' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `097` table = ls_act-msgnos ).
  ENDMETHOD.

  METHOD holder_upload_releases.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'CO' )-ok ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'NEWVER' ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT SINGLE co_by, cur_ver FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(ls_doc).
    cl_abap_unit_assert=>assert_initial( ls_doc-co_by ).
    cl_abap_unit_assert=>assert_equals( act = ls_doc-cur_ver exp = 2 ).
  ENDMETHOD.

  METHOD check_in_releases.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    cl_abap_unit_assert=>assert_true( run_action( iv_doc_id = ls_res-doc_id iv_action = 'CO' )-ok ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'CI' ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT SINGLE co_by FROM zdh_doc WHERE doc_id = @ls_res-doc_id INTO @DATA(lv_by).
    cl_abap_unit_assert=>assert_initial( lv_by ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'CI' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.

  METHOD admin_force_check_in_audited.
    given_scope( ).
    DATA(ls_res) = create_doc( ).
    checked_out_by_other( ls_res-doc_id ).
    DATA(ls_act) = run_action( iv_doc_id = ls_res-doc_id iv_action = 'CI' ).
    cl_abap_unit_assert=>assert_false( ls_act-ok ).
    cl_abap_unit_assert=>assert_table_contains( line = `097` table = ls_act-msgnos ).
    zcl_dh_auth=>set_admin_double( abap_true ).
    ls_act = run_action( iv_doc_id = ls_res-doc_id iv_action = 'CI' ).
    zcl_dh_auth=>clear_admin_double( ).
    cl_abap_unit_assert=>assert_true( act = ls_act-ok msg = concat_lines_of( table = ls_act-msgnos sep = `,` ) ).
    SELECT COUNT(*) FROM zdh_audit WHERE obj_id = @ls_res-doc_id AND action = 'CO_FORCE' INTO @DATA(lv_audit).
    cl_abap_unit_assert=>assert_equals( act = lv_audit exp = 1 ).
  ENDMETHOD.
ENDCLASS.
