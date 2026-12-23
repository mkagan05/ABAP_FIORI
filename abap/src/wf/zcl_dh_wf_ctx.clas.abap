"! <p class="shorttext synchronized">DocHub flow code step context</p>
"! Kod adımı bağlamı (ZIF_DH_WF_CTX): girdiler oluşturulurken eşleme ifadeleriyle hesaplanır,
"! çıktılar set ile toplanır; out_values( ) okur, apply_out( ) eşlenen değişkenlere yazar.
"! Eşleme satırı motorun ZCL_DH_WF_ENGINE=>TY_SYS_MAP tipidir (girdide param+expr, çıktıda param+var).
"! Log için IV_INST/IV_STEP verilmezse log( ) sessizce atlanır; DB yazımı yalnız INSERT zdh_wf_log (COMMIT yok).
CLASS zcl_dh_wf_ctx DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_ctx.

    TYPES tt_map TYPE zcl_dh_wf_engine=>tt_sys_map.
    TYPES: BEGIN OF ty_out,
             param TYPE string,
             val   TYPE zif_dh_wf_expr_env=>ty_val,
           END OF ty_out,
           tt_out TYPE STANDARD TABLE OF ty_out WITH EMPTY KEY.

    "! Girdi ifadeleri io_vars ortamında hesaplanır (hata ZCX_DH olarak yükselir).
    METHODS constructor
      IMPORTING io_vars  TYPE REF TO zcl_dh_wf_vars
                it_in    TYPE tt_map
                it_out   TYPE tt_map
                is_doc   TYPE zdh_doc OPTIONAL
                it_index TYPE zif_dh_wf_ctx=>tt_index OPTIONAL
                iv_inst  TYPE zdh_uuid OPTIONAL
                iv_step  TYPE zdh_wf_step_id OPTIONAL
      RAISING   zcx_dh.
    "! set ile yazılan çıktı değerleri (eşlemedeki sırayla, yazılmayanlar yok).
    METHODS out_values RETURNING VALUE(rt) TYPE tt_out.
    "! Yazılan çıktıları eşlemedeki değişkenlere yazar (var boşsa atlanır); 179/192 yükselir.
    METHODS apply_out RAISING zcx_dh.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_in,
             param TYPE string,
             val   TYPE zif_dh_wf_expr_env=>ty_val,
           END OF ty_in,
           tt_in TYPE SORTED TABLE OF ty_in WITH UNIQUE KEY param.

    DATA mo_vars TYPE REF TO zcl_dh_wf_vars.
    DATA mt_in TYPE tt_in.
    DATA mt_out_map TYPE tt_map.
    DATA mt_out TYPE tt_out.
    DATA ms_doc TYPE zdh_doc.
    DATA mt_index TYPE zif_dh_wf_ctx=>tt_index.
    DATA mv_inst TYPE zdh_uuid.
    DATA mv_step TYPE zdh_wf_step_id.

    CLASS-METHODS pname
      IMPORTING iv_name        TYPE csequence
      RETURNING VALUE(rv_name) TYPE string.
ENDCLASS.

