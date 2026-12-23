"! <p class="shorttext synchronized">DocHub flow condition</p>
"! Kenar koşulunu belgenin değerleriyle değerlendirir (plan M2 Task 2).
"! Özel alanlar DOCTYPE, SECTOR, UNIT, DECISION; diğer adlar indeks alanı.
"! İki taraf sayıya dönüşürse sayısal, değilse büyük/küçük harf duyarsız metin karşılaştırması.
"! C_EXPR doluysa C_FIELD/C_OP/... yok sayılır ve ifade ZCL_DH_WF_EXPR=>EVAL_BOOL ile değerlendirilir.
CLASS zcl_dh_wf_cond DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_index,
             fieldname TYPE c LENGTH 30,
             value     TYPE string,
           END OF ty_index,
           tt_index TYPE SORTED TABLE OF ty_index WITH UNIQUE KEY fieldname.
    TYPES: BEGIN OF ty_ctx,
             doctype       TYPE zdh_doctype,
             sector_id     TYPE zdh_uuid,
             org_id        TYPE zdh_uuid,
             last_decision TYPE zdh_wf_decision,
             "! Güncel sürümde kabul bekleyen değişiklik (plan M4 Ruling 10; yalnız sorulursa hesaplanır).
             pending_changes TYPE i,
             index         TYPE tt_index,
           END OF ty_ctx.

    "! Koşulsuz kenar doğrudur; belgede değeri olmayan alan her işleçle yanlıştır.
    "! İfade hatası (sözdizimi, sıfıra bölme, bilinmeyen değişken, mantıksal olmayan sonuç) yanlıştır;
    "! ileti EV_ERROR'da döner, çağıran ERROR loglar.
    "! IO_ENV verilmezse yalnız IS_CTX'ten belge/indeks ortamı kullanılır (değişken yok → 179 → yanlış).
    CLASS-METHODS eval
      IMPORTING is_edge      TYPE zdh_wf_edge
                is_ctx       TYPE ty_ctx
                io_env       TYPE REF TO zif_dh_wf_expr_env OPTIONAL
      EXPORTING ev_error     TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    "! GUID metnini (tireli ya da değil) karşılaştırma biçimine getirir: büyük harf, tiresiz.
    CLASS-METHODS norm_guid
      IMPORTING iv_text        TYPE csequence
      RETURNING VALUE(rv_text) TYPE string.
  PRIVATE SECTION.
    CLASS-METHODS compare
      IMPORTING iv_value     TYPE string
                iv_op        TYPE csequence
                iv_low       TYPE string
                iv_high      TYPE string
      RETURNING VALUE(rv_ok) TYPE abap_bool.
    CLASS-METHODS to_number
      IMPORTING iv_text      TYPE string
      EXPORTING ev_number    TYPE decfloat34
      RETURNING VALUE(rv_ok) TYPE abap_bool.
ENDCLASS.

