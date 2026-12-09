"! Sürüm etiketleri (plan M4 Ruling 7). Belgenin süren akışının grafiğinde nihai adım varsa
"! yeni sürüm ara sürümdür: v<son nihai ana>.<ara+1> (ilk nihaiden önce v0.x); yoksa ana
"! sürüm v<en büyük ana+1>.0. Etiketsiz eski sürüm n, vn.0 sayılır.
CLASS zcl_dh_version DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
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
    "! DOCX XLSX PPTX PDF IMAGE OTHER (uzantıdan; inceleme ekranı ve OnlyOffice kipi için).
    CLASS-METHODS file_kind
      IMPORTING iv_file_name TYPE csequence
      RETURNING VALUE(rv)    TYPE char5.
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
      WHERE doc_id = @iv_doc AND status = 'O' AND expires_at > @iv_now INTO @rv.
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