CLASS zcl_dh_wf_ctx IMPLEMENTATION.
  METHOD constructor.
    mo_vars = io_vars.
    mt_out_map = it_out.
    ms_doc = is_doc.
    mt_index = it_index.
    mv_inst = iv_inst.
    mv_step = iv_step.
    LOOP AT mt_out_map ASSIGNING FIELD-SYMBOL(<ls_out>).
      <ls_out>-param = pname( <ls_out>-param ).
    ENDLOOP.
    LOOP AT it_in INTO DATA(ls_in).
      DATA(lv_param) = pname( ls_in-param ).
      IF ls_in-expr IS INITIAL.
        " Boş ifade: NULL (boş metin).
        INSERT VALUE #( param = lv_param val = VALUE #( kind = 'S' ) ) INTO TABLE mt_in.
      ELSE.
        INSERT VALUE #( param = lv_param
                        val   = zcl_dh_wf_expr=>eval( iv_expr = ls_in-expr io_env = CAST #( io_vars ) ) )
               INTO TABLE mt_in.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD pname.
    rv_name = to_upper( condense( CONV string( iv_name ) ) ).
  ENDMETHOD.

  METHOD zif_dh_wf_ctx~get.
    DATA(lv_name) = pname( iv_name ).
    READ TABLE mt_in INTO DATA(ls_in) WITH TABLE KEY param = lv_name.
    IF sy-subrc = 0.
      rs = ls_in-val.
      RETURN.
    ENDIF.
    " Çıktı parametresi set edilmişse okunabilir.
    READ TABLE mt_out INTO DATA(ls_out) WITH KEY param = lv_name.
    IF sy-subrc = 0.
      rs = ls_out-val.
      RETURN.
    ENDIF.
    IF line_exists( mt_out_map[ param = lv_name ] ).
      " Henüz yazılmamış çıktı: NULL.
      rs = VALUE #( kind = 'S' ).
      RETURN.
    ENDIF.
    RAISE EXCEPTION zcx_dh=>create( iv_msgno = '179' iv_v1 = lv_name ).
  ENDMETHOD.

  METHOD zif_dh_wf_ctx~set.
    DATA(lv_name) = pname( iv_name ).
    " Yalnız O yönlü (çıktı eşlemesinde bulunan) parametre yazılabilir.
    IF NOT line_exists( mt_out_map[ param = lv_name ] ).
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '179' iv_v1 = lv_name ).
    ENDIF.
    READ TABLE mt_out ASSIGNING FIELD-SYMBOL(<ls_out>) WITH KEY param = lv_name.
    IF sy-subrc = 0.
      <ls_out>-val = is_val.
    ELSE.
      APPEND VALUE #( param = lv_name val = is_val ) TO mt_out.
    ENDIF.
  ENDMETHOD.

  METHOD zif_dh_wf_ctx~doc.
    rs = ms_doc.
  ENDMETHOD.

  METHOD zif_dh_wf_ctx~index.
    rt = mt_index.
  ENDMETHOD.

  METHOD zif_dh_wf_ctx~log.
    DATA lv_no TYPE i.
    DATA lv_now TYPE timestampl.
    IF mv_inst IS INITIAL.
      RETURN.
    ENDIF.
    " Motorun log( ) yöntemiyle aynı numaralama; DETAIL 220 karakterde kesilir.
    SELECT MAX( log_no ) FROM zdh_wf_log WHERE inst_id = @mv_inst INTO @lv_no.
    GET TIME STAMP FIELD lv_now.
    DATA(ls_log) = VALUE zdh_wf_log( inst_id   = mv_inst
                                     log_no    = lv_no + 1
                                     logged_at = lv_now
                                     step_id   = mv_step
                                     event     = 'DETAIL'
                                     uname     = sy-uname
                                     detail    = substring( val = CONV string( iv_text ) len = nmin( val1 = strlen( CONV string( iv_text ) ) val2 = 220 ) ) ).
    INSERT zdh_wf_log FROM @ls_log.
  ENDMETHOD.

  METHOD out_values.
    " Eşlemedeki sıraya göre yazılan çıktılar.
    LOOP AT mt_out_map INTO DATA(ls_map).
      READ TABLE mt_out INTO DATA(ls_out) WITH KEY param = ls_map-param.
      IF sy-subrc = 0 AND NOT line_exists( rt[ param = ls_map-param ] ).
        APPEND ls_out TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD apply_out.
    LOOP AT mt_out_map INTO DATA(ls_map) WHERE var IS NOT INITIAL.
      READ TABLE mt_out INTO DATA(ls_out) WITH KEY param = ls_map-param.
      IF sy-subrc = 0.
        mo_vars->set( iv_name = ls_map-var is_val = ls_out-val ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
