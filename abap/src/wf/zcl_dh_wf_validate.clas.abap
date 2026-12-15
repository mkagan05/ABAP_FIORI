"! <p class="shorttext synchronized">DocHub flow design validation</p>
"! Tasarım doğrulama (plan M2 Task 4): tek başlangıç, bitiş var, her adımın çıkışı var,
"! her adıma başlangıçtan ulaşılır, kapıda en çok bir koşulsuz dal, görev adımlarında atama;
"! uyarılar: sağlayıcısız e-imza, M2'de çalışmayan adımlar (sap, timer, sub — Ruling 2).
CLASS zcl_dh_wf_validate DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_issue,
             severity TYPE c LENGTH 1,
             msgno    TYPE symsgno,
             step_id  TYPE zdh_wf_step_id,
           END OF ty_issue,
           tt_issue TYPE STANDARD TABLE OF ty_issue WITH EMPTY KEY.

    CLASS-METHODS check
      IMPORTING is_graph      TYPE zcl_dh_wf_graph=>ty_graph
      RETURNING VALUE(rt)     TYPE tt_issue.
    "! İleti metni (kullanıcı dilinde), ör. "Step n4 has no outgoing connection".
    CLASS-METHODS text
      IMPORTING is_issue       TYPE ty_issue
      RETURNING VALUE(rv_text) TYPE string.
  PRIVATE SECTION.
    CLASS-METHODS has_provider
      IMPORTING iv_settings  TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_wf_validate IMPLEMENTATION.
  METHOD check.
    DATA lt_seen TYPE SORTED TABLE OF zdh_wf_step_id WITH UNIQUE KEY table_line.
    DATA lt_queue TYPE STANDARD TABLE OF zdh_wf_step_id WITH EMPTY KEY.

    DATA(lt_starts) = VALUE zcl_dh_wf_graph=>tt_step( FOR s IN is_graph-steps WHERE ( kind = 'start' ) ( s ) ).
    IF lines( lt_starts ) <> 1.
      APPEND VALUE #( severity = 'E' msgno = '079' ) TO rt.
    ENDIF.
    IF NOT line_exists( is_graph-steps[ kind = 'end' ] ).
      APPEND VALUE #( severity = 'E' msgno = '080' ) TO rt.
    ENDIF.

    LOOP AT is_graph-steps INTO DATA(ls_step).
      IF ls_step-kind <> 'end' AND NOT line_exists( is_graph-edges[ src = ls_step-step_id ] ).
        APPEND VALUE #( severity = 'E' msgno = '081' step_id = ls_step-step_id ) TO rt.
      ENDIF.
      CASE ls_step-kind.
        WHEN 'gateway'.
          DATA(lv_plain) = REDUCE i( INIT n = 0 FOR e IN is_graph-edges
                                     WHERE ( src = ls_step-step_id AND is_return = abap_false AND c_field IS INITIAL )
                                     NEXT n = n + 1 ).
          IF lv_plain > 1.
            APPEND VALUE #( severity = 'E' msgno = '083' step_id = ls_step-step_id ) TO rt.
          ENDIF.
        WHEN 'task' OR 'parallel' OR 'review'.
          IF ls_step-assign_kind IS INITIAL
             OR ( ls_step-assign_kind = 'role' AND ls_step-role_id IS INITIAL )
             OR ( ls_step-assign_kind = 'user' AND ls_step-uname IS INITIAL ).
            APPEND VALUE #( severity = 'E' msgno = '084' step_id = ls_step-step_id ) TO rt.
          ENDIF.
        WHEN 'esign'.
          IF has_provider( ls_step-settings ) = abap_false.
            APPEND VALUE #( severity = 'W' msgno = '085' step_id = ls_step-step_id ) TO rt.
          ENDIF.
        WHEN 'sap' OR 'timer' OR 'sub'.
          APPEND VALUE #( severity = 'W' msgno = '086' step_id = ls_step-step_id ) TO rt.
      ENDCASE.
    ENDLOOP.

    " Ulaşılabilirlik: başlangıçtan tüm kenarlar (iade dahil) boyunca.
    IF lines( lt_starts ) = 1.
      APPEND lt_starts[ 1 ]-step_id TO lt_queue.
      INSERT lt_starts[ 1 ]-step_id INTO TABLE lt_seen.
      WHILE lt_queue IS NOT INITIAL.
        DATA(lv_id) = lt_queue[ 1 ].
        DELETE lt_queue INDEX 1.
        LOOP AT is_graph-edges INTO DATA(ls_edge) WHERE src = lv_id.
          INSERT ls_edge-tgt INTO TABLE lt_seen.
          IF sy-subrc = 0.
            APPEND ls_edge-tgt TO lt_queue.
          ENDIF.
        ENDLOOP.
      ENDWHILE.
      LOOP AT is_graph-steps INTO ls_step.
        IF NOT line_exists( lt_seen[ table_line = ls_step-step_id ] ).
          APPEND VALUE #( severity = 'E' msgno = '082' step_id = ls_step-step_id ) TO rt.
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.

  METHOD has_provider.
    FIND PCRE `"provider"\s*:\s*"[^"]+"` IN iv_settings.
    rv_ok = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD text.
    MESSAGE ID 'ZDH' TYPE 'S' NUMBER is_issue-msgno WITH is_issue-step_id INTO rv_text.
  ENDMETHOD.
ENDCLASS.
