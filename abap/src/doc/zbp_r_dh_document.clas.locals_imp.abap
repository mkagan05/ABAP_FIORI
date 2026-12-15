*"* Belge iş nesnesi işleyicileri (ZR_DH_Document)

"! Etkileşim aşamasından kayda taşınan bilgi: yöneticinin başkasının kilidini bıraktığı belgeler.
CLASS lcl_buffer DEFINITION FINAL.
  PUBLIC SECTION.
    CLASS-DATA gt_forced TYPE SORTED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
    "! Taslaktan arşivlenen belgeler (M7d Ruling 2): kayıtta otomatik akış ve ARCHIVE denetim kaydı.
    CLASS-DATA gt_archived TYPE SORTED TABLE OF zdh_uuid WITH UNIQUE KEY table_line.
ENDCLASS.

CLASS lhc_document DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Document RESULT result.
    METHODS get_instance_authorizations FOR INSTANCE AUTHORIZATION
      IMPORTING keys REQUEST requested_authorizations FOR Document RESULT result.
    METHODS set_defaults FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Document~setDefaults.
    METHODS set_title_search FOR DETERMINE ON MODIFY
      IMPORTING keys FOR Document~setTitleSearch.
    METHODS validate_repo FOR VALIDATE ON SAVE
      IMPORTING keys FOR Document~validateRepo.
    METHODS validate_auth FOR VALIDATE ON SAVE
      IMPORTING keys FOR Document~validateAuth.
    METHODS validate_index FOR VALIDATE ON SAVE
      IMPORTING keys FOR Document~validateIndex.
    "! Yeni belge yalnız A (etkin) ya da D (taslak) olabilir (170).
    METHODS validate_status FOR VALIDATE ON SAVE
      IMPORTING keys FOR Document~validateStatus.
    "! Taslak → etkin (171 taslak değilse).
    METHODS archive FOR MODIFY
      IMPORTING keys FOR ACTION Document~archive RESULT result.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR Document RESULT result ##NEEDED.
    "! Hukuki kilit (plan M8 Task 1): kurallar ZCL_DH_HOLD'da; denetim kaydı kayıtta (HOLD/UNHOLD).
    METHODS place_hold FOR MODIFY
      IMPORTING keys FOR ACTION Document~placeHold RESULT result.
    METHODS release_hold FOR MODIFY
      IMPORTING keys FOR ACTION Document~releaseHold RESULT result.
    METHODS upload_new_version FOR MODIFY
      IMPORTING keys FOR ACTION Document~uploadNewVersion RESULT result.
    "! Belge, ilk sürüm, indeks değerleri, klasör ve SAP nesnesi bağı tek eylemde. İstemci OData derin
    "! oluşturma (deep insert) yerine bunu çağırır: RAP'ta derin oluşturma 7.57'de yok.
    METHODS create_with_file FOR MODIFY
      IMPORTING keys FOR ACTION Document~createWithFile.
    METHODS move_to_trash FOR MODIFY
      IMPORTING keys FOR ACTION Document~moveToTrash RESULT result.
    METHODS purge FOR MODIFY
      IMPORTING keys FOR ACTION Document~purge.
    "! Belge bir evraka, kalite dokümanına ya da süren (R) akışa bağlı mı.
    METHODS is_linked IMPORTING iv_doc_id TYPE zdh_uuid RETURNING VALUE(rv) TYPE abap_bool.
    "! Yarım kalmış kalıcı silme: depodaki içeriği silinmiş (saklama kimliği ve içeriği boş) sürüm var mı.
    METHODS content_lost IMPORTING iv_doc_id TYPE zdh_uuid RETURNING VALUE(rv) TYPE abap_bool.
    METHODS request_purge FOR MODIFY
      IMPORTING keys FOR ACTION Document~requestPurge.
    METHODS restore FOR MODIFY
      IMPORTING keys FOR ACTION Document~restore RESULT result.
    METHODS check_duplicate FOR READ
      IMPORTING keys FOR FUNCTION Document~checkDuplicate RESULT result.
    METHODS check_out FOR MODIFY
      IMPORTING keys FOR ACTION Document~checkOut RESULT result.
    METHODS check_in FOR MODIFY
      IMPORTING keys FOR ACTION Document~checkIn RESULT result.
    METHODS decide_changes FOR MODIFY
      IMPORTING keys FOR ACTION Document~decideChanges RESULT result.
    METHODS edit_online FOR MODIFY
      IMPORTING keys FOR ACTION Document~editOnline RESULT result.
    METHODS force_save FOR MODIFY
      IMPORTING keys FOR ACTION Document~forceSave RESULT result.
    METHODS log_marked_pdf FOR MODIFY
      IMPORTING keys FOR ACTION Document~logMarkedPdf RESULT result.
ENDCLASS.

