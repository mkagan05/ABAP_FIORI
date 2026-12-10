"! <p class="shorttext synchronized">DocHub content read and access log</p>
"! ZC_DH_VersionContent (içerik okuma) ve ZC_DH_DocView (ayrıntı açılışı) özel varlıklarının
"! sorgu sınıfı. KVKK işaretli türlerde her okuma ZDH_ACCESS_LOG'a yazılır (PREV/DOWN/VIEW).
CLASS zcl_dh_q_content DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

    TYPES: BEGIN OF ty_content,
             found     TYPE abap_bool,
             file_name TYPE zdh_doc_ver-file_name,
             mime      TYPE zdh_doc_ver-mime,
             content   TYPE xstring,
           END OF ty_content.

    "! Yetki yoksa ya da sürüm yoksa found = abap_false ve saklama yeri okunmaz. İndirme DW ister.
    CLASS-METHODS read_content
      IMPORTING iv_doc_id   TYPE zdh_uuid
                iv_ver_no   TYPE i
                iv_download TYPE abap_bool DEFAULT abap_false
      RETURNING VALUE(rs)   TYPE ty_content.
    "! KVKK türünde VIEW yazar; yazıldıysa abap_true.
    CLASS-METHODS register_view
      IMPORTING iv_doc_id TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE abap_bool.
  PRIVATE SECTION.
    CLASS-METHODS is_kvkk
      IMPORTING iv_doc_id TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE abap_bool.
    CLASS-METHODS range_value
      IMPORTING it_ranges TYPE if_rap_query_filter=>tt_name_range_pairs
                iv_name   TYPE string
      RETURNING VALUE(rv) TYPE string.
ENDCLASS.