CLASS zcl_dh_wf_cond IMPLEMENTATION.
  METHOD eval.
    DATA lv_value TYPE string.
    CLEAR ev_error.
    IF is_edge-c_expr IS NOT INITIAL.
      DATA(lo_env) = COND #( WHEN io_env IS BOUND THEN io_env
                             ELSE CAST zif_dh_wf_expr_env( NEW zcl_dh_wf_vars( iv_inst = VALUE #( )
                                                                               it_defs = VALUE #( )
                                                                               is_ctx  = is_ctx ) ) ).
      TRY.
          rv_ok = zcl_dh_wf_expr=>eval_bool( iv_expr = is_edge-c_expr io_env = lo_env ).
        CATCH zcx_dh INTO DATA(lx_error).
          rv_ok = abap_false.
          ev_error = lx_error->get_text( ).
        CATCH cx_root INTO DATA(lx_sys).
          " Son çare: ifade motorunda beklenmeyen çalışma hatası da yanlış sayılır, motor dökümü olmaz.
          rv_ok = abap_false.
          ev_error = lx_sys->get_text( ).
      ENDTRY.
      RETURN.
    ENDIF.
    IF is_edge-c_field IS INITIAL.
      rv_ok = abap_true.
      RETURN.
    ENDIF.
    DATA(lv_field) = to_upper( condense( is_edge-c_field ) ).
    DATA(lv_low) = condense( CONV string( is_edge-c_low ) ).
    DATA(lv_high) = condense( CONV string( is_edge-c_high ) ).
    CASE lv_field.
      WHEN 'DOCTYPE'.
        lv_value = is_ctx-doctype.
      WHEN 'SECTOR' OR 'UNIT'.
        DATA(lv_guid) = COND zdh_uuid( WHEN lv_field = 'SECTOR' THEN is_ctx-sector_id ELSE is_ctx-org_id ).
        IF lv_guid IS NOT INITIAL.
          lv_value = norm_guid( CONV string( lv_guid ) ).
        ENDIF.
        lv_low = norm_guid( lv_low ).
        lv_high = norm_guid( lv_high ).
      WHEN 'DECISION'.
        lv_value = is_ctx-last_decision.
      WHEN 'PENDING_CHANGES'.
        lv_value = |{ is_ctx-pending_changes }|.
      WHEN OTHERS.
        READ TABLE is_ctx-index WITH TABLE KEY fieldname = CONV ty_index-fieldname( lv_field )
          INTO DATA(ls_index).
        IF sy-subrc = 0.
          lv_value = condense( ls_index-value ).
        ENDIF.
    ENDCASE.
    IF lv_value IS INITIAL.
      RETURN.
    ENDIF.
    rv_ok = compare( iv_value = lv_value iv_op = to_upper( is_edge-c_op ) iv_low = lv_low iv_high = lv_high ).
  ENDMETHOD.

  METHOD norm_guid.
    rv_text = to_upper( replace( val = condense( CONV string( iv_text ) ) sub = `-` with = `` occ = 0 ) ).
  ENDMETHOD.

  METHOD compare.
    DATA lv_n TYPE decfloat34.
    DATA lv_l TYPE decfloat34.
    DATA lv_h TYPE decfloat34.
    IF to_number( EXPORTING iv_text = iv_value IMPORTING ev_number = lv_n ) = abap_true
       AND to_number( EXPORTING iv_text = iv_low IMPORTING ev_number = lv_l ) = abap_true
       AND ( iv_op <> 'BT' OR to_number( EXPORTING iv_text = iv_high IMPORTING ev_number = lv_h ) = abap_true ).
      rv_ok = SWITCH #( iv_op
                        WHEN 'EQ' THEN xsdbool( lv_n = lv_l )
                        WHEN 'NE' THEN xsdbool( lv_n <> lv_l )
                        WHEN 'GT' THEN xsdbool( lv_n > lv_l )
                        WHEN 'LT' THEN xsdbool( lv_n < lv_l )
                        WHEN 'BT' THEN xsdbool( lv_n >= lv_l AND lv_n <= lv_h )
                        WHEN 'CP' THEN xsdbool( contains( val = iv_value sub = iv_low ) ) ).
      RETURN.
    ENDIF.
    DATA(lv_v) = to_upper( iv_value ).
    DATA(lv_lo) = to_upper( iv_low ).
    DATA(lv_hi) = to_upper( iv_high ).
    rv_ok = SWITCH #( iv_op
                      WHEN 'EQ' THEN xsdbool( lv_v = lv_lo )
                      WHEN 'NE' THEN xsdbool( lv_v <> lv_lo )
                      WHEN 'GT' THEN xsdbool( lv_v > lv_lo )
                      WHEN 'LT' THEN xsdbool( lv_v < lv_lo )
                      WHEN 'BT' THEN xsdbool( lv_v >= lv_lo AND lv_v <= lv_hi )
                      WHEN 'CP' THEN xsdbool( lv_lo IS NOT INITIAL AND contains( val = lv_v sub = lv_lo ) ) ).
  ENDMETHOD.

  METHOD to_number.
    CLEAR ev_number.
    IF iv_text IS INITIAL.
      RETURN.
    ENDIF.
    TRY.
        ev_number = CONV decfloat34( iv_text ).
        rv_ok = abap_true.
      CATCH cx_sy_conversion_error.
        rv_ok = abap_false.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
