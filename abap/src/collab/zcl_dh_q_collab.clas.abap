"! <p class="shorttext synchronized">DocHub document collaboration queries</p>
"! ZC_DH_DocTrack / DocTrackSummary / DocAccess / DocRelated (plan M3 Ruling 9, 10, 12): DocId
"! süzgeciyle okunur; belgeyi göremeyen kişiye boş döner. ZC_DH_ShareKpi / ShareOpenDaily: kişinin
"! paylaşımları (yönetici hepsi); ZC_DH_ShareRules: herkese (kurallar kartı). Hesap ZCL_DH_DOC_TRACK ve ZCL_DH_DOC_ACCESS'te
"! (birim testli); burada yalnız eşleme, adlar, sıralama ve sayfalama. ZC_DH_DocChange / DocText /
"! CollabVersion / DocWork (plan M4 Task 4): hesap ZCL_DH_DOCX ve ZCL_DH_VERSION'da.
CLASS zcl_dh_q_collab DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
  PRIVATE SECTION.
    METHODS respond
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_rows     TYPE STANDARD TABLE
      RAISING   cx_rap_query_provider.
    METHODS doc_filter
      IMPORTING io_request TYPE REF TO if_rap_query_request
      RETURNING VALUE(rv)  TYPE zdh_uuid.
    METHODS user_name
      IMPORTING iv_uname  TYPE syuname
      RETURNING VALUE(rv) TYPE string.
    "! VerNo süzgeci; yoksa güncel sürüm. Ara sürüm CH hakkı olmayana 0 (boş sonuç).
    METHODS ver_filter
      IMPORTING io_request TYPE REF TO if_rap_query_request
                iv_doc     TYPE zdh_uuid
      RETURNING VALUE(rv)  TYPE i.
    "! Sürüm DOCX ise içeriği; değilse ya da okunamazsa boş.
    METHODS docx_content
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_ver    TYPE i
      RETURNING VALUE(rv) TYPE xstring.
    DATA mt_names TYPE HASHED TABLE OF zi_dh_wfuservh WITH UNIQUE KEY uname.
ENDCLASS.