CLASS zcl_dh_q_content IMPLEMENTATION.

  METHOD read_content.
    IF zcl_dh_auth=>get( )->can_read( iv_doc_id ) = abap_false.
      " Güvenlik raporu (erişim reddi) için kaydedilir.
      zcl_dh_audit=>log_committed( iv_obj_type = 'DOC' iv_obj_id = iv_doc_id iv_action = 'DENY' ).
      RETURN.
    ENDIF.
    " İndirme rolde DW (ya da iç paylaşımla D/E izni) ister; önizleme RD ile (plan M7a Task 7).
    IF iv_download = abap_true AND zcl_dh_auth=>get( )->can_doc( iv_doc_id = iv_doc_id iv_action = 'DW' ) = abap_false.
      zcl_dh_audit=>log_committed( iv_obj_type = 'DOC' iv_obj_id = iv_doc_id iv_action = 'DENY' ).
      RETURN.
    ENDIF.

    " Ara sürümleri (v0.x) yalnız düzenleyebilenler görür; okuyucuya en son yayımlanmış sürüm verilir,
    " yoksa içerik yoktur (sürüm listesi ve inceleme ekranıyla aynı kural, plan M4 Ruling 7).
    DATA(lv_ver_no) = iv_ver_no.
    SELECT SINGLE is_interim FROM zdh_doc_ver WHERE doc_id = @iv_doc_id AND ver_no = @iv_ver_no INTO @DATA(lv_interim).
    IF lv_interim = abap_true AND zcl_dh_auth=>get( )->can_doc( iv_doc_id = iv_doc_id iv_action = 'CH' ) = abap_false.
      SELECT MAX( ver_no ) FROM zdh_doc_ver
        WHERE doc_id = @iv_doc_id AND ver_no < @iv_ver_no AND is_interim = @abap_false
        INTO @lv_ver_no.
      IF lv_ver_no = 0.
        RETURN.
      ENDIF.
    ENDIF.

    SELECT SINGLE file_name, mime, repo_id, storage_id, content FROM zdh_doc_ver
      WHERE doc_id = @iv_doc_id AND ver_no = @lv_ver_no
      INTO @DATA(ls_ver).
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    rs-file_name = ls_ver-file_name.
    " MIME her zaman uzantıdan (kayıtlı değer istemciden gelmiş olabilir — XSS).
    rs-mime      = zcl_dh_file_rules=>mime_for( CONV #( ls_ver-file_name ) ).
    IF ls_ver-storage_id IS INITIAL.
      " Saklama yerine henüz yazılamamış içerik (bkz. ZBP_R_DH_DOCUMENT save_modified).
      rs-content = ls_ver-content.
    ELSE.
      TRY.
          rs-content = zcl_dh_storage_factory=>get( ls_ver-repo_id )->read( CONV #( ls_ver-storage_id ) ).
        CATCH zcx_dh.
          RETURN.
      ENDTRY.
    ENDIF.
    rs-found = abap_true.

    IF is_kvkk( iv_doc_id ) = abap_true.
      zcl_dh_audit=>log_access_committed( iv_doc_id = iv_doc_id
                                iv_ver_no = lv_ver_no
                                iv_action = COND string( WHEN iv_download = abap_true THEN `DOWN` ELSE `PREV` ) ).
    ENDIF.
  ENDMETHOD.

  METHOD register_view.
    IF zcl_dh_auth=>get( )->can_read( iv_doc_id ) = abap_false OR is_kvkk( iv_doc_id ) = abap_false.
      RETURN.
    ENDIF.
    SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @iv_doc_id INTO @DATA(lv_cur_ver).
    zcl_dh_audit=>log_access_committed( iv_doc_id = iv_doc_id iv_ver_no = lv_cur_ver iv_action = 'VIEW' ).
    rv = abap_true.
  ENDMETHOD.

  METHOD is_kvkk.
    SELECT SINGLE t~kvkk FROM zdh_doc AS d
      INNER JOIN zdh_dtype AS t ON t~doctype = d~doctype
      WHERE d~doc_id = @iv_doc_id
      INTO @rv.
  ENDMETHOD.

  METHOD range_value.
    READ TABLE it_ranges INTO DATA(ls_pair) WITH KEY name = iv_name.
    IF sy-subrc = 0 AND ls_pair-range IS NOT INITIAL.
      rv = ls_pair-range[ 1 ]-low.
    ENDIF.
  ENDMETHOD.

  METHOD if_rap_query_provider~select.
    DATA lt_ranges TYPE if_rap_query_filter=>tt_name_range_pairs.
    DATA lv_doc_id TYPE zdh_uuid.

    " Tek kayıt okunur; sayfalama ve sıralama anlamsızdır ama çerçeve sorgulanmasını bekler.
    io_request->get_paging( ).
    io_request->get_sort_elements( ).
    TRY.
        lt_ranges = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        CLEAR lt_ranges.
    ENDTRY.

    lv_doc_id = range_value( it_ranges = lt_ranges iv_name = `DOCID` ).

    CASE io_request->get_entity_id( ).
      WHEN 'ZC_DH_VERSIONCONTENT'.
        DATA lt_content TYPE STANDARD TABLE OF zc_dh_versioncontent WITH EMPTY KEY.
        DATA(lv_ver_no) = CONV i( range_value( it_ranges = lt_ranges iv_name = `VERNO` ) ).
        DATA(lv_download) = xsdbool( range_value( it_ranges = lt_ranges iv_name = `DOWNLOAD` ) = abap_true ).
        IF lv_doc_id IS NOT INITIAL AND lv_ver_no > 0 AND io_request->is_data_requested( ) = abap_true.
          DATA(ls_content) = read_content( iv_doc_id = lv_doc_id iv_ver_no = lv_ver_no iv_download = lv_download ).
          IF ls_content-found = abap_true.
            lt_content = VALUE #( ( docid    = lv_doc_id
                                    verno    = lv_ver_no
                                    download = lv_download
                                    filename = ls_content-file_name
                                    mime     = ls_content-mime
                                    content  = ls_content-content ) ).
          ENDIF.
        ENDIF.
        IF io_request->is_data_requested( ) = abap_true.
          io_response->set_data( lt_content ).
        ENDIF.
        IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
          io_response->set_total_number_of_records( lines( lt_content ) ).
        ENDIF.

      WHEN 'ZC_DH_DOCVIEW'.
        DATA lt_view TYPE STANDARD TABLE OF zc_dh_docview WITH EMPTY KEY.
        IF lv_doc_id IS NOT INITIAL AND io_request->is_data_requested( ) = abap_true
           AND zcl_dh_auth=>get( )->can_read( lv_doc_id ) = abap_true.
          lt_view = VALUE #( ( docid = lv_doc_id logged = register_view( lv_doc_id ) ) ).
        ENDIF.
        IF io_request->is_data_requested( ) = abap_true.
          io_response->set_data( lt_view ).
        ENDIF.
        IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
          io_response->set_total_number_of_records( lines( lt_view ) ).
        ENDIF.
    ENDCASE.
  ENDMETHOD.

ENDCLASS.
