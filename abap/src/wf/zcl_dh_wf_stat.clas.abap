"! <p class="shorttext synchronized">DocHub flow statistics</p>
"! Akış izleme sayıları (plan M2 Task 8/13): KPI, darboğaz, günlük başlatılan/tamamlanan, akış başına
"! çalışan örnek, ortalama süre ve SLA uyumu. Ortalama ve uyum son 30 günde biten örnek ve görevlerden;
"! gün sınırı verilen saat diliminde. Devredilen (F) görevler sayılmaz.
CLASS zcl_dh_wf_stat DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    CONSTANTS gc_window_days TYPE i VALUE 30.
    TYPES ty_hours TYPE p LENGTH 6 DECIMALS 1.
    TYPES ty_pct TYPE p LENGTH 4 DECIMALS 1.
    TYPES: BEGIN OF ty_kpi,
             open          TYPE i,
             started_today TYPE i,
             avg_hours     TYPE ty_hours,
             sla_pct       TYPE ty_pct,
             late_steps    TYPE i,
             top_late_step TYPE string,
           END OF ty_kpi.
    TYPES: BEGIN OF ty_bottleneck,
             step_name TYPE string,
             on_time   TYPE i,
             risk      TYPE i,
             late      TYPE i,
           END OF ty_bottleneck,
           tt_bottleneck TYPE STANDARD TABLE OF ty_bottleneck WITH EMPTY KEY.
    TYPES: BEGIN OF ty_day,
             day       TYPE d,
             started   TYPE i,
             completed TYPE i,
           END OF ty_day,
           tt_day TYPE STANDARD TABLE OF ty_day WITH EMPTY KEY.
    TYPES: BEGIN OF ty_flow,
             flow_id   TYPE zdh_wf_id,
             running   TYPE i,
             avg_hours TYPE ty_hours,
             sla_pct   TYPE ty_pct,
           END OF ty_flow,
           tt_flow TYPE STANDARD TABLE OF ty_flow WITH EMPTY KEY.

    METHODS constructor
      IMPORTING iv_now   TYPE timestampl OPTIONAL
                iv_tzone TYPE tznzone DEFAULT sy-zonlo.
    METHODS kpi RETURNING VALUE(rs) TYPE ty_kpi.
    "! Hesapta kullanılan an.
    METHODS now RETURNING VALUE(rv) TYPE timestampl.
    "! Açık görevler adım adına göre; en çok gecikenden.
    METHODS bottleneck RETURNING VALUE(rt) TYPE tt_bottleneck.
    "! Bugün dahil son iv_days gün; tamamlanan = C ile biten.
    METHODS daily
      IMPORTING iv_days   TYPE i DEFAULT 30
      RETURNING VALUE(rt) TYPE tt_day.
    METHODS flows RETURNING VALUE(rt) TYPE tt_flow.
    "! Başlangıçtan bitişe (bitmemişse şimdiye) saat.
    METHODS age_hours
      IMPORTING iv_started TYPE timestampl
                iv_ended   TYPE timestampl OPTIONAL
      RETURNING VALUE(rv)  TYPE ty_hours.
    "! Örneğin açık görevlerinden en kötü SLA durumu (L > R > O); açık görev yoksa boş.
    METHODS inst_state
      IMPORTING iv_inst   TYPE zdh_uuid
      RETURNING VALUE(rv) TYPE char1.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_done,
             flow_id    TYPE zdh_wf_id,
             due_at     TYPE timestampl,
             decided_at TYPE timestampl,
           END OF ty_done,
           tt_done TYPE STANDARD TABLE OF ty_done WITH EMPTY KEY.
    DATA mv_now TYPE timestampl.
    DATA mv_tzone TYPE tznzone.
    DATA mv_from TYPE timestampl.

    METHODS day_of
      IMPORTING iv_ts     TYPE timestampl
      RETURNING VALUE(rv) TYPE d.
    METHODS hours
      IMPORTING iv_from   TYPE timestampl
                iv_to     TYPE timestampl
      RETURNING VALUE(rv) TYPE decfloat34.
    METHODS done_tasks RETURNING VALUE(rt) TYPE tt_done.
    METHODS on_time_pct
      IMPORTING it_done   TYPE tt_done
      RETURNING VALUE(rv) TYPE ty_pct.
ENDCLASS.

