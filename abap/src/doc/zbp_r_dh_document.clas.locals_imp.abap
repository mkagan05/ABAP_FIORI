*"* Belge iş nesnesi işleyicileri (ZR_DH_Document)

CLASS lhc_document DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Document RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Document RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Document~setDefaults.
    METHODS validate_repo FOR VALIDATE ON SAVE
      IMPORTING keys FOR Document~validateRepo.
    METHODS validate_auth FOR VALIDATE ON SAVE
      IMPORTING keys FOR Document~validateAuth.
    METHODS validate_index FOR VALIDATE ON SAVE
      IMPORTING keys FOR Document~validateIndex.
    METHODS upload_new_version FOR MODIFY
      IMPORTING keys FOR ACTION Document~uploadNewVersion RESULT result.
    METHODS move_to_trash FOR MODIFY
      IMPORTING keys FOR ACTION Document~moveToTrash RESULT result.
    METHODS restore FOR MODIFY
      IMPORTING keys FOR ACTION Document~restore RESULT result.
    METHODS check_duplicate FOR READ
      IMPORTING keys FOR FUNCTION Document~checkDuplicate RESULT result.
ENDCLASS.

CLASS lhc_document IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Oluşturma: kullanıcının herhangi bir birim/tür için yükleme (UP) izni olmalı.
    " Birim ve türe göre kesin kontrol kaydetmede: validateAuth.
    IF requested_authorizations-%create = if_abap_behv=>mk-on.
      SELECT SINGLE @abap_true FROM zi_dh_userscope
        WHERE uname = @sy-uname AND action = 'UP'
        INTO @DATA(lv_any_upload).
      IF lv_any_upload = abap_true.
        result-%create = if_abap_behv=>auth-allowed.
      ELSE.
        result-%create = if_abap_behv=>auth-unauthorized.
        APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                        %global = if_abap_behv=>mk-on ) TO reported-document.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD get_instance_authorizations.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    " İstenen yetkilerin hepsi birlikte hesaplanır (üç sorgu).
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Doctype OrgId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs)
      FAILED failed.

    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_docs INTO DATA(ls_doc).
      DATA(lv_change) = lo_auth->can( iv_action = 'CH' iv_doctype = ls_doc-Doctype iv_org_id = ls_doc-OrgId ).
      DATA(lv_delete) = lo_auth->can( iv_action = 'DL' iv_doctype = ls_doc-Doctype iv_org_id = ls_doc-OrgId ).
      DATA(lv_upload) = lo_auth->can( iv_action = 'UP' iv_doctype = ls_doc-Doctype iv_org_id = ls_doc-OrgId ).
      APPEND VALUE #(
        %tky                     = ls_doc-%tky
        %update                  = COND #( WHEN lv_change = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %assoc-_Index            = COND #( WHEN lv_change = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %assoc-_Folders          = COND #( WHEN lv_change = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %assoc-_Objects          = COND #( WHEN lv_change = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %assoc-_Versions         = COND #( WHEN lv_upload = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-uploadNewVersion = COND #( WHEN lv_upload = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-moveToTrash      = COND #( WHEN lv_delete = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-restore          = COND #( WHEN lv_delete = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_defaults.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Doctype OrgId ConfLevel ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs)
      ENTITY Document BY \_Folders FIELDS ( FolderId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_folders).

    LOOP AT lt_docs INTO DATA(ls_doc).
      APPEND INITIAL LINE TO lt_update ASSIGNING FIELD-SYMBOL(<ls_update>).
      <ls_update>-%tky      = ls_doc-%tky.
      <ls_update>-Status    = 'A'.
      <ls_update>-CurVer    = 1.
      <ls_update>-ConfLevel = ls_doc-ConfLevel.
      <ls_update>-OrgId     = ls_doc-OrgId.
      IF <ls_update>-ConfLevel IS INITIAL.
        SELECT SINGLE conf_default FROM zdh_dtype WHERE doctype = @ls_doc-Doctype
          INTO @<ls_update>-ConfLevel.
      ENDIF.
      " Belgenin birimi verilmediyse hedef klasörün birimi (spec §15.1).
      IF <ls_update>-OrgId IS INITIAL.
        LOOP AT lt_folders INTO DATA(ls_folder) WHERE DocId = ls_doc-DocId.
          SELECT SINGLE org_id FROM zdh_folder WHERE folder_id = @ls_folder-FolderId
            INTO @<ls_update>-OrgId.
          EXIT.
        ENDLOOP.
      ENDIF.
    ENDLOOP.

    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Status CurVer ConfLevel OrgId ) WITH lt_update.
  ENDMETHOD.

  METHOD validate_repo.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_docs INTO DATA(ls_doc).
      TRY.
          SELECT SINGLE repo_id, active FROM zdh_dtype WHERE doctype = @ls_doc-Doctype
            INTO @DATA(ls_type).
          IF sy-subrc <> 0 OR ls_type-active = abap_false.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '020' iv_v1 = ls_doc-Doctype ).
          ENDIF.
          zcl_dh_config=>get_instance( )->get_repo( ls_type-repo_id ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
          APPEND VALUE #( %tky             = ls_doc-%tky
                          %msg             = lx_error
                          %element-Doctype = if_abap_behv=>mk-on ) TO reported-document.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_auth.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Doctype OrgId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_docs INTO DATA(ls_doc).
      TRY.
          lo_auth->check( iv_action = 'UP' iv_doctype = ls_doc-Doctype iv_org_id = ls_doc-OrgId ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
          APPEND VALUE #( %tky           = ls_doc-%tky
                          %msg           = lx_error
                          %element-OrgId = if_abap_behv=>mk-on ) TO reported-document.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_index.
    DATA lt_values TYPE zif_dh_types=>tt_index_values.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs)
      ENTITY Document BY \_Index FIELDS ( Fieldname ValueC ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_index).

    LOOP AT lt_docs INTO DATA(ls_doc).
      lt_values = VALUE #( FOR ls_idx IN lt_index WHERE ( DocId = ls_doc-DocId )
                           ( field = ls_idx-Fieldname value = ls_idx-ValueC ) ).
      TRY.
          zcl_dh_index_validator=>validate( iv_doctype = ls_doc-Doctype it_values = lt_values ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_doc-%tky %msg = lx_error ) TO reported-document.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD upload_new_version.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( CurVer ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT keys INTO DATA(ls_key).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_key-DocId.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_new_ver) = ls_doc-CurVer + 1.
      MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
        ENTITY Document
          CREATE BY \_Versions FIELDS ( VerNo FileName Mime Content DupReason )
            WITH VALUE #( ( %tky    = ls_key-%tky
                            %target = VALUE #( ( %cid      = |NEWVER{ sy-tabix }|
                                                 VerNo     = lv_new_ver
                                                 FileName  = ls_key-%param-FileName
                                                 Mime      = ls_key-%param-Mime
                                                 Content   = ls_key-%param-Content
                                                 DupReason = ls_key-%param-DupReason ) ) ) )
          UPDATE FIELDS ( CurVer ) WITH VALUE #( ( %tky = ls_key-%tky CurVer = lv_new_ver ) )
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported).
      APPEND LINES OF ls_failed-document TO failed-document.
      APPEND LINES OF ls_reported-document TO reported-document.
    ENDLOOP.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD move_to_trash.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    " Zaten çöpteki belge için işlem etkisizdir.
    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Status TrashedAt )
      WITH VALUE #( FOR ls_doc IN lt_docs WHERE ( Status <> 'T' )
                    ( %tky = ls_doc-%tky Status = 'T' TrashedAt = lv_now ) ).

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD restore.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_docs INTO DATA(ls_doc).
      IF ls_doc-Status <> 'T'.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '050' ) ) TO reported-document.
      ELSE.
        APPEND VALUE #( %tky = ls_doc-%tky Status = 'A' TrashedAt = 0 ) TO lt_update.
      ENDIF.
    ENDLOOP.

    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Status TrashedAt ) WITH lt_update.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD check_duplicate.
    DATA lt_values TYPE zif_dh_types=>tt_index_values.
    DATA(lo_auth) = zcl_dh_auth=>get( ).

    LOOP AT keys INTO DATA(ls_key).
      CLEAR lt_values.
      IF ls_key-%param-IndexJson IS NOT INITIAL.
        /ui2/cl_json=>deserialize( EXPORTING json = ls_key-%param-IndexJson
                                   CHANGING  data = lt_values ).
      ENDIF.
      DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype    = ls_key-%param-DocType
                                              iv_sha256     = ls_key-%param-Sha256
                                              it_values     = lt_values
                                              io_visibility = lo_auth ).
      LOOP AT lt_hits INTO DATA(ls_hit).
        APPEND VALUE #( %cid   = ls_key-%cid
                        %param = VALUE #( Kind    = ls_hit-kind
                                          Visible = ls_hit-visible
                                          DocId   = ls_hit-doc_id
                                          Title   = ls_hit-title ) ) TO result.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_version DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS set_hash FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Version~setHash.
    METHODS validate_file FOR VALIDATE ON SAVE
      IMPORTING keys FOR Version~validateFile.
    METHODS validate_duplicate FOR VALIDATE ON SAVE
      IMPORTING keys FOR Version~validateDuplicate.
