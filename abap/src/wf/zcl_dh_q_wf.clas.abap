"! <p class="shorttext synchronized">DocHub flow monitor query</p>
"! ZC_DH_FlowKpi / FlowBottleneck / FlowDaily: hesap ZCL_DH_WF_STAT (test edilir). Akış izleme
"! yöneticinindir (ZDH_APP 02); diğer kullanıcılara boş döner.
CLASS zcl_dh_q_wf DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
  PRIVATE SECTION.
    METHODS respond
      IMPORTING io_request  TYPE REF TO if_rap_query_request
                io_response TYPE REF TO if_rap_query_response
      CHANGING  ct_rows     TYPE STANDARD TABLE
      RAISING   cx_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_q_wf IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_kpi TYPE STANDARD TABLE OF zc_dh_flowkpi WITH EMPTY KEY.
    DATA lt_neck TYPE STANDARD TABLE OF zc_dh_flowbottleneck WITH EMPTY KEY.
    DATA lt_daily TYPE STANDARD TABLE OF zc_dh_flowdaily WITH EMPTY KEY.

    DATA(lv_admin) = zcl_dh_auth=>get( )->is_admin( ).
    DATA(lo_stat) = NEW zcl_dh_wf_stat( ).
    CASE io_request->get_entity_id( ).
      WHEN 'ZC_DH_FLOWKPI'.
        IF lv_admin = abap_true.
          DATA(ls_kpi) = lo_stat->kpi( ).
          lt_kpi = VALUE #( ( id           = 'X'
                              opencount    = ls_kpi-open
                              startedtoday = ls_kpi-started_today
                              avghours     = ls_kpi-avg_hours
                              slapct       = ls_kpi-sla_pct
                              latesteps    = ls_kpi-late_steps
                              toplatestep  = ls_kpi-top_late_step ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_kpi ).
      WHEN 'ZC_DH_FLOWBOTTLENECK'.
        IF lv_admin = abap_true.
          lt_neck = VALUE #( FOR b IN lo_stat->bottleneck( )
                             ( stepname = b-step_name ontime = b-on_time risk = b-risk late = b-late ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_neck ).
      WHEN 'ZC_DH_FLOWDAILY'.
        IF lv_admin = abap_true.
          lt_daily = VALUE #( FOR d IN lo_stat->daily( )
                              ( statdate = d-day started = d-started completed = d-completed ) ).
        ENDIF.
        respond( EXPORTING io_request = io_request io_response = io_response CHANGING ct_rows = lt_daily ).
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
      " Sayfalama okunmazsa RAP isteği keser; $skip/$top burada uygulanır (zcl_dh_q_report ile aynı).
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