CLASS lhc_document IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Oluşturma: kullanıcının herhangi bir birim/tür için yükleme (UP) izni olmalı.
    " Birim ve türe göre kesin kontrol kaydetmede: validateAuth.
    IF requested_authorizations-%create = if_abap_behv=>mk-on
       OR requested_authorizations-%action-createWithFile = if_abap_behv=>mk-on.
      SELECT SINGLE @abap_true FROM zi_dh_userscope
        WHERE uname = @sy-uname AND action = 'UP'
        INTO @DATA(lv_any_upload).
      DATA(lv_auth) = COND #( WHEN lv_any_upload = abap_true THEN if_abap_behv=>auth-allowed
                              ELSE if_abap_behv=>auth-unauthorized ).
      IF requested_authorizations-%create = if_abap_behv=>mk-on.
        result-%create = lv_auth.
      ENDIF.
      IF requested_authorizations-%action-createWithFile = if_abap_behv=>mk-on.
        result-%action-createWithFile = lv_auth.
      ENDIF.
      IF lv_any_upload = abap_false.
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
      ENTITY Document FIELDS ( Doctype OrgId CheckedOutBy FinalLock ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs)
      FAILED failed.

    DATA(lo_auth) = zcl_dh_auth=>get( ).
    " Teslim alma (097) ve nihai kilit (129) iletisi yalnız o kuralın kapattığı bir işlem istendiyse eklenir.
    " İzinli kalan eylemde (OnlyOffice, kilit koyma, nihai kilitli belgeyi çöpe atma) hata iletisi dönmez.
    DATA(lv_asks_change) = xsdbool(
         requested_authorizations-%update = if_abap_behv=>mk-on
      OR requested_authorizations-%assoc-_Index = if_abap_behv=>mk-on
      OR requested_authorizations-%assoc-_Folders = if_abap_behv=>mk-on
      OR requested_authorizations-%assoc-_Objects = if_abap_behv=>mk-on
      OR requested_authorizations-%action-uploadNewVersion = if_abap_behv=>mk-on
      OR requested_authorizations-%action-checkOut = if_abap_behv=>mk-on
      OR requested_authorizations-%action-archive = if_abap_behv=>mk-on
      OR requested_authorizations-%action-decideChanges = if_abap_behv=>mk-on ).
    DATA(lv_asks_delete) = xsdbool(
         requested_authorizations-%action-moveToTrash = if_abap_behv=>mk-on
      OR requested_authorizations-%action-restore = if_abap_behv=>mk-on
      OR requested_authorizations-%action-requestPurge = if_abap_behv=>mk-on ).
    DATA(lv_admin) = lo_auth->is_admin( ).
    LOOP AT lt_docs INTO DATA(ls_doc).
      " Bu işlemde yaratılan belge henüz tabloda değildir; ilk sürüm, indeks, klasör ve nesne bağı yaratma
      " ile birlikte gelir. Yaratma yetkisi genel yetkide ve validateAuth'ta denetlenir; burada her şey açık
      " (boş değer = izinli). Var olan belgeye sürüm yine yalnız uploadNewVersion ile eklenir.
      SELECT SINGLE conf_level FROM zdh_doc WHERE doc_id = @ls_doc-DocId INTO @DATA(lv_conf).
      IF sy-subrc <> 0.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO result.
        CONTINUE.
      ENDIF.
      DATA(lv_read) = lo_auth->can_read( ls_doc-DocId ).
      " Değiştirme ve yeni sürüm belgeye özel "Düzenleyebilir" izniyle de açılır (plan M3 Ruling 5); silme yalnız kapsamla.
      DATA(lv_change) = lo_auth->can_doc( iv_doc_id = ls_doc-DocId iv_action = 'CH' ).
      DATA(lv_delete) = lo_auth->can( iv_action = 'DL' iv_doctype = ls_doc-Doctype iv_org_id = ls_doc-OrgId
                                         iv_conf_level = lv_conf ).
      DATA(lv_upload) = lo_auth->can_doc( iv_doc_id = ls_doc-DocId iv_action = 'UP' ).
      " Başkasının teslim aldığı belgeye yazılmaz (plan M3 Ruling 7): güncelleme, indeks/klasör/nesne
      " (bağımlı yetki), yeni sürüm ve çöpe atma kapanır; iletide teslim alan görünür.
      TRY.
          zcl_dh_checkout=>check_write( is_doc = VALUE #( co_by = ls_doc-CheckedOutBy ) iv_user = sy-uname ).
        CATCH zcx_dh INTO DATA(lx_locked).
          lv_change = abap_false.
          lv_delete = abap_false.
          lv_upload = abap_false.
          IF lv_asks_change = abap_true OR lv_asks_delete = abap_true.
            APPEND VALUE #( %tky = ls_doc-%tky %msg = lx_locked ) TO reported-document.
          ENDIF.
      ENDTRY.
      " Nihai sürümü alınmış belge kilitlidir (plan M4 Ruling 7): değiştirme, indeks, teslim alma
      " ve yeni sürüm 129; çöpe atma kapsamla açık kalır.
      IF ls_doc-FinalLock = abap_true.
        lv_change = abap_false.
        lv_upload = abap_false.
        IF lv_asks_change = abap_true.
          APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '129' ) ) TO reported-document.
        ENDIF.
      ENDIF.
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
        " Var olan belgeye sürüm yalnız uploadNewVersion ile (CurVer ile birlikte) eklenir.
        %assoc-_Versions         = if_abap_behv=>auth-unauthorized
        %action-uploadNewVersion = COND #( WHEN lv_upload = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-moveToTrash      = COND #( WHEN lv_delete = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-restore          = COND #( WHEN lv_delete = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        " Kalıcı silmede yönetici denetimi eylemde (040 iletisiyle); yönetici çöpteki her belgeyi görür ve
        " bildirim alır, görünürlüğü olmasa da silebilir. İstek silme kapsamı ister.
        %action-purge            = COND #( WHEN lv_read = abap_true OR lv_admin = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-requestPurge     = COND #( WHEN lv_delete = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-checkOut         = COND #( WHEN lv_change = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-archive          = COND #( WHEN lv_change = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        " Hukuki kilit izni (yönetici ya da APP/HOLD) ve tür kuralı eylemde (ZCL_DH_HOLD, iletiyle).
        %action-placeHold        = COND #( WHEN lv_read = abap_true OR lv_admin = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-releaseHold      = COND #( WHEN lv_read = abap_true OR lv_admin = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-decideChanges    = COND #( WHEN lv_change = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-editOnline       = COND #( WHEN lv_read = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-forceSave        = COND #( WHEN lv_read = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        %action-logMarkedPdf     = COND #( WHEN lv_read = abap_true THEN if_abap_behv=>auth-allowed
                                           ELSE if_abap_behv=>auth-unauthorized )
        " Teslim et kuralları (sahibi ya da yönetici) eylemde denetlenir.
        %action-checkIn          = if_abap_behv=>auth-allowed ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD set_defaults.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Doctype OrgId ConfLevel Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs)
      ENTITY Document BY \_Folders FIELDS ( FolderId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_folders).

    LOOP AT lt_docs INTO DATA(ls_doc).
      APPEND INITIAL LINE TO lt_update ASSIGNING FIELD-SYMBOL(<ls_update>).
      <ls_update>-%tky      = ls_doc-%tky.
      " Taslak (D) olarak oluşturulabilir; boşsa etkin. Başka değer validateStatus'ta 170.
      <ls_update>-Status    = COND #( WHEN ls_doc-Status IS INITIAL THEN 'A' ELSE ls_doc-Status ).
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

  METHOD set_title_search.
    " Başlık araması indeksle aynı Türkçe büyük harf kuralıyla (veritabanı upper( ) i/İ'yi bilmez).
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Title ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( TitleSearch )
      WITH VALUE #( FOR ls_doc IN lt_docs
                    ( %tky        = ls_doc-%tky
                      TitleSearch = zcl_dh_index_validator=>normalize_for_search( CONV #( ls_doc-Title ) ) ) ).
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

  METHOD create_with_file.
    DATA lt_values TYPE zif_dh_types=>tt_index_values.
    DATA lt_index TYPE TABLE FOR CREATE zr_dh_document\\Document\_Index.
    DATA lt_folders TYPE TABLE FOR CREATE zr_dh_document\\Document\_Folders.
    DATA lt_objects TYPE TABLE FOR CREATE zr_dh_document\\Document\_Objects.

    LOOP AT keys INTO DATA(ls_key).
      CLEAR: lt_values, lt_index, lt_folders, lt_objects.
      " IndexJson: [{"field":"VENDOR","value":"V100"}, ...] (checkDuplicate ile aynı biçim).
      IF ls_key-%param-IndexJson IS NOT INITIAL.
        /ui2/cl_json=>deserialize( EXPORTING json = ls_key-%param-IndexJson
                                   CHANGING  data = lt_values ).
      ENDIF.
      IF lt_values IS NOT INITIAL.
        lt_index = VALUE #( ( %cid_ref = ls_key-%cid
                              %target  = VALUE #( FOR ls_value IN lt_values INDEX INTO lv_pos
                                                  ( %cid      = |{ ls_key-%cid }_I{ lv_pos }|
                                                    Fieldname = ls_value-field
                                                    ValueC    = ls_value-value ) ) ) ).
      ENDIF.
      IF ls_key-%param-FolderId IS NOT INITIAL.
        lt_folders = VALUE #( ( %cid_ref = ls_key-%cid
                                %target  = VALUE #( ( %cid     = |{ ls_key-%cid }_F|
                                                      FolderId = ls_key-%param-FolderId ) ) ) ).
      ENDIF.
      IF ls_key-%param-BoType IS NOT INITIAL AND ls_key-%param-BoKey IS NOT INITIAL.
        lt_objects = VALUE #( ( %cid_ref = ls_key-%cid
                                %target  = VALUE #( ( %cid   = |{ ls_key-%cid }_O|
                                                      BoType = ls_key-%param-BoType
                                                      BoKey  = ls_key-%param-BoKey ) ) ) ).
      ENDIF.
      " Belirleyiciler (varsayılanlar, özet, arama değeri) ve kayıttaki doğrulamalar yaratma ile aynı çalışır.
      MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
        ENTITY Document
          CREATE FIELDS ( Doctype Title OrgId ConfLevel Status )
            WITH VALUE #( ( %cid      = ls_key-%cid
                            Doctype   = ls_key-%param-Doctype
                            Title     = ls_key-%param-Title
                            OrgId     = ls_key-%param-OrgId
                            ConfLevel = ls_key-%param-ConfLevel
                            Status    = ls_key-%param-Status ) )
          CREATE BY \_Versions FIELDS ( VerNo FileName Mime Content DupReason )
            WITH VALUE #( ( %cid_ref = ls_key-%cid
                            %target  = VALUE #( ( %cid      = |{ ls_key-%cid }_V|
                                                  VerNo     = 1
                                                  FileName  = ls_key-%param-FileName
                                                  Mime      = ls_key-%param-Mime
                                                  Content   = ls_key-%param-Content
                                                  DupReason = ls_key-%param-DupReason ) ) ) )
          CREATE BY \_Index FIELDS ( Fieldname ValueC ) WITH lt_index
          CREATE BY \_Folders FIELDS ( FolderId ) WITH lt_folders
          CREATE BY \_Objects FIELDS ( BoType BoKey ) WITH lt_objects
        MAPPED DATA(ls_mapped)
        FAILED DATA(ls_failed)
        REPORTED DATA(ls_reported).
      APPEND LINES OF ls_reported-document TO reported-document.
      IF ls_failed IS NOT INITIAL.
        APPEND VALUE #( %cid = ls_key-%cid ) TO failed-document.
        CONTINUE.
      ENDIF.
      APPEND LINES OF ls_mapped-document TO mapped-document.
    ENDLOOP.
  ENDMETHOD.

  METHOD upload_new_version.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( CurVer CheckedOutBy ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT keys INTO DATA(ls_key).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_key-DocId.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      " Teslim alanın yüklediği sürüm kilidi kaldırır (Teslim et).
      IF ls_doc-CheckedOutBy = sy-uname.
        MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
          ENTITY Document UPDATE FIELDS ( CheckedOutBy CheckedOutAt )
          WITH VALUE #( ( %tky = ls_key-%tky CheckedOutBy = space CheckedOutAt = 0 ) ).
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

  METHOD decide_changes.
    DATA lv_now TYPE timestampl.
    DATA lt_ids TYPE string_table.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( CurVer ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT keys INTO DATA(ls_key).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_key-DocId.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      SPLIT ls_key-%param-Ids AT ',' INTO TABLE lt_ids.
      lt_ids = VALUE #( FOR lv_raw IN lt_ids ( condense( lv_raw ) ) ).
      DELETE lt_ids WHERE table_line IS INITIAL.
      TRY.
          SELECT SINGLE file_name, mime FROM zdh_doc_ver
            WHERE doc_id = @ls_doc-DocId AND ver_no = @ls_doc-CurVer INTO @DATA(ls_ver).
          IF ls_ver-file_name NP '*.docx'.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '134' ).
          ENDIF.
          IF zcl_dh_version=>is_editing( iv_doc = ls_doc-DocId iv_now = lv_now ) = abap_true.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '128' ).
          ENDIF.
          " Değişiklik kimlikleri sürüme bağlıdır (OnlyOffice kaydı w:id'leri yeniden numaralar).
          IF ls_key-%param-VerNo IS NOT INITIAL AND ls_key-%param-VerNo <> ls_doc-CurVer.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = |v{ ls_key-%param-VerNo }| ).
          ENDIF.
          DATA(lv_file) = zcl_dh_version=>content( iv_doc = ls_doc-DocId iv_ver = ls_doc-CurVer ).
          DATA(lv_count) = COND i( WHEN lt_ids IS INITIAL THEN zcl_dh_docx=>count( lv_file ) ELSE lines( lt_ids ) ).
          DATA(lv_new) = zcl_dh_docx=>decide( iv_file = lv_file it_ids = lt_ids iv_accept = ls_key-%param-Accept ).
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx ) TO reported-document.
          CONTINUE.
      ENDTRY.
      " Not: "<n> değişiklik kabul edildi" + kullanıcının notu; etiket kaydetmede (zcl_dh_version).
      DATA(lv_note) = |{ lv_count } değişiklik { COND string( WHEN ls_key-%param-Accept = abap_true
                                                               THEN `kabul edildi` ELSE `reddedildi` ) }|.
      IF ls_key-%param-Note IS NOT INITIAL.
        lv_note = |{ lv_note } · { ls_key-%param-Note }|.
      ENDIF.
      DATA(lv_new_ver) = ls_doc-CurVer + 1.
      MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
        ENTITY Document
          CREATE BY \_Versions FIELDS ( VerNo FileName Mime Content Note )
            WITH VALUE #( ( %tky    = ls_key-%tky
                            %target = VALUE #( ( %cid     = |DECIDE{ sy-tabix }|
                                                 VerNo    = lv_new_ver
                                                 FileName = ls_ver-file_name
                                                 Mime     = ls_ver-mime
                                                 Content  = lv_new
                                                 Note     = lv_note ) ) ) )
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

  METHOD edit_online.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          DATA(ls_open) = zcl_dh_oo=>open( iv_doc  = ls_key-DocId
                                           iv_mode = COND #( WHEN ls_key-%param-EditMode IS INITIAL THEN 'T'
                                                             ELSE ls_key-%param-EditMode )
                                           iv_user = sy-uname
                                           iv_now  = lv_now ).
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx ) TO reported-document.
          CONTINUE.
      ENDTRY.
      " İlk açan teslim alır (plan M4 Ruling 4); oturum satırı ayrı bağlantıda hemen yazılır ki
      " Document Server dosyayı hemen indirebilsin.
      IF ls_open-check_out = abap_true.
        MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
          ENTITY Document UPDATE FIELDS ( CheckedOutBy CheckedOutAt )
          WITH VALUE #( ( %tky = ls_key-%tky CheckedOutBy = sy-uname CheckedOutAt = lv_now ) ).
      ENDIF.
      zcl_dh_oo=>persist( is_open = ls_open iv_separate = abap_true ).
      APPEND VALUE #( %tky   = ls_key-%tky
                      %param = VALUE #( Config    = ls_open-config
                                        ApiUrl    = ls_open-api_url
                                        SessionId = ls_open-session-sess_id ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

  METHOD force_save.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          IF zcl_dh_auth=>get( )->can_doc( iv_doc_id = ls_key-DocId iv_action = 'CH' ) = abap_false.
            RAISE EXCEPTION zcx_dh=>create( iv_msgno = '040' ).
          ENDIF.
          zcl_dh_oo=>force_save( iv_doc = ls_key-DocId iv_now = lv_now ).
        CATCH zcx_dh INTO DATA(lx).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx ) TO reported-document.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD log_marked_pdf.
    " İşaretli PDF istemcide üretilir (plan M4 Ruling 2); indirme erişim günlüğüne MPDF olarak yazılır.
    LOOP AT keys INTO DATA(ls_key).
      SELECT SINGLE @abap_true FROM zdh_doc_ver
        WHERE doc_id = @ls_key-DocId AND ver_no = @ls_key-%param-VerNo INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_key-%tky
                        %msg = zcx_dh=>create( iv_msgno = '133' iv_v1 = |{ ls_key-%param-VerNo }| ) ) TO reported-document.
        CONTINUE.
      ENDIF.
      zcl_dh_audit=>log_access_committed( iv_doc_id = ls_key-DocId iv_ver_no = ls_key-%param-VerNo iv_action = `MPDF` ).
      CLEAR lv_exists.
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
      ENTITY Document FIELDS ( Status Hold ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    " Hukuki kilit altındaki belge çöpe atılamaz (M8, 172).
    LOOP AT lt_docs INTO DATA(ls_held) WHERE Hold = abap_true.
      APPEND VALUE #( %tky = ls_held-%tky ) TO failed-document.
      APPEND VALUE #( %tky = ls_held-%tky %msg = zcx_dh=>create( iv_msgno = '172' ) ) TO reported-document.
    ENDLOOP.

    " Zaten çöpteki (T) ya da silinmekte olan (X) belge için işlem etkisizdir. Önceki durum saklanır:
    " geri yükleme taslağı taslak, etkin belgeyi etkin bırakır.
    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Status StatusPrev TrashedAt )
      WITH VALUE #( FOR ls_doc IN lt_docs WHERE ( Status <> 'T' AND Status <> 'X' AND Hold = abap_false )
                    ( %tky = ls_doc-%tky Status = 'T' StatusPrev = ls_doc-Status TrashedAt = lv_now ) ).

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD purge.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status Hold ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    LOOP AT lt_docs INTO DATA(ls_doc).
      " X: önceki bir silme kayıtta yarım kaldıysa yeniden denenebilir.
      IF lv_admin = abap_false.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-document.
      ELSEIF ls_doc-Status <> 'T' AND ls_doc-Status <> 'X'.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '157' ) ) TO reported-document.
      ELSEIF ls_doc-Hold = abap_true.
        " Hukuki kilit altındaki belge kalıcı silinemez (M8).
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '172' ) ) TO reported-document.
      ELSEIF is_linked( ls_doc-DocId ) = abap_true.
        " Evrak, kalite dokümanı ya da süren akış belgeye bağlıysa silinmez; önce bağ kaldırılır.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '158' ) ) TO reported-document.
      ELSE.
        APPEND VALUE #( %tky = ls_doc-%tky Status = 'X' ) TO lt_update.
      ENDIF.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Status ) WITH lt_update.
  ENDMETHOD.

  METHOD content_lost.
    " Saklama kimliği boş sürüm ya depoya yazılamamış (içerik tabloda bekler) ya da kalıcı silmede silinmiştir.
    SELECT content FROM zdh_doc_ver WHERE doc_id = @iv_doc_id AND storage_id = @space INTO TABLE @DATA(lt_blank).
    LOOP AT lt_blank TRANSPORTING NO FIELDS WHERE content IS INITIAL.
      rv = abap_true.
      RETURN.
    ENDLOOP.
  ENDMETHOD.

  METHOD is_linked.
    SELECT SINGLE @abap_true FROM zdh_reg_doc WHERE doc_id = @iv_doc_id INTO @rv.
    IF rv = abap_false.
      SELECT SINGLE @abap_true FROM zdh_qdoc WHERE doc_id = @iv_doc_id INTO @rv.
    ENDIF.
    IF rv = abap_false.
      SELECT SINGLE @abap_true FROM zdh_wf_inst WHERE doc_id = @iv_doc_id AND status = 'R' INTO @rv.
    ENDIF.
  ENDMETHOD.

  METHOD request_purge.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status Hold ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    LOOP AT lt_docs INTO DATA(ls_doc).
      IF ls_doc-Status <> 'T'.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '157' ) ) TO reported-document.
      ELSEIF ls_doc-Hold = abap_true.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '172' ) ) TO reported-document.
      ELSE.
        zcl_dh_trash=>request_purge( ls_doc-DocId ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_status.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    LOOP AT lt_docs INTO DATA(ls_doc) WHERE Status <> 'A' AND Status <> 'D'.
      APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
      APPEND VALUE #( %tky            = ls_doc-%tky
                      %msg            = zcx_dh=>create( iv_msgno = '170' )
                      %element-Status = if_abap_behv=>mk-on ) TO reported-document.
    ENDLOOP.
  ENDMETHOD.

  METHOD archive.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    LOOP AT lt_docs INTO DATA(ls_doc).
      IF ls_doc-Status <> 'D'.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '171' ) ) TO reported-document.
      ELSE.
        APPEND VALUE #( %tky = ls_doc-%tky Status = 'A' ) TO lt_update.
        INSERT ls_doc-DocId INTO TABLE lcl_buffer=>gt_archived.
      ENDIF.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Status ) WITH lt_update.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD get_instance_features.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status Hold ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    result = VALUE #( FOR ls_doc IN lt_docs
                      ( %tky                = ls_doc-%tky
                        %action-archive     = COND #( WHEN ls_doc-Status = 'D' THEN if_abap_behv=>fc-o-enabled
                                                      ELSE if_abap_behv=>fc-o-disabled )
                        %action-placeHold   = COND #( WHEN ls_doc-Hold = abap_false THEN if_abap_behv=>fc-o-enabled
                                                      ELSE if_abap_behv=>fc-o-disabled )
                        %action-releaseHold = COND #( WHEN ls_doc-Hold = abap_true THEN if_abap_behv=>fc-o-enabled
                                                      ELSE if_abap_behv=>fc-o-disabled ) ) ).
  ENDMETHOD.

  METHOD place_hold.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_hold=>check_place( iv_doc = ls_key-DocId iv_reason = ls_key-%param-Reason ).
          APPEND VALUE #( %tky = ls_key-%tky Hold = abap_true HoldReason = ls_key-%param-Reason
                          HoldBy = sy-uname HoldAt = lv_now ) TO lt_update.
        CATCH zcx_dh INTO DATA(lx_place).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_place ) TO reported-document.
      ENDTRY.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Hold HoldReason HoldBy HoldAt ) WITH lt_update.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  "! Kilit kaldırılır; son gerekçe, kişi ve zaman kaldırmanınkidir (denetim kaydında ikisi de durur).
  METHOD release_hold.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    LOOP AT keys INTO DATA(ls_key).
      TRY.
          zcl_dh_hold=>check_release( iv_doc = ls_key-DocId iv_reason = ls_key-%param-Reason ).
          APPEND VALUE #( %tky = ls_key-%tky Hold = abap_false HoldReason = ls_key-%param-Reason
                          HoldBy = sy-uname HoldAt = lv_now ) TO lt_update.
        CATCH zcx_dh INTO DATA(lx_release).
          APPEND VALUE #( %tky = ls_key-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_key-%tky %msg = lx_release ) TO reported-document.
      ENDTRY.
    ENDLOOP.
    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Hold HoldReason HoldBy HoldAt ) WITH lt_update.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD restore.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Document.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( Status StatusPrev ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_docs INTO DATA(ls_doc).
      IF ls_doc-Status <> 'T' AND ls_doc-Status <> 'X'.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '050' ) ) TO reported-document.
      ELSEIF content_lost( ls_doc-DocId ) = abap_true.
        " Kalıcı silme yarıda kalmış (PURGE_ERR): silinmiş sürümler boş dosya olarak açılırdı. Yalnız yeniden silinir.
        APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
        APPEND VALUE #( %tky = ls_doc-%tky %msg = zcx_dh=>create( iv_msgno = '176' ) ) TO reported-document.
      ELSE.
        " Taslak taslak olarak döner: etkinleşmesi yalnız "arşivle" ile olur (tür akışı orada başlar).
        APPEND VALUE #( %tky       = ls_doc-%tky
                        Status     = COND #( WHEN ls_doc-StatusPrev = 'D' THEN 'D' ELSE 'A' )
                        StatusPrev = ''
                        TrashedAt  = 0 ) TO lt_update.
      ENDIF.
    ENDLOOP.

    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document UPDATE FIELDS ( Status StatusPrev TrashedAt ) WITH lt_update.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD check_out.
    DATA lv_now TYPE timestampl.
    GET TIME STAMP FIELD lv_now.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( CheckedOutBy ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    LOOP AT lt_docs INTO DATA(ls_doc).
      TRY.
          DATA(ls_new) = zcl_dh_checkout=>check_out( is_doc  = VALUE #( co_by = ls_doc-CheckedOutBy )
                                                     iv_user = sy-uname
                                                     iv_now  = lv_now ).
          MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
            ENTITY Document UPDATE FIELDS ( CheckedOutBy CheckedOutAt )
            WITH VALUE #( ( %tky = ls_doc-%tky CheckedOutBy = ls_new-co_by CheckedOutAt = ls_new-co_at ) ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_doc-%tky %msg = lx_error ) TO reported-document.
      ENDTRY.
    ENDLOOP.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document ALL FIELDS WITH CORRESPONDING #( keys )
      RESULT DATA(lt_result).
    result = VALUE #( FOR ls_res IN lt_result ( %tky = ls_res-%tky %param = ls_res ) ).
  ENDMETHOD.

  METHOD check_in.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Document FIELDS ( CheckedOutBy ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    LOOP AT lt_docs INTO DATA(ls_doc).
      TRY.
          DATA(ls_res_in) = zcl_dh_checkout=>check_in( is_doc      = VALUE #( co_by = ls_doc-CheckedOutBy )
                                                       iv_user     = sy-uname
                                                       iv_is_admin = lv_admin ).
          IF ls_res_in-forced = abap_true.
            INSERT ls_doc-DocId INTO TABLE lcl_buffer=>gt_forced.
          ENDIF.
          MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
            ENTITY Document UPDATE FIELDS ( CheckedOutBy CheckedOutAt )
            WITH VALUE #( ( %tky = ls_doc-%tky CheckedOutBy = space CheckedOutAt = 0 ) ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_doc-%tky ) TO failed-document.
          APPEND VALUE #( %tky = ls_doc-%tky %msg = lx_error ) TO reported-document.
      ENDTRY.
    ENDLOOP.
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
    METHODS validate_ver_no FOR VALIDATE ON SAVE
      IMPORTING keys FOR Version~validateVerNo.
ENDCLASS.

CLASS lhc_version IMPLEMENTATION.

  METHOD set_hash.
    DATA lv_now TYPE timestampl.
    DATA lt_update TYPE TABLE FOR UPDATE zr_dh_document\\Version.
    GET TIME STAMP FIELD lv_now.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version FIELDS ( FileName Content ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_versions)
      ENTITY Version BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_versions INTO DATA(ls_version).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_version-DocId.
      SELECT SINGLE repo_id FROM zdh_dtype WHERE doctype = @ls_doc-Doctype INTO @DATA(lv_repo_id).
      " MIME istemciden alınmaz: içerik indirilirken bu tipte sunulur (saklı XSS).
      APPEND VALUE #( %tky       = ls_version-%tky
                      Mime       = zcl_dh_file_rules=>mime_for( CONV #( ls_version-FileName ) )
                      Sha256     = zcl_dh_file_rules=>sha256( ls_version-Content )
                      FileSize   = xstrlen( ls_version-Content )
                      RepoId     = lv_repo_id
                      UploadedBy = sy-uname
                      UploadedAt = lv_now ) TO lt_update.
    ENDLOOP.

    MODIFY ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version UPDATE FIELDS ( Mime Sha256 FileSize RepoId UploadedBy UploadedAt ) WITH lt_update.
  ENDMETHOD.

  METHOD validate_file.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version FIELDS ( FileName FileSize ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_versions)
      ENTITY Version BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_versions INTO DATA(ls_version).
      READ TABLE lt_docs INTO DATA(ls_doc) WITH KEY DocId = ls_version-DocId.
      IF sy-subrc <> 0.
        CLEAR ls_doc.
      ENDIF.
      TRY.
          " Belge türünün biçim ve boyut sınırı doluysa genel ayarın yerine geçer (M7c).
          zcl_dh_file_rules=>check( iv_file_name = CONV #( ls_version-FileName )
                                    iv_size      = ls_version-FileSize
                                    iv_doctype   = ls_doc-Doctype ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( %tky = ls_version-%tky ) TO failed-version.
          APPEND VALUE #( %tky              = ls_version-%tky
                          %msg              = lx_error
                          %element-FileName = if_abap_behv=>mk-on ) TO reported-version.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_ver_no.
    " Beklenen numara: yeni belgede 1, var olanda veritabanındaki CurVer + 1
    " (kaydetme fazından önce tablo henüz eski değeri taşır).
    DATA lv_expected TYPE i.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY Version FIELDS ( VerNo ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_versions).

    LOOP AT lt_versions INTO DATA(ls_version).
      SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @ls_version-DocId INTO @DATA(lv_db_ver).
      lv_expected = COND #( WHEN sy-subrc = 0 THEN lv_db_ver + 1 ELSE 1 ).
      IF ls_version-VerNo = lv_expected.
        CONTINUE.
      ENDIF.
      APPEND VALUE #( %tky = ls_version-%tky ) TO failed-version.
      APPEND VALUE #( %tky           = ls_version-%tky
                      %msg           = zcx_dh=>create( iv_msgno = '034' iv_v1 = lv_expected )
                      %element-VerNo = if_abap_behv=>mk-on ) TO reported-version.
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
    METHODS validate_index_rule FOR VALIDATE ON SAVE
      IMPORTING keys FOR IndexValue~validateIndexRule.
    METHODS get_instance_features FOR INSTANCE FEATURES
      IMPORTING keys REQUEST requested_features FOR IndexValue RESULT result ##NEEDED.
ENDCLASS.

CLASS lhc_index IMPLEMENTATION.

  METHOD get_instance_features.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY IndexValue FIELDS ( Doctype Fieldname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_index).
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_index INTO DATA(ls_index).
      DATA(lv_free) = xsdbool( lo_auth->field_rule( iv_doctype = ls_index-Doctype
                                                    iv_field   = ls_index-Fieldname ) IS INITIAL ).
      APPEND VALUE #( %tky          = ls_index-%tky
                      %field-ValueC = COND #( WHEN lv_free = abap_true THEN if_abap_behv=>fc-f-unrestricted
                                                                       ELSE if_abap_behv=>fc-f-read_only )
                      %delete       = COND #( WHEN lv_free = abap_true THEN if_abap_behv=>fc-o-enabled
                                                                       ELSE if_abap_behv=>fc-o-disabled ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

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
      <ls_update>-ValueStr = zcl_dh_index_validator=>normalize_for_search( lv_text ).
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
      ENTITY IndexValue UPDATE FIELDS ( ValueStr ValueN ValueD ) WITH lt_update.
  ENDMETHOD.

  METHOD validate_index_rule.
    " Var olan belgeye, kişinin rollerinde alan kuralı (R/M/H) olan alan eklenemez. Yeni belgenin
    " ilk değerleri serbesttir (belgeyi yaratan girer).
    " Tür üstten okunur: yeni indeks satırı yalnız tampondadır, görünümün birleştirmeyle gelen Doctype alanı boştur.
    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY IndexValue FIELDS ( Fieldname ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_index)
      ENTITY IndexValue BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).
    DATA(lo_auth) = zcl_dh_auth=>get( ).
    LOOP AT lt_index INTO DATA(ls_index).
      SELECT SINGLE @abap_true FROM zdh_doc WHERE doc_id = @ls_index-DocId INTO @DATA(lv_exists) ##NEEDED.
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      DATA(lv_doctype) = VALUE zdh_doctype( lt_docs[ DocId = ls_index-DocId ]-Doctype OPTIONAL ).
      IF lo_auth->field_rule( iv_doctype = lv_doctype iv_field = ls_index-Fieldname ) IS NOT INITIAL.
        APPEND VALUE #( %tky = ls_index-%tky ) TO failed-indexvalue.
        APPEND VALUE #( %tky = ls_index-%tky %msg = zcx_dh=>create( iv_msgno = '040' ) ) TO reported-indexvalue.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD validate_index_value.
    " Yeni belgeler belge düzeyinde (validateIndex) doğrulanır; burada yalnız
    " var olan belgelerdeki indeks değişiklikleri.
    DATA lt_values TYPE zif_dh_types=>tt_index_values.

    READ ENTITIES OF zr_dh_document IN LOCAL MODE
      ENTITY IndexValue BY \_Document FIELDS ( Doctype ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_docs).

    LOOP AT lt_docs INTO DATA(ls_doc).
      SELECT SINGLE @abap_true FROM zdh_doc WHERE doc_id = @ls_doc-DocId INTO @DATA(lv_exists) ##NEEDED.
      IF sy-subrc <> 0.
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