CLASS zcl_dh_q_collab IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_track TYPE STANDARD TABLE OF zc_dh_doctrack WITH EMPTY KEY.
    DATA lt_summary TYPE STANDARD TABLE OF zc_dh_doctracksummary WITH EMPTY KEY.
    DATA lt_access TYPE STANDARD TABLE OF zc_dh_docaccess WITH EMPTY KEY.
    DATA lt_related TYPE STANDARD TABLE OF zc_dh_docrelated WITH EMPTY KEY.
    DATA lt_kpi TYPE STANDARD TABLE OF zc_dh_sharekpi WITH EMPTY KEY.
    DATA lt_daily TYPE STANDARD TABLE OF zc_dh_shareopendaily WITH EMPTY KEY.
    DATA lt_rules TYPE STANDARD TABLE OF zc_dh_sharerules WITH EMPTY KEY.
    DATA lt_change TYPE STANDARD TABLE OF zc_dh_docchange WITH EMPTY KEY.
    DATA lt_text TYPE STANDARD TABLE OF zc_dh_doctext WITH EMPTY KEY.
    DATA lt_versions TYPE STANDARD TABLE OF zc_dh_collabversion WITH EMPTY KEY.
    DATA lt_work TYPE STANDARD TABLE OF zc_dh_docwork WITH EMPTY KEY.
    DATA lv_now TYPE timestampl.

    DATA(lv_doc) = doc_filter( io_request ).
    DATA(lv_visible) = xsdbool( lv_doc IS NOT INITIAL AND zcl_dh_auth=>get( )->can_read( lv_doc ) = abap_true ).

    CASE io_request->get_entity_id( ).
      WHEN 'ZC_DH_DOCTRACK'.
        IF lv_visible = abap_true.
          LOOP AT zcl_dh_doc_track=>events( lv_doc ) INTO DATA(ls_event).
            APPEND VALUE #( docid     = lv_doc
                            eventno   = sy-tabix
                            eventat   = ls_event-at
                            kind      = ls_event-kind
                            uname     = ls_event-uname
                            username  = user_name( ls_event-uname )
                            detail    = ls_event-detail
                            opencount = ls_event-count ) TO lt_track.
          ENDLOOP.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_track ).

      WHEN 'ZC_DH_DOCTRACKSUMMARY'.
        IF lv_visible = abap_true.
          GET TIME STAMP FIELD lv_now.
          DATA(ls_sum) = zcl_dh_doc_track=>summary( iv_doc = lv_doc iv_now = lv_now ).
          lt_summary = VALUE #( ( docid            = lv_doc
                                  holder           = ls_sum-holder
                                  holdername       = user_name( ls_sum-holder )
                                  stepname         = ls_sum-step_name
                                  hoursinstep      = ls_sum-hours_in_step
                                  slahours         = ls_sum-sla_hours
                                  curver           = ls_sum-cur_ver
                                  checkedoutby     = ls_sum-co_by
                                  checkedoutbyname = user_name( ls_sum-co_by ) ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_summary ).

      WHEN 'ZC_DH_DOCACCESS'.
        IF lv_visible = abap_true.
          DATA(lt_who) = zcl_dh_doc_access=>who( lv_doc ).
          IF lt_who IS NOT INITIAL.
            SELECT roleid, text FROM zi_dh_roletext
              FOR ALL ENTRIES IN @lt_who WHERE roleid = @lt_who-role_id
              INTO TABLE @DATA(lt_role_text).
          ENDIF.
          LOOP AT lt_who INTO DATA(ls_who).
            APPEND VALUE #( docid      = lv_doc
                            uname      = ls_who-uname
                            sourcekind = ls_who-source_kind
                            roleid     = ls_who-role_id
                            username   = user_name( ls_who-uname )
                            actions    = ls_who-actions
                            allactions = xsdbool( ls_who-actions = zcl_dh_doc_access=>gc_all_actions )
                            rolename   = VALUE #( lt_role_text[ roleid = ls_who-role_id ]-text OPTIONAL )
                            scope      = ls_who-scope
                            validto    = ls_who-valid_to ) TO lt_access.
          ENDLOOP.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_access ).

      WHEN 'ZC_DH_DOCCHANGE'.
        IF lv_visible = abap_true.
          DATA(lv_ver) = ver_filter( io_request = io_request iv_doc = lv_doc ).
          LOOP AT zcl_dh_docx=>revisions( docx_content( iv_doc = lv_doc iv_ver = lv_ver ) ) INTO DATA(ls_rev).
            APPEND VALUE #( docid     = lv_doc
                            verno     = lv_ver
                            changeid  = ls_rev-id
                            kind      = ls_rev-kind
                            author    = ls_rev-author
                            changedat = ls_rev-date
                            text      = ls_rev-text
                            para      = ls_rev-para ) TO lt_change.
          ENDLOOP.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_change ).

      WHEN 'ZC_DH_DOCTEXT'.
        IF lv_visible = abap_true.
          lv_ver = ver_filter( io_request = io_request iv_doc = lv_doc ).
          " Paragraf numarası DocChange-Para ile aynı (boş paragraflar sayılır, satır olarak gelmez).
          LOOP AT zcl_dh_docx=>numbered( docx_content( iv_doc = lv_doc iv_ver = lv_ver ) ) INTO DATA(ls_para).
            APPEND VALUE #( docid = lv_doc verno = lv_ver parano = ls_para-no text = ls_para-text ) TO lt_text.
          ENDLOOP.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_text ).

      WHEN 'ZC_DH_COLLABVERSION'.
        IF lv_visible = abap_true.
          DATA(lv_editor) = zcl_dh_auth=>get( )->can_doc( iv_doc_id = lv_doc iv_action = 'CH' ).
          SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @lv_doc INTO @DATA(lv_cur).
          SELECT ver_no, ver_label, is_interim, is_locked, note, file_name, uploaded_by, uploaded_at
            FROM zdh_doc_ver WHERE doc_id = @lv_doc ORDER BY ver_no DESCENDING INTO TABLE @DATA(lt_ver).
          LOOP AT lt_ver INTO DATA(ls_ver) WHERE is_interim = abap_false OR is_interim = lv_editor.
            APPEND VALUE #( docid          = lv_doc
                            verno          = ls_ver-ver_no
                            verlabel       = zcl_dh_version=>display_label( iv_label = ls_ver-ver_label iv_ver = ls_ver-ver_no )
                            isinterim      = ls_ver-is_interim
                            islocked       = ls_ver-is_locked
                            iscurrent      = xsdbool( ls_ver-ver_no = lv_cur )
                            note           = ls_ver-note
                            filename       = ls_ver-file_name
                            uploadedby     = ls_ver-uploaded_by
                            uploadedbyname = user_name( ls_ver-uploaded_by )
                            uploadedat     = ls_ver-uploaded_at ) TO lt_versions.
          ENDLOOP.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_versions ).

      WHEN 'ZC_DH_DOCWORK'.
        IF lv_visible = abap_true.
          GET TIME STAMP FIELD lv_now.
          SELECT SINGLE cur_ver, co_by, final_lock FROM zdh_doc WHERE doc_id = @lv_doc INTO @DATA(ls_work).
          SELECT SINGLE ver_label, file_name FROM zdh_doc_ver
            WHERE doc_id = @lv_doc AND ver_no = @ls_work-cur_ver INTO @DATA(ls_cur).
          DATA(lv_kind) = zcl_dh_version=>file_kind( ls_cur-file_name ).
          lt_work = VALUE #( ( docid            = lv_doc
                               curver           = ls_work-cur_ver
                               verlabel         = zcl_dh_version=>display_label( iv_label = ls_cur-ver_label
                                                                                 iv_ver   = ls_work-cur_ver )
                               checkedoutby     = ls_work-co_by
                               checkedoutbyname = user_name( ls_work-co_by )
                               finallocked      = ls_work-final_lock
                               editsession      = zcl_dh_version=>is_editing( iv_doc = lv_doc iv_now = lv_now )
                               filekind         = lv_kind
                               pendingchanges   = COND #( WHEN lv_kind = 'DOCX'
                                                          THEN zcl_dh_docx=>count( docx_content( iv_doc = lv_doc
                                                                                                 iv_ver = ls_work-cur_ver ) ) )
                               canedit          = zcl_dh_auth=>get( )->can_doc( iv_doc_id = lv_doc iv_action = 'CH' )
                               infinalflow      = zcl_dh_version=>in_final_flow( lv_doc ) ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_work ).

      WHEN 'ZC_DH_DOCRELATED'.
        IF lv_visible = abap_true.
          DATA(lt_rel) = zcl_dh_doc_access=>related( lv_doc ).
          IF lt_rel IS NOT INITIAL.
            SELECT doc_id, title, doctype FROM zdh_doc
              FOR ALL ENTRIES IN @lt_rel WHERE doc_id = @lt_rel-rel_doc_id
              INTO TABLE @DATA(lt_docs).
          ENDIF.
          LOOP AT lt_rel INTO DATA(ls_rel).
            DATA(ls_doc) = VALUE #( lt_docs[ doc_id = ls_rel-rel_doc_id ] OPTIONAL ).
            APPEND VALUE #( docid    = lv_doc
                            reldocid = ls_rel-rel_doc_id
                            source   = ls_rel-source
                            relkind  = ls_rel-rel_kind
                            title    = ls_doc-title
                            doctype  = ls_doc-doctype ) TO lt_related.
          ENDLOOP.
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_related ).

      WHEN 'ZC_DH_SHAREKPI'.
        GET TIME STAMP FIELD lv_now.
        DATA(ls_kpi) = zcl_dh_share=>kpi( iv_now = lv_now ).
        lt_kpi = VALUE #( ( id             = 'X'
                            active         = ls_kpi-active
                            externalcount  = ls_kpi-external
                            expiring       = ls_kpi-expiring
                            opensweek      = ls_kpi-opens_week
                            recipientsweek = ls_kpi-recipients_week
                            blockedweek    = ls_kpi-blocked_week ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_kpi ).

      WHEN 'ZC_DH_SHAREOPENDAILY'.
        GET TIME STAMP FIELD lv_now.
        lt_daily = VALUE #( FOR d IN zcl_dh_share=>daily( iv_now = lv_now )
                            ( statdate = d-day internal = d-internal externalcount = d-external ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_daily ).

      WHEN 'ZC_DH_SHARERULES'.
        DATA(ls_rules) = zcl_dh_share=>rules( ).
        lt_rules = VALUE #( ( id          = 'X'
                              maxdays     = ls_rules-max_days
                              domains     = ls_rules-domains
                              extmaxconf  = ls_rules-ext_max_conf
                              nopwmaxconf = ls_rules-nopw_max
                              approveconf = ls_rules-approve_conf
                              linksactive = ls_rules-links_active
                              defaultdays = ls_rules-default_days ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_rules ).
    ENDCASE.
  ENDMETHOD.

  METHOD doc_filter.
    TRY.
        DATA(lt_ranges) = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        RETURN.
    ENDTRY.
    READ TABLE lt_ranges INTO DATA(ls_pair) WITH KEY name = `DOCID`.
    IF sy-subrc = 0 AND lines( ls_pair-range ) = 1 AND ls_pair-range[ 1 ]-option = 'EQ'.
      rv = ls_pair-range[ 1 ]-low.
    ENDIF.
  ENDMETHOD.

  METHOD ver_filter.
    TRY.
        DATA(lt_ranges) = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        CLEAR lt_ranges.
    ENDTRY.
    READ TABLE lt_ranges INTO DATA(ls_pair) WITH KEY name = `VERNO`.
    IF sy-subrc = 0 AND lines( ls_pair-range ) = 1 AND ls_pair-range[ 1 ]-option = 'EQ'.
      rv = ls_pair-range[ 1 ]-low.
    ELSE.
      SELECT SINGLE cur_ver FROM zdh_doc WHERE doc_id = @iv_doc INTO @rv.
    ENDIF.
    SELECT SINGLE is_interim FROM zdh_doc_ver WHERE doc_id = @iv_doc AND ver_no = @rv INTO @DATA(lv_interim).
    IF sy-subrc <> 0 OR ( lv_interim = abap_true
                          AND zcl_dh_auth=>get( )->can_doc( iv_doc_id = iv_doc iv_action = 'CH' ) = abap_false ).
      rv = 0.
    ENDIF.
  ENDMETHOD.

  METHOD docx_content.
    IF iv_ver = 0.
      RETURN.
    ENDIF.
    SELECT SINGLE file_name FROM zdh_doc_ver WHERE doc_id = @iv_doc AND ver_no = @iv_ver INTO @DATA(lv_name).
    IF zcl_dh_version=>file_kind( lv_name ) <> 'DOCX'.
      RETURN.
    ENDIF.
    TRY.
        rv = zcl_dh_version=>content( iv_doc = iv_doc iv_ver = iv_ver ).
      CATCH zcx_dh.
        CLEAR rv.
    ENDTRY.
  ENDMETHOD.

  METHOD user_name.
    IF iv_uname IS INITIAL.
      RETURN.
    ENDIF.
    IF NOT line_exists( mt_names[ uname = iv_uname ] ).
      SELECT SINGLE * FROM zi_dh_wfuservh WHERE uname = @iv_uname INTO @DATA(ls_name).
      IF sy-subrc <> 0.
        ls_name = VALUE #( uname = iv_uname name = iv_uname ).
      ENDIF.
      INSERT ls_name INTO TABLE mt_names.
    ENDIF.
    rv = condense( CONV string( mt_names[ uname = iv_uname ]-name ) ).
  ENDMETHOD.

  METHOD respond.
    DATA lt_order TYPE abap_sortorder_tab.
    LOOP AT io_request->get_sort_elements( ) INTO DATA(ls_sort).
      APPEND VALUE #( name = ls_sort-element_name descending = ls_sort-descending ) TO lt_order.
    ENDLOOP.
    IF lt_order IS NOT INITIAL.
      SORT ct_rows BY (lt_order).
    ENDIF.
    IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
      io_response->set_total_number_of_records( lines( ct_rows ) ).
    ENDIF.
    IF io_request->is_data_requested( ) = abap_true.
      DATA(lo_paging) = io_request->get_paging( ).
      DATA(lv_offset) = lo_paging->get_offset( ).
      DATA(lv_size) = lo_paging->get_page_size( ).
      IF lv_offset > 0.
        DELETE ct_rows TO lv_offset.
      ENDIF.
      IF lv_size <> if_rap_query_paging=>page_size_unlimited AND lines( ct_rows ) > lv_size.
        DELETE ct_rows FROM lv_size + 1.
      ENDIF.
      io_response->set_data( ct_rows ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
