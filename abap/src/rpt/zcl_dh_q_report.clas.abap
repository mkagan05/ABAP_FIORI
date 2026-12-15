"! <p class="shorttext synchronized">DocHub report query</p>
"! ZC_DH_Rpt* custom entity'lerinin ortak sorgu sınıfı: süzgeçleri okur, ZCL_DH_REPORT'u
"! çağırır, adları ekler, sıralama ve sayfalamayı uygular. Yönetici raporları yetkisiz
"! kullanıcıya boş döner (ZCL_DH_REPORT denetler).
CLASS zcl_dh_q_report DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.

  PRIVATE SECTION.
    METHODS filter
      IMPORTING io_request TYPE REF TO if_rap_query_request
      RETURNING VALUE(rs)  TYPE zcl_dh_report=>ty_filter.
    METHODS respond
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_rows     TYPE STANDARD TABLE
      RAISING   cx_rap_query_provider.
    METHODS org_text
      IMPORTING iv_org_id TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE zdh_text.
ENDCLASS.

CLASS zcl_dh_q_report IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_volume TYPE STANDARD TABLE OF zc_dh_rptvolume WITH EMPTY KEY.
    DATA lt_repo TYPE STANDARD TABLE OF zc_dh_rptrepo WITH EMPTY KEY.
    DATA lt_sector TYPE STANDARD TABLE OF zc_dh_rptsector WITH EMPTY KEY.
    DATA lt_unit TYPE STANDARD TABLE OF zc_dh_rptunit WITH EMPTY KEY.
    DATA lt_activity TYPE STANDARD TABLE OF zc_dh_rptactivity WITH EMPTY KEY.
    DATA lt_user TYPE STANDARD TABLE OF zc_dh_rptactivityuser WITH EMPTY KEY.
    DATA lt_quality TYPE STANDARD TABLE OF zc_dh_rptquality WITH EMPTY KEY.
    DATA lt_retention TYPE STANDARD TABLE OF zc_dh_rptretention WITH EMPTY KEY.
    DATA lt_security TYPE STANDARD TABLE OF zc_dh_rptsecurity WITH EMPTY KEY.
    DATA lt_sla TYPE STANDARD TABLE OF zc_dh_rptsla WITH EMPTY KEY.

    DATA(ls_filter) = filter( io_request ).
    DATA(lo_report) = NEW zcl_dh_report( ).

    CASE io_request->get_entity_id( ).
      WHEN 'ZC_DH_RPTVOLUME'.
        lt_volume = VALUE #( FOR v IN lo_report->volume( ls_filter )
                             ( yearmonth = v-month repoid = v-repo_id doctype = v-doctype doccount = v-doc_count ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_volume ).
      WHEN 'ZC_DH_RPTREPO'.
        lt_repo = VALUE #( FOR r IN lo_report->repo_usage( ls_filter )
                           ( repoid = r-repo_id doccount = r-doc_count bytes = r-bytes growthpct = r-growth_pct ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_repo ).
      WHEN 'ZC_DH_RPTSECTOR'.
        lt_sector = VALUE #( FOR s IN lo_report->sector( ls_filter )
                             ( sectorid   = s-sector_id
                               doctype    = s-doctype
                               sectortext = org_text( s-sector_id )
                               doccount   = s-doc_count ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_sector ).
      WHEN 'ZC_DH_RPTUNIT'.
        lt_unit = VALUE #( FOR u IN lo_report->unit( ls_filter )
                           ( sectorid   = u-sector_id
                             orgid      = u-org_id
                             sectortext = org_text( u-sector_id )
                             orgtext    = org_text( u-org_id )
                             doccount   = u-doc_count
                             monthcount = u-month_count ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_unit ).
      WHEN 'ZC_DH_RPTACTIVITY'.
        lt_activity = VALUE #( FOR a IN lo_report->activity( ls_filter )
                               ( weekday = a-weekday hourofday = a-hour views = a-views downloads = a-downloads ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_activity ).
      WHEN 'ZC_DH_RPTACTIVITYUSER'.
        DATA(lt_users) = lo_report->activity_users( ls_filter ).
        IF lt_users IS NOT INITIAL.
          SELECT bname, name_textc FROM user_addr
            FOR ALL ENTRIES IN @lt_users WHERE bname = @lt_users-uname
            INTO TABLE @DATA(lt_names).
        ENDIF.
        LOOP AT lt_users INTO DATA(ls_user).
          READ TABLE lt_names INTO DATA(ls_name) WITH KEY bname = ls_user-uname.
          APPEND VALUE #( uname     = ls_user-uname
                          name      = COND #( WHEN sy-subrc = 0 THEN ls_name-name_textc )
                          views     = ls_user-views
                          downloads = ls_user-downloads
                          uploads   = ls_user-uploads ) TO lt_user.
        ENDLOOP.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_user ).
      WHEN 'ZC_DH_RPTQUALITY'.
        lt_quality = VALUE #( FOR q IN lo_report->quality( ls_filter )
                              ( doctype = q-doctype doccount = q-doc_count missing = q-missing ratio = q-ratio ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_quality ).
      WHEN 'ZC_DH_RPTRETENTION'.
        lt_retention = VALUE #( FOR t IN lo_report->retention( ls_filter )
                                ( calyear = t-year doctype = t-doctype destroy = t-destroy review = t-review ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_retention ).
      WHEN 'ZC_DH_RPTSECURITY'.
        lt_security = VALUE #( FOR d IN lo_report->security( ls_filter ) ( yearmonth = d-month denied = d-denied ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_security ).
      WHEN 'ZC_DH_RPTSLA'.
        lt_sla = VALUE #( FOR l IN lo_report->sla( ls_filter )
                          ( stepname = l-step_name avghours = l-avg_hours slahours = l-sla_hours latepct = l-late_pct done = l-done ) ).
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_sla ).
    ENDCASE.
  ENDMETHOD.

  METHOD filter.
    " Yalnız eq destekli: her alanın ilk değeri. Aralığa çevrilemeyen süzgeç yok sayılır.
    DATA lt_ranges TYPE if_rap_query_filter=>tt_name_range_pairs.
    TRY.
        lt_ranges = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
        RETURN.
    ENDTRY.
    LOOP AT lt_ranges INTO DATA(ls_range).
      READ TABLE ls_range-range INTO DATA(ls_value) INDEX 1.
      IF sy-subrc <> 0 OR ls_value-option <> 'EQ'.
        CONTINUE.
      ENDIF.
      CASE ls_range-name.
        WHEN 'FROMMONTH'.
          rs-from_month = ls_value-low.
        WHEN 'TOMONTH'.
          rs-to_month = ls_value-low.
        WHEN 'SECTORID'.
          rs-sector_id = ls_value-low.
        WHEN 'REPOID'.
          rs-repo_id = ls_value-low.
        WHEN 'DOCTYPE'.
          rs-doctype = ls_value-low.
      ENDCASE.
    ENDLOOP.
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

  METHOD org_text.
    SELECT SINGLE Text FROM zi_dh_orgtext WHERE OrgId = @iv_org_id INTO @rv.
  ENDMETHOD.
ENDCLASS.