ENDCLASS.

CLASS lhc_version IMPLEMENTATION.

  METHOD set_hash.
    DATA lv_now TYPE timestampl.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Version.
    GET TIME STAMP FIELD lv_now.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version FIELDS ( Content ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_versions)
      ENTITY Version BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_versions INTO DATA(ls_version).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_version-DocId.
      SELECT SINGLE repo_id FROM zdh_dtype WHERE doctype = @ls_doc-Doctype INTO @DATA(lv_repo_id).
      APPEND VALUE #( %tky       = ls_version-%tky
                      Sha256     = zcl_dh_file_rules=>sha256( ls_version-Content )
                      FileSize   = xstrlen( ls_version-Content )
                      RepoId     = lv_repo_id
                      UploadedBy = sy-uname
                      UploadedAt = lv_now ) TO lt_update.
    ENDLOOP.

    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version UPDATE FIELDS ( Sha256 FileSize RepoId UploadedBy UploadedAt ) WITH lt_update.
  ENDMETHOD.

  METHOD validate_file.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version FIELDS ( FileName FileSize ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_versions).

    LOOP AT lt_versions INTO DATA(ls_version).
      TRY.
          zcl_dh_file_rules=>check( iv_file_name = CONV #( ls_version-FileName )
                                    iv_size      = ls_version-FileSize ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_version-%tky ) TO failed-version.
          APPEND VALUE #( %tky              = ls_version-%tky
                          %msg              = lx_error
                          %element-FileName = if_abap_behv=>mk-on ) TO reported-version.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_duplicate.
    DATA lt_values TYPE zif_dh_types=>tt_index_values.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version FIELDS ( Sha256 DupReason ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_versions)
      ENTITY Version BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document BY \_Index FIELDS ( Fieldname ValueC )
      WITH VALUE #( FOR ls_d IN lt_docs ( %tky = ls_d-%tky ) )
      RESULT DATA(lt_index).

    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_versions INTO DATA(ls_version).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_version-DocId.
      lt_values = VALUE #( FOR ls_idx IN lt_index WHERE ( DocId = ls_version-DocId )
                           ( field = ls_idx-Fieldname value = ls_idx-ValueC ) ).
      DATA(lt_hits) = zcl_dh_duplicate=>find( iv_doctype    = ls_doc-Doctype
                                              iv_sha256     = ls_version-Sha256
                                              it_values     = lt_values
                                              io_visibility = lo_auth ).
      " Aynı belgenin önceki sürümleri ve kendi indeksi mükerrer sayılmaz.
      DELETE lt_hits WHERE doc_id = ls_version-DocId.
      IF lt_hits IS NOT INITIAL AND ls_version-DupReason IS INITIAL.
        APPEND VALUE #( %tky = ls_version-%tky ) TO failed-version.
        APPEND VALUE #( %tky               = ls_version-%tky
                        %msg               = zcx_dh=>create( iv_msgno = '033' )
                        %element-DupReason = if_abap_behv=>mk-on ) TO reported-version.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lhc_index DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS set_search_value FOR DETERMINE ON MODIFY
      IMPORTING keys FOR IndexValue~setSearchValue.
    METHODS validate_index_value FOR VALIDATE ON SAVE
      IMPORTING keys FOR IndexValue~validateIndexValue.