CLASS zcl_dh_wf_stat IMPLEMENTATION.
  METHOD constructor.
    mv_now = iv_now.
    IF mv_now IS INITIAL.
      GET TIME STAMP FIELD mv_now.
    ENDIF.
    mv_tzone = iv_tzone.
    mv_from = cl_abap_tstmp=>subtractsecs( tstmp = mv_now secs = gc_window_days * 86400 ).
  ENDMETHOD.

  METHOD kpi.
    DATA lv_sum TYPE decfloat34.
    DATA lv_count TYPE i.
    SELECT status, started_at, ended_at FROM zdh_wf_inst
      WHERE status = 'R' OR started_at >= @mv_from OR ended_at >= @mv_from
      INTO TABLE @DATA(lt_inst).
    DATA(lv_today) = day_of( mv_now ).
    LOOP AT lt_inst INTO DATA(ls_inst).
      IF ls_inst-status = 'R'.
        rs-open = rs-open + 1.
      ENDIF.
      IF day_of( ls_inst-started_at ) = lv_today.
        rs-started_today = rs-started_today + 1.
      ENDIF.
      IF ls_inst-status = 'C' AND ls_inst-ended_at >= mv_from.
        lv_sum = lv_sum + hours( iv_from = ls_inst-started_at iv_to = ls_inst-ended_at ).
        lv_count = lv_count + 1.
      ENDIF.
    ENDLOOP.
    IF lv_count > 0.
      rs-avg_hours = round( val = lv_sum / lv_count dec = 1 ).
    ENDIF.
    rs-sla_pct = on_time_pct( done_tasks( ) ).
    DATA(lt_steps) = bottleneck( ).
    LOOP AT lt_steps INTO DATA(ls_step).
      rs-late_steps = rs-late_steps + ls_step-late.
    ENDLOOP.
    IF lt_steps IS NOT INITIAL AND lt_steps[ 1 ]-late > 0.
      rs-top_late_step = lt_steps[ 1 ]-step_name.
    ENDIF.
  ENDMETHOD.

  METHOD bottleneck.
    SELECT t~step_id, t~opened_at, t~due_at, s~name
      FROM zdh_wf_task AS t
        INNER JOIN zdh_wf_inst AS i ON i~inst_id = t~inst_id
        LEFT OUTER JOIN zdh_wf_step AS s ON s~flow_id = i~flow_id AND s~ver = i~ver AND s~step_id = t~step_id
      WHERE t~status = 'O'
      INTO TABLE @DATA(lt_open).
    LOOP AT lt_open INTO DATA(ls_open).
      DATA(lv_name) = COND string( WHEN ls_open-name IS INITIAL THEN CONV string( ls_open-step_id )
                                   ELSE condense( CONV string( ls_open-name ) ) ).
      READ TABLE rt ASSIGNING FIELD-SYMBOL(<ls_row>) WITH KEY step_name = lv_name.
      IF sy-subrc <> 0.
        APPEND VALUE #( step_name = lv_name ) TO rt ASSIGNING <ls_row>.
      ENDIF.
      CASE zcl_dh_wf_sla=>state( iv_opened = ls_open-opened_at iv_due = ls_open-due_at iv_now = mv_now ).
        WHEN zcl_dh_wf_sla=>gc_state-late.
          <ls_row>-late = <ls_row>-late + 1.
        WHEN zcl_dh_wf_sla=>gc_state-risk.
          <ls_row>-risk = <ls_row>-risk + 1.
        WHEN OTHERS.
          <ls_row>-on_time = <ls_row>-on_time + 1.
      ENDCASE.
    ENDLOOP.
    SORT rt BY late DESCENDING risk DESCENDING step_name.
  ENDMETHOD.

  METHOD daily.
    DATA(lv_today) = day_of( mv_now ).
    DATA(lv_first) = CONV d( lv_today - iv_days + 1 ).
    DO iv_days TIMES.
      APPEND VALUE #( day = lv_first + sy-index - 1 ) TO rt.
    ENDDO.
    DATA(lv_from) = cl_abap_tstmp=>subtractsecs( tstmp = mv_now secs = ( iv_days + 1 ) * 86400 ).
    SELECT status, started_at, ended_at FROM zdh_wf_inst
      WHERE started_at >= @lv_from OR ended_at >= @lv_from
      INTO TABLE @DATA(lt_inst).
    LOOP AT lt_inst INTO DATA(ls_inst).
      READ TABLE rt ASSIGNING FIELD-SYMBOL(<ls_day>) WITH KEY day = day_of( ls_inst-started_at ).
      IF sy-subrc = 0.
        <ls_day>-started = <ls_day>-started + 1.
      ENDIF.
      IF ls_inst-status = 'C' AND ls_inst-ended_at IS NOT INITIAL.
        READ TABLE rt ASSIGNING <ls_day> WITH KEY day = day_of( ls_inst-ended_at ).
        IF sy-subrc = 0.
          <ls_day>-completed = <ls_day>-completed + 1.
        ENDIF.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD flows.
    DATA lv_sum TYPE decfloat34.
    DATA lv_count TYPE i.
    SELECT flow_id, status, started_at, ended_at FROM zdh_wf_inst
      WHERE status = 'R' OR ended_at >= @mv_from
      INTO TABLE @DATA(lt_inst).
    DATA(lt_done) = done_tasks( ).
    DATA(lt_ids) = VALUE string_table( FOR i IN lt_inst ( CONV string( i-flow_id ) ) ).
    LOOP AT lt_done INTO DATA(ls_d).
      APPEND CONV string( ls_d-flow_id ) TO lt_ids.
    ENDLOOP.
    SORT lt_ids.
    DELETE ADJACENT DUPLICATES FROM lt_ids.
    LOOP AT lt_ids INTO DATA(lv_id).
      DATA(ls_flow) = VALUE ty_flow( flow_id = lv_id ).
      CLEAR: lv_sum, lv_count.
      LOOP AT lt_inst INTO DATA(ls_inst) WHERE flow_id = ls_flow-flow_id.
        IF ls_inst-status = 'R'.
          ls_flow-running = ls_flow-running + 1.
        ELSEIF ls_inst-status = 'C'.
          lv_sum = lv_sum + hours( iv_from = ls_inst-started_at iv_to = ls_inst-ended_at ).
          lv_count = lv_count + 1.
        ENDIF.
      ENDLOOP.
      IF lv_count > 0.
        ls_flow-avg_hours = round( val = lv_sum / lv_count dec = 1 ).
      ENDIF.
      ls_flow-sla_pct = on_time_pct( VALUE #( FOR d IN lt_done WHERE ( flow_id = ls_flow-flow_id ) ( d ) ) ).
      APPEND ls_flow TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD age_hours.
    IF iv_started IS NOT INITIAL.
      rv = round( val = hours( iv_from = iv_started
                               iv_to   = COND #( WHEN iv_ended IS INITIAL THEN mv_now ELSE iv_ended ) ) dec = 1 ).
    ENDIF.
  ENDMETHOD.

  METHOD inst_state.
    SELECT opened_at, due_at FROM zdh_wf_task WHERE inst_id = @iv_inst AND status = 'O'
      INTO TABLE @DATA(lt_open).
    LOOP AT lt_open INTO DATA(ls_open).
      DATA(lv_state) = zcl_dh_wf_sla=>state( iv_opened = ls_open-opened_at iv_due = ls_open-due_at iv_now = mv_now ).
      IF lv_state = zcl_dh_wf_sla=>gc_state-late
         OR ( lv_state = zcl_dh_wf_sla=>gc_state-risk AND rv <> zcl_dh_wf_sla=>gc_state-late )
         OR rv IS INITIAL.
        rv = lv_state.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD now.
    rv = mv_now.
  ENDMETHOD.

  METHOD day_of.
    IF iv_ts IS NOT INITIAL.
      CONVERT TIME STAMP iv_ts TIME ZONE mv_tzone INTO DATE rv.
    ENDIF.
  ENDMETHOD.

  METHOD hours.
    rv = cl_abap_tstmp=>subtract( tstmp1 = iv_to tstmp2 = iv_from ) / 3600.
  ENDMETHOD.

  METHOD done_tasks.
    SELECT i~flow_id, t~due_at, t~decided_at
      FROM zdh_wf_task AS t INNER JOIN zdh_wf_inst AS i ON i~inst_id = t~inst_id
      WHERE t~status = 'D' AND t~decision <> 'F' AND t~decided_at >= @mv_from
      INTO TABLE @rt.
  ENDMETHOD.

  METHOD on_time_pct.
    IF it_done IS INITIAL.
      RETURN.
    ENDIF.
    DATA lv_ok TYPE i.
    LOOP AT it_done INTO DATA(ls_done).
      IF ls_done-due_at IS INITIAL OR ls_done-decided_at <= ls_done-due_at.
        lv_ok = lv_ok + 1.
      ENDIF.
    ENDLOOP.
    rv = round( val = CONV decfloat34( lv_ok * 100 ) / lines( it_done ) dec = 1 ).
  ENDMETHOD.
ENDCLASS.
