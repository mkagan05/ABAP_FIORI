"! <p class="shorttext synchronized">DocHub system statistics query</p>
"! ZC_DH_RepoStat, ZC_DH_RepoMonth ve ZC_DH_RptServerMs: ZCL_DH_SYS_STAT'ı çağırır; sıralama ve
"! sayfalama burada. Yalnız yönetici (ZDH_APP 02); diğerlerine boş sonuç.
CLASS zcl_dh_q_sys DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
  PRIVATE SECTION.
    METHODS respond
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_rows     TYPE STANDARD TABLE
      RAISING   cx_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_q_sys IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_stat TYPE STANDARD TABLE OF zc_dh_repostat WITH EMPTY KEY.
    DATA lt_month TYPE STANDARD TABLE OF zc_dh_repomonth WITH EMPTY KEY.
    DATA lt_ms TYPE STANDARD TABLE OF zc_dh_rptserverms WITH EMPTY KEY.
    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).

    CASE io_request->get_entity_id( ).
      WHEN 'ZC_DH_REPOSTAT'.
        IF lv_admin = abap_true.
          lt_stat = VALUE #( FOR r IN zcl_dh_sys_stat=>repo_stats( )
                             ( repoid = r-repo_id descr = r-descr serverid = r-server_id secmode = r-sec_mode
                               serverstatus = r-server_status docs = r-docs bytes = r-bytes growth = r-growth
                               doctypes = r-doctypes ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_stat ).
      WHEN 'ZC_DH_REPOMONTH'.
        IF lv_admin = abap_true.
          lt_month = VALUE #( FOR m IN zcl_dh_sys_stat=>repo_months( )
                              ( serverid = m-server_id month = m-month bytes = m-bytes ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_month ).
      WHEN 'ZC_DH_RPTSERVERMS'.
        IF lv_admin = abap_true.
          lt_ms = VALUE #( FOR s IN zcl_dh_sys_stat=>server_ms( )
                           ( day = s-day serverid = s-server_id avgms = s-avg_ms calls = s-calls ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_ms ).
    ENDCASE.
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
