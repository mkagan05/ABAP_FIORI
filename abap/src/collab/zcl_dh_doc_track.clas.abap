"! <p class="shorttext synchronized">DocHub document tracking timeline</p>
"! Belge "Takip" bölümü (plan M3 Ruling 9): özet (şu an kimde, adımda geçen süre, SLA, sürüm, teslim)
"! ve olaylar — denetim kaydı, akış günlüğü, paylaşımlar, dış açılışlar (paylaşım başına tek satır)
"! ve yorumlar, zamana göre artan. Görüntülemeler (erişim günlüğü) bu listeye girmez.
"! Yetki: çağıran (ZCL_DH_Q_COLLAB) belgeyi görebildiğini denetler.
CLASS zcl_dh_doc_track DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_summary,
             holder        TYPE syuname,
             step_name     TYPE string,
             hours_in_step TYPE i,
             sla_hours     TYPE i,
             cur_ver       TYPE i,
             co_by         TYPE syuname,
           END OF ty_summary.
    TYPES: BEGIN OF ty_event,
             at     TYPE timestampl,
             "! UPLOAD INDEX VERSION CO CI FLOW DECIDE MAIL LINK OPEN COMMENT
             kind   TYPE char10,
             uname  TYPE syuname,
             detail TYPE string,
             count  TYPE i,
           END OF ty_event.
    TYPES tt_event TYPE STANDARD TABLE OF ty_event WITH EMPTY KEY.

    CLASS-METHODS summary
      IMPORTING iv_doc    TYPE zdh_uuid
                iv_now    TYPE timestampl
      RETURNING VALUE(rs) TYPE ty_summary.
    CLASS-METHODS events
      IMPORTING iv_doc    TYPE zdh_uuid
      RETURNING VALUE(rt) TYPE tt_event.
ENDCLASS.

CLASS zcl_dh_doc_track IMPLEMENTATION.
  METHOD summary.
    SELECT SINGLE cur_ver, co_by FROM zdh_doc WHERE doc_id = @iv_doc INTO @DATA(ls_doc).
    rs-cur_ver = ls_doc-cur_ver.
    rs-co_by = ls_doc-co_by.

    " Çalışan akışın en son açılan görevi; paralel adımda ilk atanan gösterilir.
    SELECT t~assignee, t~step_id, t~opened_at, i~flow_id, i~ver
      FROM zdh_wf_task AS t
      INNER JOIN zdh_wf_inst AS i ON i~inst_id = t~inst_id
      WHERE i~doc_id = @iv_doc AND i~status = 'R' AND t~status = 'O'
      ORDER BY t~opened_at DESCENDING, t~assignee
      INTO TABLE @DATA(lt_open)
      UP TO 1 ROWS.
    IF lt_open IS INITIAL.
      RETURN.
    ENDIF.
    DATA(ls_task) = lt_open[ 1 ].
    rs-holder = ls_task-assignee.
    SELECT SINGLE name, sla_h FROM zdh_wf_step
      WHERE flow_id = @ls_task-flow_id AND ver = @ls_task-ver AND step_id = @ls_task-step_id
      INTO @DATA(ls_step).
    rs-step_name = COND #( WHEN ls_step-name IS INITIAL THEN CONV string( ls_task-step_id )
                           ELSE condense( CONV string( ls_step-name ) ) ).
    rs-sla_hours = ls_step-sla_h.
    TRY.
        rs-hours_in_step = cl_abap_tstmp=>subtract( tstmp1 = iv_now tstmp2 = ls_task-opened_at ) DIV 3600.
      CATCH cx_parameter_invalid_range cx_parameter_invalid_type.
        CLEAR rs-hours_in_step.
    ENDTRY.
  ENDMETHOD.

  METHOD events.
    SELECT ts, uname, action, detail FROM zdh_audit
      WHERE obj_type = 'DOC' AND obj_id = @iv_doc
      INTO TABLE @DATA(lt_audit).
    LOOP AT lt_audit INTO DATA(ls_audit).
      DATA(lv_kind) = SWITCH char10( ls_audit-action
                                     WHEN 'CREATE' THEN 'UPLOAD'
                                     WHEN 'NEWVER' THEN 'VERSION'
                                     WHEN 'INDEX_ADD' OR 'INDEX_CHG' OR 'INDEX_DEL' THEN 'INDEX'
                                     WHEN 'CO' THEN 'CO'
                                     WHEN 'CI' OR 'CO_FORCE' THEN 'CI' ).
      IF lv_kind IS NOT INITIAL.
        APPEND VALUE #( at = ls_audit-ts kind = lv_kind uname = ls_audit-uname detail = ls_audit-detail count = 1 ) TO rt.
      ENDIF.
    ENDLOOP.

    SELECT l~logged_at, l~event, l~uname, l~detail
      FROM zdh_wf_log AS l
      INNER JOIN zdh_wf_inst AS i ON i~inst_id = l~inst_id
      WHERE i~doc_id = @iv_doc AND ( l~event = 'START' OR l~event = 'DECIDE' )
      INTO TABLE @DATA(lt_log).
    LOOP AT lt_log INTO DATA(ls_log).
      APPEND VALUE #( at     = ls_log-logged_at
                      kind   = COND #( WHEN ls_log-event = 'START' THEN 'FLOW' ELSE 'DECIDE' )
                      uname  = ls_log-uname
                      detail = ls_log-detail
                      count  = 1 ) TO rt.
    ENDLOOP.

    SELECT share_id, kind, recipient, created_by, created_at FROM zdh_share
      WHERE target_kind = 'D' AND target_id = @iv_doc AND ( kind = 'E' OR kind = 'L' )
      INTO TABLE @DATA(lt_share).
    LOOP AT lt_share INTO DATA(ls_share).
      APPEND VALUE #( at     = ls_share-created_at
                      kind   = COND #( WHEN ls_share-kind = 'E' THEN 'MAIL' ELSE 'LINK' )
                      uname  = ls_share-created_by
                      detail = ls_share-recipient
                      count  = 1 ) TO rt.
      " Aynı paylaşımın başarılı açılışları tek satır: ilk açılış zamanı, kaç kez.
      SELECT MIN( opened_at ) AS first_at, COUNT(*) AS opens FROM zdh_share_open
        WHERE share_id = @ls_share-share_id AND open_result = 'O'
        INTO @DATA(ls_opens).
      IF ls_opens-opens > 0.
        APPEND VALUE #( at = ls_opens-first_at kind = 'OPEN' detail = ls_share-recipient count = ls_opens-opens ) TO rt.
      ENDIF.
    ENDLOOP.

    SELECT created_at, uname, text FROM zdh_comment WHERE doc_id = @iv_doc INTO TABLE @DATA(lt_comment).
    LOOP AT lt_comment INTO DATA(ls_comment).
      APPEND VALUE #( at     = ls_comment-created_at
                      kind   = 'COMMENT'
                      uname  = ls_comment-uname
                      detail = COND #( WHEN strlen( ls_comment-text ) > 120
                                       THEN |{ substring( val = ls_comment-text len = 120 ) }…|
                                       ELSE ls_comment-text )
                      count  = 1 ) TO rt.
    ENDLOOP.

    SORT rt STABLE BY at.
  ENDMETHOD.
ENDCLASS.
