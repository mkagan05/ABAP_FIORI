"! Sürüm etiketleri (plan M4 Ruling 7). Belgenin süren akışının grafiğinde nihai adım varsa
"! yeni sürüm ara sürümdür: v<son nihai ana>.<ara+1> (ilk nihaiden önce v0.x); yoksa ana
"! sürüm v<en büyük ana+1>.0. Etiketsiz eski sürüm n, vn.0 sayılır.
CLASS zcl_dh_version DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    "! Dosya türü: DOCX XLSX PPTX PDF IMAGE OTHER.
    TYPES ty_file_kind TYPE c LENGTH 5.
    TYPES: BEGIN OF ty_label,
             label   TYPE zdh_doc_ver-ver_label,
             interim TYPE abap_bool,
           END OF ty_label.
    CLASS-METHODS next_label
      IMPORTING iv_doc      TYPE zdh_uuid
      RETURNING VALUE(rs)   TYPE ty_label.
    "! Nihai adımın yazacağı kilitli sürümün etiketi (v1.0, sonra v2.0 …).
    CLASS-METHODS final_label
      IMPORTING iv_doc      TYPE zdh_uuid
      RETURNING VALUE(rv)   TYPE zdh_doc_ver-ver_label.
    "! Belgenin süren akışında nihai adım var mı.
    CLASS-METHODS in_final_flow
      IMPORTING iv_doc      TYPE zdh_uuid
      RETURNING VALUE(rv)   TYPE abap_bool.
    "! Sürümün içeriği (yetki denetimi çağıranda; KVKK erişim kaydı yazılmaz: sunucu içi işlem).
    CLASS-METHODS content
      IMPORTING iv_doc      TYPE zdh_uuid
                iv_ver      TYPE i
      RETURNING VALUE(rv)   TYPE xstring
      RAISING   zcx_dh.
    "! Belgede süresi dolmamış açık OnlyOffice oturumu var mı (plan M4 Ruling 4, 10: 128).
    CLASS-METHODS is_editing
      IMPORTING iv_doc      TYPE zdh_uuid
                iv_now      TYPE timestampl
      RETURNING VALUE(rv)   TYPE abap_bool.
    "! Sunucu tarafı yeni sürüm (OnlyOffice kaydı, nihai sürüm; plan M4 Ruling 6, 10): içerik
    "! güncel sürümün saklama yerine yazılır, etiket next_label'dan (iv_label verilmezse), belge
    "! CurVer'i ilerler, denetime NEWVER. Yetki çağıranda (imzalı geri çağırma ya da iş).
    CLASS-METHODS write
      IMPORTING iv_doc       TYPE zdh_uuid
                iv_file_name TYPE string
                iv_content   TYPE xstring
                iv_user      TYPE syuname
                iv_now       TYPE timestampl
                iv_note      TYPE string OPTIONAL
                iv_label     TYPE zdh_doc_ver-ver_label OPTIONAL
                iv_locked    TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rv)    TYPE i
      RAISING   zcx_dh.
    "! DOCX XLSX PPTX PDF IMAGE OTHER (uzantıdan; inceleme ekranı ve OnlyOffice kipi için).
    CLASS-METHODS file_kind
      IMPORTING iv_file_name TYPE csequence
      RETURNING VALUE(rv)    TYPE ty_file_kind.
    "! Etiketsiz eski sürüm v<n> görünür.
    CLASS-METHODS display_label
      IMPORTING iv_label    TYPE zdh_doc_ver-ver_label
                iv_ver      TYPE i
      RETURNING VALUE(rv)   TYPE zdh_doc_ver-ver_label.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_stat,
             max_major    TYPE i,
             final_major  TYPE i,
             interim_max  TYPE i,
           END OF ty_stat.
    CLASS-METHODS stats
      IMPORTING iv_doc      TYPE zdh_uuid
      RETURNING VALUE(rs)   TYPE ty_stat.
    CLASS-METHODS label
      IMPORTING iv_major    TYPE i
                iv_minor    TYPE i
      RETURNING VALUE(rv)   TYPE zdh_doc_ver-ver_label.
