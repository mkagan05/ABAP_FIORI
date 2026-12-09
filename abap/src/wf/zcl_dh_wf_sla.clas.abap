"! <p class="shorttext synchronized">DocHub flow SLA</p>
"! Görev son tarihi ve SLA durumu (plan M2 Ruling 8): son tarih geçti → gecikmiş;
"! geçen süre SLA'nın %75'i ya da fazlası → riskte; değilse zamanında. SLA'sız görev hep zamanında.
CLASS zcl_dh_wf_sla DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS: BEGIN OF gc_state,
                 on_time TYPE c LENGTH 1 VALUE 'O',
                 risk    TYPE c LENGTH 1 VALUE 'R',
                 late    TYPE c LENGTH 1 VALUE 'L',
               END OF gc_state.

    CLASS-METHODS due
      IMPORTING iv_opened     TYPE timestampl
                iv_hours      TYPE i
      RETURNING VALUE(rv_due) TYPE timestampl.
    CLASS-METHODS state
      IMPORTING iv_opened       TYPE timestampl
                iv_due          TYPE timestampl
                iv_now          TYPE timestampl
      RETURNING VALUE(rv_state) TYPE char1.
ENDCLASS.

CLASS zcl_dh_wf_sla IMPLEMENTATION.
  METHOD due.
    IF iv_hours <= 0 OR iv_opened IS INITIAL.
      RETURN.
    ENDIF.
    rv_due = cl_abap_tstmp=>add( tstmp = iv_opened secs = iv_hours * 3600 ).
  ENDMETHOD.

  METHOD state.
    rv_state = gc_state-on_time.
    IF iv_due IS INITIAL OR iv_opened IS INITIAL.
      RETURN.
    ENDIF.
    IF iv_now > iv_due.
      rv_state = gc_state-late.
      RETURN.
    ENDIF.
    DATA(lv_total) = cl_abap_tstmp=>subtract( tstmp1 = iv_due tstmp2 = iv_opened ).
    DATA(lv_spent) = cl_abap_tstmp=>subtract( tstmp1 = iv_now tstmp2 = iv_opened ).
    IF lv_total > 0 AND lv_spent * 4 >= lv_total * 3.
      rv_state = gc_state-risk.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