ENDCLASS.

CLASS lhc_index IMPLEMENTATION.

  METHOD set_search_value.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\IndexValue.
    DATA lv_text TYPE string.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY IndexValue FIELDS ( Fieldname ValueC ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_index)
      ENTITY IndexValue BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_index INTO DATA(ls_index).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_index-DocId.
      SELECT SINGLE ftype FROM zdh_dtfld
        WHERE doctype = @ls_doc-Doctype AND fieldname = @ls_index-Fieldname
        INTO @DATA(lv_ftype).
      lv_text = condense( ls_index-ValueC ).
      APPEND INITIAL LINE TO lt_update ASSIGNING FIELD-SYMBOL(<ls_update>).
      <ls_update>-%tky   = ls_index-%tky.
      <ls_update>-ValueS = zcl_dh_index_validator=>normalize_for_search( lv_text ).
      " Tipli kopyalar: sıralama ve aralık araması için (doğrulama ayrı yapılır).
      CASE lv_ftype.
        WHEN 'N'.
          REPLACE ALL OCCURRENCES OF `,` IN lv_text WITH `.`.
          TRY.
              <ls_update>-ValueN = lv_text.
            CATCH cx_sy_conversion_error.
              CLEAR <ls_update>-ValueN.
          ENDTRY.
        WHEN 'D'.
          FIND REGEX '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' IN lv_text.
          IF sy-subrc = 0.
            <ls_update>-ValueD = lv_text(4) && lv_text+5(2) && lv_text+8(2).
          ENDIF.
      ENDCASE.
    ENDLOOP.

    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY IndexValue UPDATE FIELDS ( ValueS ValueN ValueD ) WITH lt_update.
  ENDMETHOD.

  METHOD validate_index_value.
    " Yeni belgeler belge düzeyinde (validateIndex) doğrulanır; burada yalnız
    " var olan belgelerdeki indeks değişiklikleri.
    DATA lt_values TYPE zif_dh_types=>tt_index_values.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY IndexValue BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_docs INTO DATA(ls_doc).
      SELECT SINGLE @abap_true FROM zdh_doc WHERE doc_id = @ls_doc-DocId INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        CONTINUE.
      ENDIF.
      READ ENTITIES OF zr_dh_document IN LOCAL MODE
        ENTITY Document BY \_Index FIELDS ( Fieldname ValueC )
        WITH VALUE #( ( %tky = ls_doc-%tky ) )
        RESULT DATA(lt_index).
      lt_values = VALUE #( FOR ls_idx IN lt_index ( field = ls_idx-Fieldname value = ls_idx-ValueC ) ).
      TRY.
          zcl_dh_index_validator=>validate( iv_doctype = ls_doc-Doctype it_values = lt_values ).
        CATCH zcx_dh INTO DATA(lx_error).
          LOOP AT keys INTO DATA(ls_key) WHERE DocId = ls_doc-DocId.
            APPEND VALUE #( %tky = ls_key-%tky ) TO failed-indexvalue.
            APPEND VALUE #( %tky = ls_key-%tky %msg = lx_error ) TO reported-indexvalue.
          ENDLOOP.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.