CLASS lhc_docfolder DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    "! Belgeyi klasöre koymak klasörün kökünde U (belge ekle) izni ister (166, M7d Ruling 7).
    METHODS validate_folder FOR VALIDATE ON SAVE
      IMPORTING keys FOR DocFolder~validateFolder.
ENDCLASS.

CLASS lhc_docfolder IMPLEMENTATION.
  METHOD validate_folder.
    LOOP AT keys INTO DATA(ls_key).
      IF zcl_dh_cab_auth=>allowed( iv_folder = ls_key-FolderId iv_code = 'U' ) = abap_false.
        SELECT SINGLE Text FROM zi_dh_foldertext WHERE FolderId = @ls_key-FolderId INTO @DATA(lv_name).
        APPEND VALUE #( %tky = ls_key-%tky ) TO failed-docfolder.
        APPEND VALUE #( %tky = ls_key-%tky
                        %msg = zcx_dh=>create( iv_msgno = '166' iv_v1 = lv_name ) ) TO reported-docfolder.
      ENDIF.
      CLEAR lv_name.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.

CLASS lsc_document DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
    METHODS cleanup REDEFINITION.
    METHODS cleanup_finalize REDEFINITION.
  PRIVATE SECTION.
    "! Kalıcı silme: içerik depodan (silinen sürümün STORAGE_ID'si boşaltılır), sonra belge ve bağlı
    "! satırlar. İçerik silinemezse belge çöpe (T) döner, denetimde PURGE_ERR.
    METHODS purge_doc IMPORTING iv_doc_id TYPE zdh_uuid.
    METHODS dup_detail
      IMPORTING iv_text          TYPE string
                iv_reason        TYPE csequence
      RETURNING VALUE(rv_detail) TYPE string.
