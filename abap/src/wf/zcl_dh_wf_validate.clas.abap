"! <p class="shorttext synchronized">DocHub flow design validation</p>
"! Tasarım doğrulama (plan M2 Task 4): tek başlangıç, bitiş var, her adımın çıkışı var,
"! her adıma başlangıçtan ulaşılır, kapıda en çok bir koşulsuz dal, görev adımlarında atama;
"! uyarılar: sağlayıcısız e-imza, M2'de çalışmayan adımlar (sap, timer, sub — Ruling 2).
"! İfadeler (C_EXPR): 178/182 sözdizimi, 179 bilinmeyen değişken, 193 bilinmeyen fonksiyon (kenarın kaynak adımında).
"! Değişkenler: 180 geçersiz ya da ayrılmış ad, 192 tipe uymayan başlangıç değeri.
"! Sistem adımları (sap/code, yalnız tasarım; FM ya da sınıf çağrılmaz): 184 FM, 185 sınıf izin listesinde değil
"! (boş sınıf da 185, '?'), 186 zorunlu girdi eşlenmemiş (FM: IMPORTING ve OPTIONAL değil; sınıf: I ve mandatory;
"! TABLES/CHANGING zorunlu sayılmaz), 187 onError=branch ama hata kenarı yok, in/out ifadeleri 178/179/193,
"! out hedefi ve returnVar tanımsız değişken 179. func'ı boş sap adımı eski gibi atlanır (denetlenmez).
"! Atama adımı (assign) satırları: 178 sözdizimi, 180 ad, ifade denetimi 178/179/193.
"! Koşulsuz kenar (C_FIELD ve C_EXPR boş; iade ve hata kenarları sayılmaz): geçitte birden çoğu 083, diğer adımlarda 183.
CLASS zcl_dh_wf_validate DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_issue,
             severity TYPE c LENGTH 1,
             msgno    TYPE symsgno,
             step_id  TYPE zdh_wf_step_id,
             "! İleti değişkenleri &1..&4; V1 boşsa &1 = STEP_ID (adım iletileri).
             v1       TYPE symsgv,
             v2       TYPE symsgv,
             v3       TYPE symsgv,
             v4       TYPE symsgv,
           END OF ty_issue,
           tt_issue TYPE STANDARD TABLE OF ty_issue WITH EMPTY KEY.

    CLASS-METHODS check
      IMPORTING is_graph      TYPE zcl_dh_wf_graph=>ty_graph
      RETURNING VALUE(rt)     TYPE tt_issue.
    "! İleti metni (kullanıcı dilinde), ör. "Step n4 has no outgoing connection".
    CLASS-METHODS text
      IMPORTING is_issue       TYPE ty_issue
      RETURNING VALUE(rv_text) TYPE string.
    "! Yayın engeli için istisna: aynı ileti numarası ve değişkenler.
    CLASS-METHODS to_exception
      IMPORTING is_issue  TYPE ty_issue
      RETURNING VALUE(ro) TYPE REF TO zcx_dh.
  PRIVATE SECTION.
    CLASS-METHODS v1
      IMPORTING is_issue  TYPE ty_issue
      RETURNING VALUE(rv) TYPE symsgv.
    CLASS-METHODS has_provider
      IMPORTING iv_settings  TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS check_vars
      IMPORTING is_graph  TYPE zcl_dh_wf_graph=>ty_graph
      CHANGING  ct        TYPE tt_issue.
    CLASS-METHODS check_system
      IMPORTING is_graph  TYPE zcl_dh_wf_graph=>ty_graph
                is_step   TYPE zdh_wf_step
      CHANGING  ct        TYPE tt_issue.
    CLASS-METHODS check_assign
      IMPORTING is_graph  TYPE zcl_dh_wf_graph=>ty_graph
                is_step   TYPE zdh_wf_step
      CHANGING  ct        TYPE tt_issue.
    CLASS-METHODS add_expr_msgs
      IMPORTING is_graph  TYPE zcl_dh_wf_graph=>ty_graph
                iv_step   TYPE zdh_wf_step_id
                iv_expr   TYPE string
      CHANGING  ct        TYPE tt_issue.
    CLASS-METHODS check_exprs
      IMPORTING is_graph  TYPE zcl_dh_wf_graph=>ty_graph
      CHANGING  ct        TYPE tt_issue.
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
      DATA(lv_plain) = REDUCE i( INIT n = 0 FOR e IN is_graph-edges
                                 WHERE ( src = ls_step-step_id AND is_return = abap_false AND is_error = abap_false
                                         AND c_field IS INITIAL AND c_expr IS INITIAL )
                                 NEXT n = n + 1 ).
      IF lv_plain > 1.
        APPEND VALUE #( severity = 'E' msgno = COND #( WHEN ls_step-kind = 'gateway' THEN '083' ELSE '183' )
                        step_id  = ls_step-step_id ) TO rt.
      ENDIF.
      CASE ls_step-kind.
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
        WHEN 'sap' OR 'code'.
          check_system( EXPORTING is_graph = is_graph is_step = ls_step CHANGING ct = rt ).
        WHEN 'assign'.
          check_assign( EXPORTING is_graph = is_graph is_step = ls_step CHANGING ct = rt ).
        WHEN 'timer' OR 'sub'.
          APPEND VALUE #( severity = 'W' msgno = '086' step_id = ls_step-step_id ) TO rt.
      ENDCASE.
    ENDLOOP.

    check_vars( EXPORTING is_graph = is_graph CHANGING ct = rt ).
    check_exprs( EXPORTING is_graph = is_graph CHANGING ct = rt ).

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

  METHOD check_vars.
    LOOP AT is_graph-vars INTO DATA(ls_var).
      DATA(lv_name) = condense( CONV string( ls_var-name ) ).
      IF NOT matches( val = lv_name pcre = `^[A-Z][A-Z0-9_]{0,29}$` )
         OR lv_name = `DOC` OR lv_name = `IDX` OR lv_name = `TRUE` OR lv_name = `FALSE`
         OR lv_name = `NULL` OR lv_name = `AND` OR lv_name = `OR` OR lv_name = `NOT`.
        APPEND VALUE #( severity = 'E' msgno = '180' v1 = lv_name ) TO ct.
        CONTINUE.
      ENDIF.
      TRY.
          zcl_dh_wf_vars=>to_stored( iv_name = lv_name iv_vtype = ls_var-vtype is_val = VALUE #( kind = 'S' s = ls_var-init ) ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( severity = 'E' msgno = '192'
                          v1 = lx_error->if_t100_dyn_msg~msgv1 v2 = lx_error->if_t100_dyn_msg~msgv2 ) TO ct.
      ENDTRY.
    ENDLOOP.
  ENDMETHOD.

  METHOD add_expr_msgs.
    LOOP AT zcl_dh_wf_expr=>check_msgs( iv_expr = iv_expr it_vars = is_graph-vars ) INTO DATA(ls_msg).
      APPEND VALUE #( severity = 'E' msgno = ls_msg-msgno step_id = iv_step
                      v1 = ls_msg-v1 v2 = ls_msg-v2 v3 = ls_msg-v3 v4 = ls_msg-v4 ) TO ct.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_assign.
    LOOP AT zcl_dh_wf_engine=>assign_lines( is_step-settings ) INTO DATA(lv_line).
      TRY.
          DATA(ls_asg) = zcl_dh_wf_engine=>parse_assign( lv_line ).
        CATCH zcx_dh INTO DATA(lx_error).
          APPEND VALUE #( severity = 'E' msgno = lx_error->if_t100_message~t100key-msgno step_id = is_step-step_id
                          v1 = lx_error->if_t100_dyn_msg~msgv1 v2 = lx_error->if_t100_dyn_msg~msgv2 ) TO ct.
          CONTINUE.
      ENDTRY.
      " Hedef değişken tanımlı olmalı; sağ taraf ifade denetiminden geçer.
      IF NOT line_exists( is_graph-vars[ name = ls_asg-name ] ).
        APPEND VALUE #( severity = 'E' msgno = '179' step_id = is_step-step_id v1 = ls_asg-name ) TO ct.
      ENDIF.
      add_expr_msgs( EXPORTING is_graph = is_graph iv_step = is_step-step_id iv_expr = ls_asg-expr CHANGING ct = ct ).
    ENDLOOP.
  ENDMETHOD.

  METHOD check_system.
    DATA lt_params TYPE zcl_dh_wf_iface=>tt_param.
    DATA lt_act TYPE zif_dh_wf_action=>tt_param.
    DATA lt_names TYPE string_table.
    DATA(ls_set) = zcl_dh_wf_engine=>settings_sys( is_step-settings ).
    DATA(lv_id) = is_step-step_id.

    " Eski func'sız sap adımı atlanır; boş sınıflı kod adımı reddedilir.
    IF is_step-kind = 'sap' AND ls_set-func IS INITIAL.
      APPEND VALUE #( severity = 'W' msgno = '086' step_id = lv_id ) TO ct.
      RETURN.
    ENDIF.

    IF is_step-kind = 'sap'.
      IF zcl_dh_wf_iface=>is_allowed_func( ls_set-func ) = abap_false.
        APPEND VALUE #( severity = 'E' msgno = '184' step_id = lv_id v1 = CONV #( ls_set-func ) ) TO ct.
      ELSE.
        TRY.
            lt_params = zcl_dh_wf_iface=>func_params( ls_set-func ).
          CATCH zcx_dh INTO DATA(lx_func).
            APPEND VALUE #( severity = 'E' msgno = lx_func->if_t100_message~t100key-msgno step_id = lv_id
                            v1 = lx_func->if_t100_dyn_msg~msgv1 ) TO ct.
        ENDTRY.
        LOOP AT lt_params INTO DATA(ls_par) WHERE kind = 'I' AND optional = abap_false.
          IF NOT line_exists( ls_set-in[ param = to_upper( ls_par-name ) ] ).
            APPEND VALUE #( severity = 'E' msgno = '186' step_id = lv_id
                            v1 = CONV #( to_upper( ls_par-name ) ) v2 = CONV #( lv_id ) ) TO ct.
          ENDIF.
        ENDLOOP.
      ENDIF.
    ELSE.
      IF zcl_dh_wf_iface=>is_allowed_class( ls_set-class ) = abap_false.
        APPEND VALUE #( severity = 'E' msgno = '185' step_id = lv_id
                        v1 = COND #( WHEN ls_set-class IS INITIAL THEN '?' ELSE CONV #( ls_set-class ) ) ) TO ct.
      ELSE.
        TRY.
            lt_act = zcl_dh_wf_iface=>class_params( ls_set-class ).
          CATCH zcx_dh INTO DATA(lx_class).
            APPEND VALUE #( severity = 'E' msgno = lx_class->if_t100_message~t100key-msgno step_id = lv_id
                            v1 = lx_class->if_t100_dyn_msg~msgv1 ) TO ct.
        ENDTRY.
        LOOP AT lt_act INTO DATA(ls_act) WHERE direction = 'I' AND mandatory = abap_true.
          IF NOT line_exists( ls_set-in[ param = to_upper( ls_act-name ) ] ).
            APPEND VALUE #( severity = 'E' msgno = '186' step_id = lv_id
                            v1 = CONV #( to_upper( ls_act-name ) ) v2 = CONV #( lv_id ) ) TO ct.
          ENDIF.
        ENDLOOP.
      ENDIF.
    ENDIF.

    " Hatada dallan: hata kenarı şart.
    IF ls_set-on_error = `branch` AND NOT line_exists( is_graph-edges[ src = lv_id is_error = abap_true ] ).
      APPEND VALUE #( severity = 'E' msgno = '187' step_id = lv_id ) TO ct.
    ENDIF.

    " in ifadeleri; out hedefleri ve returnVar tanımlı değişken olmalı.
    LOOP AT ls_set-in INTO DATA(ls_in) WHERE expr IS NOT INITIAL.
      add_expr_msgs( EXPORTING is_graph = is_graph iv_step = lv_id iv_expr = ls_in-expr CHANGING ct = ct ).
    ENDLOOP.
    lt_names = VALUE #( FOR o IN ls_set-out WHERE ( var IS NOT INITIAL ) ( o-var ) ).
    IF ls_set-return_var IS NOT INITIAL.
      APPEND ls_set-return_var TO lt_names.
    ENDIF.
    LOOP AT lt_names INTO DATA(lv_var).
      IF NOT line_exists( is_graph-vars[ name = lv_var ] ).
        APPEND VALUE #( severity = 'E' msgno = '179' step_id = lv_id v1 = CONV #( lv_var ) ) TO ct.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_exprs.
    LOOP AT is_graph-edges INTO DATA(ls_edge) WHERE c_expr IS NOT INITIAL.
      LOOP AT zcl_dh_wf_expr=>check_msgs( iv_expr = ls_edge-c_expr it_vars = is_graph-vars ) INTO DATA(ls_msg).
        APPEND VALUE #( severity = 'E' msgno = ls_msg-msgno step_id = ls_edge-src
                        v1 = ls_msg-v1 v2 = ls_msg-v2 v3 = ls_msg-v3 v4 = ls_msg-v4 ) TO ct.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD v1.
    rv = COND #( WHEN is_issue-v1 IS NOT INITIAL THEN is_issue-v1 ELSE is_issue-step_id ).
  ENDMETHOD.

  METHOD text.
    DATA(lv_v1) = v1( is_issue ).
    MESSAGE ID 'ZDH' TYPE 'S' NUMBER is_issue-msgno
      WITH lv_v1 is_issue-v2 is_issue-v3 is_issue-v4 INTO rv_text.
  ENDMETHOD.

  METHOD to_exception.
    ro = zcx_dh=>create( iv_msgno = is_issue-msgno iv_v1 = v1( is_issue )
                         iv_v2 = is_issue-v2 iv_v3 = is_issue-v3 iv_v4 = is_issue-v4 ).
  ENDMETHOD.
ENDCLASS.