ENDCLASS.

CLASS zcl_dh_version IMPLEMENTATION.
  METHOD next_label.
    DATA(ls_stat) = stats( iv_doc ).
    IF in_final_flow( iv_doc ) = abap_true.
      rs = VALUE #( label = label( iv_major = ls_stat-final_major iv_minor = ls_stat-interim_max + 1 ) interim = abap_true ).
    ELSE.
      rs-label = label( iv_major = ls_stat-max_major + 1 iv_minor = 0 ).
    ENDIF.
  ENDMETHOD.

  METHOD final_label.
    rv = label( iv_major = stats( iv_doc )-final_major + 1 iv_minor = 0 ).
  ENDMETHOD.

  METHOD in_final_flow.
    SELECT SINGLE @abap_true FROM zdh_wf_inst AS inst
      INNER JOIN zdh_wf_step AS step ON step~flow_id = inst~flow_id AND step~ver = inst~ver
      WHERE inst~doc_id = @iv_doc AND inst~status = 'R' AND step~kind = 'final'
      INTO @rv.
  ENDMETHOD.

  METHOD content.
    SELECT SINGLE repo_id, storage_id, content FROM zdh_doc_ver
      WHERE doc_id = @iv_doc AND ver_no = @iv_ver INTO @DATA(ls_ver).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = |{ iv_ver }| ).
    ENDIF.
    IF ls_ver-storage_id IS INITIAL.
      rv = ls_ver-content.
    ELSE.
      rv = zcl_dh_storage_factory=>get( ls_ver-repo_id )->read( CONV #( ls_ver-storage_id ) ).
    ENDIF.
  ENDMETHOD.

  METHOD is_editing.
    SELECT SINGLE @abap_true FROM zdh_oo_sess
      WHERE doc_id = @iv_doc AND status = 'O' AND ( edit_mode = 'T' OR edit_mode = 'S' ) AND expires_at > @iv_now INTO @rv.
  ENDMETHOD.

  METHOD write.
    IF iv_content IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = `content` ).
    ENDIF.
    SELECT SINGLE cur_ver, final_lock FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(ls_doc).
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = `doc` ).
    ENDIF.
    " Nihai sürümden sonra hiçbir yol (geç gelen OnlyOffice kaydı dahil) sürüm yazamaz.
    IF ls_doc-final_lock = abap_true.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '129' ).
    ENDIF.
    SELECT SINGLE repo_id FROM zdh_doc_ver WHERE doc_id = @iv_doc AND ver_no = @ls_doc-cur_ver INTO @DATA(lv_repo).
    DATA(ls_label) = COND ty_label( WHEN iv_label IS NOT INITIAL THEN VALUE #( label = iv_label )
                                    ELSE next_label( iv_doc ) ).
    rv = ls_doc-cur_ver + 1.
    DATA(ls_row) = VALUE zdh_doc_ver( doc_id      = iv_doc
                                      ver_no      = rv
                                      file_name   = iv_file_name
                                      mime        = zcl_dh_file_rules=>mime_for( iv_file_name )
                                      file_size   = xstrlen( iv_content )
                                      sha256      = zcl_dh_file_rules=>sha256( iv_content )
                                      repo_id     = lv_repo
                                      uploaded_by = iv_user
                                      uploaded_at = iv_now
                                      ver_label   = ls_label-label
                                      is_interim  = ls_label-interim
                                      is_locked   = iv_locked
                                      note        = iv_note ).
    TRY.
        ls_row-storage_id = zcl_dh_storage_factory=>get( lv_repo )->create(
                              iv_content   = iv_content
                              iv_mime      = CONV #( ls_row-mime )
                              iv_file_name = CONV #( iv_file_name ) ).
      CATCH zcx_dh INTO DATA(lx_store).
        " Saklama yeri yazılamazsa içerik tabloda bekler (belge BO'sundaki gibi).
        ls_row-content = iv_content.
        zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = iv_doc iv_action = 'STORE_PEND' iv_detail = lx_store->get_text( ) ).
    ENDTRY.
    INSERT zdh_doc_ver FROM @ls_row.
    IF sy-subrc <> 0.
      " Eşzamanlı yazım aynı sürüm numarasını aldı: belge ilerletilmez. Az önce depoya yazılan içerik
      " hiçbir satıra bağlı değildir; geri silinir (silinemezse iz kalır).
      IF ls_row-storage_id IS NOT INITIAL.
        TRY.
            zcl_dh_storage_factory=>get( lv_repo )->delete( CONV #( ls_row-storage_id ) ).
          CATCH zcx_dh INTO DATA(lx_orphan).
            zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = iv_doc iv_action = 'STORE_ORPH'
                               iv_detail   = |{ ls_row-storage_id } { lx_orphan->get_text( ) }| ).
        ENDTRY.
      ENDIF.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '133' iv_v1 = |{ rv }| ).
    ENDIF.
    UPDATE zdh_doc SET cur_ver = @rv, changed_by = @iv_user, changed_at = @iv_now WHERE doc_id = @iv_doc.
    zcl_dh_audit=>log( iv_obj_type = 'DOC' iv_obj_id = iv_doc iv_action = 'NEWVER' iv_detail = |{ rv } { ls_label-label }| ).
  ENDMETHOD.

  METHOD file_kind.
    DATA(lv_ext) = to_upper( zcl_dh_file_rules=>extension( CONV #( iv_file_name ) ) ).
    rv = SWITCH #( lv_ext
                   WHEN `DOCX` OR `XLSX` OR `PPTX` OR `PDF` THEN lv_ext
                   WHEN `PNG` OR `JPG` OR `JPEG` OR `TIF` OR `TIFF` OR `GIF` OR `BMP` THEN `IMAGE`
                   ELSE `OTHER` ).
  ENDMETHOD.

  METHOD display_label.
    rv = COND #( WHEN iv_label IS NOT INITIAL THEN iv_label ELSE |v{ iv_ver }| ).
  ENDMETHOD.

  METHOD stats.
    SELECT ver_no, ver_label, is_interim, is_locked FROM zdh_doc_ver
      WHERE doc_id = @iv_doc ORDER BY ver_no INTO TABLE @DATA(lt_ver).
    " Ara sürümler son nihai sürümün ana numarasına bağlıdır; önce nihai ana bulunur.
    DATA lt_parsed TYPE STANDARD TABLE OF ty_stat WITH EMPTY KEY.
    LOOP AT lt_ver INTO DATA(ls_ver).
      DATA(lv_major) = ls_ver-ver_no.
      DATA(lv_minor) = 0.
      IF ls_ver-ver_label IS NOT INITIAL.
        FIND REGEX `^v(\d+)\.(\d+)$` IN ls_ver-ver_label SUBMATCHES DATA(lv_ma) DATA(lv_mi).
        IF sy-subrc = 0.
          lv_major = lv_ma.
          lv_minor = lv_mi.
        ENDIF.
      ENDIF.
      IF ls_ver-is_interim = abap_false.
        rs-max_major = nmax( val1 = rs-max_major val2 = lv_major ).
      ENDIF.
      IF ls_ver-is_locked = abap_true.
        rs-final_major = nmax( val1 = rs-final_major val2 = lv_major ).
      ENDIF.
      " max_major alanını ana, interim_max alanını ara numara için geçici kullanır.
      IF ls_ver-is_interim = abap_true.
        APPEND VALUE #( max_major = lv_major interim_max = lv_minor ) TO lt_parsed.
      ENDIF.
    ENDLOOP.
    LOOP AT lt_parsed INTO DATA(ls_p) WHERE max_major = rs-final_major.
      rs-interim_max = nmax( val1 = rs-interim_max val2 = ls_p-interim_max ).
    ENDLOOP.
  ENDMETHOD.

  METHOD label.
    rv = |v{ iv_major }.{ iv_minor }|.
  ENDMETHOD.
ENDCLASS.
