"! <p class="shorttext synchronized">DocHub flow virtual elements</p>
"! Sanal alanlar (hesap ZCL_DH_WF_STAT / ZCL_DH_WF_SLA'da, orada test edilir):
"! ZC_DH_Task SlaState; ZC_DH_FlowInstance AgeHours, SlaState; ZC_DH_Flow Running, AvgHours, SlaPct,
"! NeedsAdmin (ZCL_DH_WF_DESIGN=>needs_admin, satırın sürümü).
"! Varlık, satırdaki alanlardan anlaşılır (TaskId → görev, InstId → örnek, diğer → akış).
CLASS zcl_dh_wf_calc DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES if_sadl_exit_calc_element_read.
ENDCLASS.

CLASS zcl_dh_wf_calc IMPLEMENTATION.
  METHOD if_sadl_exit_calc_element_read~get_calculation_info.
    CASE iv_entity.
      WHEN 'ZC_DH_TASK'.
        et_requested_orig_elements = VALUE #( ( `OPENEDAT` ) ( `DUEAT` ) ( `STATUS` ) ).
      WHEN 'ZC_DH_FLOWINSTANCE'.
        et_requested_orig_elements = VALUE #( ( `INSTID` ) ( `STARTEDAT` ) ( `ENDEDAT` ) ( `STATUS` ) ).
      WHEN 'ZC_DH_FLOW'.
        et_requested_orig_elements = VALUE #( ( `FLOWID` ) ( `VER` ) ).
    ENDCASE.
    IF it_requested_calc_elements IS INITIAL.
      CLEAR et_requested_orig_elements.
    ENDIF.
  ENDMETHOD.

  METHOD if_sadl_exit_calc_element_read~calculate.
    FIELD-SYMBOLS <lv_value> TYPE any.
    FIELD-SYMBOLS <lv_target> TYPE any.
    DATA lt_flows TYPE zcl_dh_wf_stat=>tt_flow.
    DATA(lo_stat) = NEW zcl_dh_wf_stat( ).

    LOOP AT it_original_data ASSIGNING FIELD-SYMBOL(<ls_orig>).
      DATA(lv_row) = sy-tabix.
      READ TABLE ct_calculated_data INDEX lv_row ASSIGNING FIELD-SYMBOL(<ls_calc>).
      IF sy-subrc <> 0.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT 'TASKID' OF STRUCTURE <ls_orig> TO <lv_value>.
      IF sy-subrc = 0.
        " Görev: açıkken SLA durumu.
        ASSIGN COMPONENT 'STATUS' OF STRUCTURE <ls_orig> TO <lv_value>.
        DATA(lv_status) = CONV char1( <lv_value> ).
        ASSIGN COMPONENT 'OPENEDAT' OF STRUCTURE <ls_orig> TO <lv_value>.
        DATA(lv_opened) = CONV timestampl( <lv_value> ).
        ASSIGN COMPONENT 'DUEAT' OF STRUCTURE <ls_orig> TO <lv_value>.
        DATA(lv_due) = CONV timestampl( <lv_value> ).
        ASSIGN COMPONENT 'SLASTATE' OF STRUCTURE <ls_calc> TO <lv_target>.
        IF sy-subrc = 0 AND lv_status = 'O'.
          <lv_target> = zcl_dh_wf_sla=>state( iv_opened = lv_opened iv_due = lv_due iv_now = lo_stat->now( ) ).
        ENDIF.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT 'INSTID' OF STRUCTURE <ls_orig> TO <lv_value>.
      IF sy-subrc = 0.
        DATA(lv_inst) = CONV zdh_uuid( <lv_value> ).
        ASSIGN COMPONENT 'STARTEDAT' OF STRUCTURE <ls_orig> TO <lv_value>.
        DATA(lv_started) = CONV timestampl( <lv_value> ).
        ASSIGN COMPONENT 'ENDEDAT' OF STRUCTURE <ls_orig> TO <lv_value>.
        DATA(lv_ended) = CONV timestampl( <lv_value> ).
        ASSIGN COMPONENT 'AGEHOURS' OF STRUCTURE <ls_calc> TO <lv_target>.
        IF sy-subrc = 0.
          <lv_target> = lo_stat->age_hours( iv_started = lv_started iv_ended = lv_ended ).
        ENDIF.
        ASSIGN COMPONENT 'SLASTATE' OF STRUCTURE <ls_calc> TO <lv_target>.
        IF sy-subrc = 0.
          <lv_target> = lo_stat->inst_state( lv_inst ).
        ENDIF.
        CONTINUE.
      ENDIF.
      ASSIGN COMPONENT 'FLOWID' OF STRUCTURE <ls_orig> TO <lv_value>.
      IF sy-subrc = 0.
        IF lt_flows IS INITIAL.
          lt_flows = lo_stat->flows( ).
        ENDIF.
        READ TABLE lt_flows INTO DATA(ls_flow) WITH KEY flow_id = <lv_value>.
        IF sy-subrc <> 0.
          CLEAR ls_flow.
        ENDIF.
        ASSIGN COMPONENT 'RUNNING' OF STRUCTURE <ls_calc> TO <lv_target>.
        IF sy-subrc = 0.
          <lv_target> = ls_flow-running.
        ENDIF.
        ASSIGN COMPONENT 'AVGHOURS' OF STRUCTURE <ls_calc> TO <lv_target>.
        IF sy-subrc = 0.
          <lv_target> = ls_flow-avg_hours.
        ENDIF.
        ASSIGN COMPONENT 'SLAPCT' OF STRUCTURE <ls_calc> TO <lv_target>.
        IF sy-subrc = 0.
          <lv_target> = ls_flow-sla_pct.
        ENDIF.
        ASSIGN COMPONENT 'NEEDSADMIN' OF STRUCTURE <ls_calc> TO <lv_target>.
        IF sy-subrc = 0.
          DATA(lv_flow) = CONV zdh_wf_id( <lv_value> ).
          ASSIGN COMPONENT 'VER' OF STRUCTURE <ls_orig> TO <lv_value>.
          DATA(lv_ver) = COND i( WHEN sy-subrc = 0 THEN <lv_value> ).
          <lv_target> = zcl_dh_wf_design=>needs_admin( iv_flow = lv_flow iv_ver = lv_ver ).
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