CLASS lsc_document DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_document IMPLEMENTATION.

  METHOD save_modified.
    DATA lt_rows TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.

    " Sürümler (unmanaged save): içerik saklama yerine yazılır, tabloda yalnız kimliği kalır.
    " Saklama hatasında kayıt kaybolmasın diye içerik tabloda bekler (StorageId boş).
    LOOP AT create-version INTO DATA(ls_version).
      DATA(ls_row) = VALUE zdh_doc_ver( doc_id      = ls_version-DocId
                                        ver_no      = ls_version-VerNo
                                        file_name   = ls_version-FileName
                                        mime        = ls_version-Mime
                                        file_size   = ls_version-FileSize
                                        sha256      = ls_version-Sha256
                                        repo_id     = ls_version-RepoId
                                        content     = ls_version-Content
                                        dup_reason  = ls_version-DupReason
                                        uploaded_by = ls_version-UploadedBy
                                        uploaded_at = ls_version-UploadedAt ).
      TRY.
          ls_row-storage_id = zcl_dh_storage_factory=>get( ls_version-RepoId )->create(
                                iv_content   = ls_version-Content
                                iv_mime      = CONV #( ls_version-Mime )
                                iv_file_name = CONV #( ls_version-FileName ) ).
          CLEAR ls_row-content.
        CATCH zcx_dh INTO DATA(lx_store).
          zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_version-DocId
                             iv_action   = 'STORE_PEND' iv_detail = lx_store->get_text( ) ).
      ENDTRY.
      APPEND ls_row TO lt_rows.
      IF NOT line_exists( create-document[ DocId = ls_version-DocId ] ).
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_version-DocId
                           iv_action   = 'NEWVER' iv_detail = |{ ls_version-VerNo }| ).
      ENDIF.
    ENDLOOP.
    IF lt_rows IS NOT INITIAL.
      INSERT zdh_doc_ver FROM TABLE @lt_rows.
    ENDIF.

    LOOP AT create-document INTO DATA(ls_created).
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_created-DocId iv_action = 'CREATE' ).
    ENDLOOP.

    LOOP AT update-document INTO DATA(ls_updated) WHERE %control-Status = if_abap_behv=>mk-on.
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_updated-DocId
                         iv_action   = COND string( WHEN ls_updated-Status = 'T' THEN `TRASH` ELSE `RESTORE` ) ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
