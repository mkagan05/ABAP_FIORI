"! Evrak KPI özel varlığı (plan M5 Ruling 12). Satırlar ZC_DH_Registry'den: DCL kullanıcının gördüklerini bırakır.
CLASS zcl_dh_q_reg DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_rap_query_provider.
ENDCLASS.

CLASS zcl_dh_q_reg IMPLEMENTATION.
  METHOD if_rap_query_provider~select.
    DATA lt_out TYPE STANDARD TABLE OF zc_dh_regkpi WITH EMPTY KEY.
    DATA lt_rows TYPE zcl_dh_reg=>tt_kpi_row.
    TRY.
        SELECT Dir AS dir, RegDate AS reg_date, Status AS status, DueDate AS due_date
          FROM zc_dh_registry
          WHERE Status <> 'D'
          INTO CORRESPONDING FIELDS OF TABLE @lt_rows.
        DATA(ls_kpi) = zcl_dh_reg=>kpi( it_rows  = lt_rows
                                        iv_today = cl_abap_context_info=>get_system_date( ) ).
        lt_out = VALUE #( ( id                = 'X'
                            todayin           = ls_kpi-today_in
                            yesterdayin       = ls_kpi-yesterday_in
                            waiting           = ls_kpi-waiting
                            duethisweek       = ls_kpi-due_this_week
                            overdue           = ls_kpi-overdue
                            oldestoverduedays = ls_kpi-oldest_overdue_days
                            monthout          = ls_kpi-month_out
                            pendingout        = ls_kpi-pending_out ) ).
        IF io_request->is_total_numb_of_rec_requested( ) = abap_true.
          io_response->set_total_number_of_records( lines( lt_out ) ).
        ENDIF.
        IF io_request->is_data_requested( ) = abap_true.
          " Tek satır: sayfa atlanırsa boş döner.
          IF io_request->get_paging( )->get_offset( ) > 0.
            CLEAR lt_out.
          ENDIF.
          io_response->set_data( lt_out ).
        ENDIF.
      CATCH cx_rap_query_provider.
        RETURN.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