ENDCLASS.

CLASS lsc_document IMPLEMENTATION.

  METHOD save_modified.
    DATA lt_rows TYPE STANDARD TABLE OF zdh_doc_ver WITH EMPTY KEY.
    DATA lt_arch_index TYPE zcl_dh_wf_engine=>tt_index.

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
                                        uploaded_at = ls_version-UploadedAt
                                        ver_label   = ls_version-VerLabel
                                        is_interim  = ls_version-IsInterim
                                        is_locked   = ls_version-IsLocked
                                        note        = ls_version-Note ).
      " Etiket (plan M4 Ruling 7): ilk sürüm v1.0; sonrakiler akışa göre ana ya da ara sürüm.
      " Etiketi önceden belirlenmiş sürüm (OnlyOffice kaydı, değişiklik kararı) olduğu gibi yazılır.
      IF ls_row-ver_label IS INITIAL.
        IF line_exists( create-document[ DocId = ls_version-DocId ] ).
          ls_row-ver_label = 'v1.0'.
        ELSE.
          DATA(ls_label) = zcl_dh_version=>next_label( ls_version-DocId ).
          ls_row-ver_label  = ls_label-label.
          ls_row-is_interim = ls_label-interim.
        ENDIF.
      ENDIF.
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
                           iv_action   = 'NEWVER'
                           iv_detail   = dup_detail( iv_text = |{ ls_version-VerNo }| iv_reason = ls_version-DupReason ) ).
      ENDIF.
    ENDLOOP.
    IF lt_rows IS NOT INITIAL.
      INSERT zdh_doc_ver FROM TABLE @lt_rows.
    ENDIF.

    LOOP AT create-document INTO DATA(ls_created).
      " Mükerrer gerekçesi denetim kaydında da durur (sürüm satırı silinse bile iz kalır).
      DATA(lv_reason) = VALUE #( create-version[ DocId = ls_created-DocId ]-DupReason OPTIONAL ).
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_created-DocId iv_action = 'CREATE'
                         iv_detail   = dup_detail( iv_text = `` iv_reason = lv_reason ) ).
    ENDLOOP.

    " Belge türünün akışı otomatik başlıyorsa (WF_START = A) motor çağrılır (M2 Ruling 5). Belge ve
    " indeks satırları bu LUW'da yazıldığından motor değerleri tablodan değil buradan alır.
    LOOP AT create-document INTO DATA(ls_flow_doc) WHERE Status <> 'D'.
      TRY.
          zcl_dh_wf_engine=>auto_start(
            is_doc   = VALUE #( doc_id     = ls_flow_doc-DocId
                                doctype    = ls_flow_doc-Doctype
                                title      = ls_flow_doc-Title
                                org_id     = ls_flow_doc-OrgId
                                conf_level = ls_flow_doc-ConfLevel
                                status     = ls_flow_doc-Status )
            it_index = VALUE #( FOR i IN create-indexvalue WHERE ( DocId = ls_flow_doc-DocId )
                                ( doc_id    = i-DocId
                                  fieldname = i-Fieldname
                                  value_c   = i-ValueC
                                  value_n   = i-ValueN
                                  value_d   = i-ValueD ) ) ).
        CATCH zcx_dh INTO DATA(lx_flow).
          " Akış başlatılamadı (yayında sürüm yok, tür bağlı değil): belge yine kaydedilir, iz kalır.
          zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_flow_doc-DocId
                             iv_action   = 'WF_ERR' iv_detail = lx_flow->get_text( ) ).
      ENDTRY.
    ENDLOOP.

    LOOP AT update-document INTO DATA(ls_updated).
      IF ls_updated-%control-Hold = if_abap_behv=>mk-on.
        " Hukuki kilit koyma/kaldırma (M8): gerekçe ayrıntıda.
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_updated-DocId
                           iv_action   = COND string( WHEN ls_updated-Hold = abap_true THEN `HOLD` ELSE `UNHOLD` )
                           iv_detail   = condense( CONV string( ls_updated-HoldReason ) ) ).
      ENDIF.
      IF ls_updated-%control-Status = if_abap_behv=>mk-on AND ls_updated-Status = 'X'.
        purge_doc( ls_updated-DocId ).
        CONTINUE.
      ENDIF.
      IF ls_updated-%control-Status = if_abap_behv=>mk-on
         AND line_exists( lcl_buffer=>gt_archived[ table_line = ls_updated-DocId ] ).
        " Taslak arşivlendi: tür akışı otomatikse şimdi başlar (oluşturmada başlamamıştı).
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_updated-DocId iv_action = 'ARCHIVE' ).
        SELECT SINGLE * FROM zdh_doc WHERE doc_id = @ls_updated-DocId INTO @DATA(ls_arch_doc).
        ls_arch_doc-status = 'A'.
        SELECT doc_id, fieldname, value_c, value_n, value_d FROM zdh_index
          WHERE doc_id = @ls_updated-DocId INTO CORRESPONDING FIELDS OF TABLE @lt_arch_index.
        TRY.
            zcl_dh_wf_engine=>auto_start( is_doc = ls_arch_doc it_index = lt_arch_index ).
          CATCH zcx_dh INTO DATA(lx_arch_flow).
            zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_updated-DocId
                               iv_action   = 'WF_ERR' iv_detail = lx_arch_flow->get_text( ) ).
        ENDTRY.
      ELSEIF ls_updated-%control-Status = if_abap_behv=>mk-on.
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_updated-DocId
                           iv_action   = COND string( WHEN ls_updated-Status = 'T' THEN `TRASH` ELSE `RESTORE` ) ).
      ENDIF.
      IF ls_updated-%control-CheckedOutBy = if_abap_behv=>mk-on.
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_updated-DocId
                           iv_action   = COND string( WHEN ls_updated-CheckedOutBy IS NOT INITIAL THEN `CO`
                                                      WHEN line_exists( lcl_buffer=>gt_forced[ table_line = ls_updated-DocId ] )
                                                      THEN `CO_FORCE`
                                                      ELSE `CI` ) ).
      ENDIF.
      " Kullanıcı düzenlemesi (başlık). CurVer/TrashedAt eylemlerin kendi kaydıyla gider.
      IF ls_updated-%control-Title = if_abap_behv=>mk-on.
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_updated-DocId
                           iv_action   = 'UPDATE' iv_detail = |Title={ ls_updated-Title }| ).
      ENDIF.
    ENDLOOP.

    " İndeks ve klasör bağı değişiklikleri (yeni belgeninkiler CREATE kaydına dahildir).
    LOOP AT create-indexvalue INTO DATA(ls_idx_c).
      IF line_exists( create-document[ DocId = ls_idx_c-DocId ] ).
        CONTINUE.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_idx_c-DocId
                         iv_action   = 'INDEX_ADD' iv_detail = |{ ls_idx_c-Fieldname }={ ls_idx_c-ValueC }| ).
    ENDLOOP.
    LOOP AT update-indexvalue INTO DATA(ls_idx_u).
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_idx_u-DocId
                         iv_action   = 'INDEX_CHG' iv_detail = |{ ls_idx_u-Fieldname }={ ls_idx_u-ValueC }| ).
    ENDLOOP.
    LOOP AT delete-indexvalue INTO DATA(ls_idx_d).
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_idx_d-DocId
                         iv_action   = 'INDEX_DEL' iv_detail = |{ ls_idx_d-Fieldname }| ).
    ENDLOOP.
    LOOP AT create-docfolder INTO DATA(ls_fld_c).
      " Klasörü (ya da üstünü) takip edenlere bildirim (M7d Ruling 11).
      zcl_dh_notif=>folder_doc( iv_folder = ls_fld_c-FolderId iv_doc = ls_fld_c-DocId ).
      IF line_exists( create-document[ DocId = ls_fld_c-DocId ] ).
        CONTINUE.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_fld_c-DocId
                         iv_action   = 'FOLDER_ADD' iv_detail = |{ ls_fld_c-FolderId }| ).
    ENDLOOP.
    LOOP AT delete-docfolder INTO DATA(ls_fld_d).
      zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = ls_fld_d-DocId
                         iv_action   = 'FOLDER_DEL' iv_detail = |{ ls_fld_d-FolderId }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD purge_doc.
    SELECT ver_no, repo_id, storage_id FROM zdh_doc_ver
      WHERE doc_id = @iv_doc_id AND storage_id <> @space
      INTO TABLE @DATA(lt_vers).
    LOOP AT lt_vers INTO DATA(ls_ver).
      TRY.
          zcl_dh_storage_factory=>get( ls_ver-repo_id )->delete( CONV #( ls_ver-storage_id ) ).
          UPDATE zdh_doc_ver SET storage_id = @space WHERE doc_id = @iv_doc_id AND ver_no = @ls_ver-ver_no.
        CATCH zcx_dh INTO DATA(lx_store).
          UPDATE zdh_doc SET status = 'T' WHERE doc_id = @iv_doc_id.
          zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = iv_doc_id
                             iv_action   = 'PURGE_ERR' iv_detail = lx_store->get_text( ) ).
          RETURN.
      ENDTRY.
    ENDLOOP.
    SELECT SINGLE doctype, title FROM zdh_doc WHERE doc_id = @iv_doc_id INTO @DATA(ls_doc).
    DELETE FROM zdh_doc_ver WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_index WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_folder_doc WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_doc_obj WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_comment WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_tag WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_fav WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_doc_grant WHERE doc_id = @iv_doc_id.
    " Belgeye bağlı paylaşım bağlantıları, ilişkiler (iki yön), işaretlemeler, takipler, Office oturumları
    " ve nihai sürüm istekleri de gider; aksi halde öksüz kalırlar.
    DELETE FROM zdh_share WHERE target_kind = 'D' AND target_id = @iv_doc_id.
    DELETE FROM zdh_doc_rel WHERE doc_id = @iv_doc_id OR rel_doc_id = @iv_doc_id.
    DELETE FROM zdh_markup WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_follow WHERE obj_kind = 'D' AND obj_id = @iv_doc_id.
    DELETE FROM zdh_oo_sess WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_final_req WHERE doc_id = @iv_doc_id.
    DELETE FROM zdh_doc WHERE doc_id = @iv_doc_id.
    " Denetim satırları kalır (iz); başlık ayrıntıda.
    zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = iv_doc_id
                       iv_action   = 'PURGE' iv_detail = |{ ls_doc-doctype } { ls_doc-title }| ).
  ENDMETHOD.

  METHOD cleanup.
    CLEAR: lcl_buffer=>gt_forced, lcl_buffer=>gt_archived.
  ENDMETHOD.

  METHOD cleanup_finalize.
    CLEAR: lcl_buffer=>gt_forced, lcl_buffer=>gt_archived.
  ENDMETHOD.

  METHOD dup_detail.
    rv_detail = iv_text.
    IF iv_reason IS NOT INITIAL.
      rv_detail = condense( |{ rv_detail } DupReason={ iv_reason }| ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.
