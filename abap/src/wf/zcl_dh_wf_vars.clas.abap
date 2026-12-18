"! <p class="shorttext synchronized">DocHub flow variables</p>
"! Bir akış örneğinin değişken deposu (ZDH_WF_VAR) ve ifade dilinin ortamı (ZIF_DH_WF_EXPR_ENV).
"! Saklama biçimi (VALUE metni): N to_text (ondalık nokta, üssüz), D YYYYMMDD, B TRUE/FALSE, S olduğu gibi.
"! Boş değer NULL'dur ve her tipte boş metin (S) olarak okunur.
"! Belge alanları bağlamdan (zcl_dh_wf_cond ile aynı biçim), TITLE belgeden, BOTYPE/BOKEY ZDH_DOC_OBJ ilk satırından.
"! DB yazımı yalnız MODIFY zdh_wf_var; COMMIT yok (çağıranın LUW'u).
"! IV_INST boşsa DB'ye dokunulmaz (koşulun ortamsız değerlendirmesi için yalnız belge/indeks ortamı).
CLASS zcl_dh_wf_vars DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_expr_env.

    TYPES: BEGIN OF ty_name_value,
             name  TYPE zdh_wf_vname,
             value TYPE string,
           END OF ty_name_value,
           tt_name_value TYPE STANDARD TABLE OF ty_name_value WITH EMPTY KEY.

    METHODS constructor
      IMPORTING iv_inst TYPE zdh_uuid
                it_defs TYPE zcl_dh_wf_graph=>tt_var
                is_ctx  TYPE zcl_dh_wf_cond=>ty_ctx
                is_doc  TYPE zdh_doc OPTIONAL.
    "! Henüz VAR satırı olmayan tanımlara INIT yazar; tipe uymayan INIT boş (NULL) yazılır.
    METHODS init.
    "! 179 tanımsız ad, 192 tipe uymayan değer.
    METHODS set
      IMPORTING iv_name TYPE csequence
                is_val  TYPE zif_dh_wf_expr_env=>ty_val
      RAISING   zcx_dh.
    "! Tanım sırasıyla tüm değişkenler ve saklanan değerleri.
    METHODS get_all
      RETURNING VALUE(rt) TYPE tt_name_value.
    "! Değeri tipin saklama biçimine getirir; uymazsa ZCX_DH 192 (&1 ad, &2 değer).
    CLASS-METHODS to_stored
      IMPORTING iv_name        TYPE csequence
                iv_vtype       TYPE zdh_wf_vtype
                is_val         TYPE zif_dh_wf_expr_env=>ty_val
      RETURNING VALUE(rv_text) TYPE string
      RAISING   zcx_dh.
    "! Günlük ve kuyruk hatası için değersiz metin: 192 &2'de değer taşır → yalnız değişken adı
    "! (iv_system: 189 ile, değilse 192 &2 boş); iv_system'de 178 (bağlamdan ifade parçası/değer) → 189
    "! sınıf adıyla; diğerleri iletinin kendisi (179/180/193 ad, 181/182 metinsiz, 178 işleç/belirteç).
    CLASS-METHODS safe_text
      IMPORTING ix_error  TYPE REF TO zcx_dh
                iv_system TYPE abap_bool DEFAULT abap_false
                iv_class  TYPE csequence OPTIONAL
      RETURNING VALUE(rv) TYPE string.
  PRIVATE SECTION.
    TYPES tt_value TYPE SORTED TABLE OF ty_name_value WITH UNIQUE KEY name.

    DATA mv_inst TYPE zdh_uuid.
    DATA mt_defs TYPE zcl_dh_wf_graph=>tt_var.
    DATA ms_ctx TYPE zcl_dh_wf_cond=>ty_ctx.
    DATA ms_doc TYPE zdh_doc.
    DATA mt_value TYPE tt_value.
    DATA mv_loaded TYPE abap_bool.

    METHODS load.
    METHODS def
      IMPORTING iv_name   TYPE csequence
      RETURNING VALUE(rs) TYPE zcl_dh_wf_graph=>ty_var
      RAISING   zcx_dh.
    METHODS store
      IMPORTING iv_name  TYPE zdh_wf_vname
                iv_value TYPE string.
ENDCLASS.

CLASS zcl_dh_wf_vars IMPLEMENTATION.
  METHOD constructor.
    mv_inst = iv_inst.
    ms_ctx = is_ctx.
    ms_doc = is_doc.
    LOOP AT it_defs INTO DATA(ls_def).
      ls_def-name = to_upper( condense( ls_def-name ) ).
      ls_def-vtype = to_upper( ls_def-vtype ).
      APPEND ls_def TO mt_defs.
    ENDLOOP.
  ENDMETHOD.

  METHOD load.
    IF mv_loaded = abap_true.
      RETURN.
    ENDIF.
    mv_loaded = abap_true.
    IF mv_inst IS INITIAL.
      RETURN.
    ENDIF.
    SELECT name, value FROM zdh_wf_var WHERE inst_id = @mv_inst INTO TABLE @mt_value.
  ENDMETHOD.

  METHOD init.
    DATA lv_text TYPE string.
    load( ).
    LOOP AT mt_defs INTO DATA(ls_def).
      IF line_exists( mt_value[ name = ls_def-name ] ).
        CONTINUE.
      ENDIF.
      TRY.
          lv_text = to_stored( iv_name = ls_def-name iv_vtype = ls_def-vtype is_val = VALUE #( kind = 'S' s = ls_def-init ) ).
        CATCH zcx_dh.
          " Doğrulama 192 ile uyarır; çalışma anında NULL.
          CLEAR lv_text.
      ENDTRY.
      store( iv_name = ls_def-name iv_value = lv_text ).
    ENDLOOP.
  ENDMETHOD.

  METHOD set.
    DATA(ls_def) = def( iv_name ).
    store( iv_name  = ls_def-name
           iv_value = to_stored( iv_name = ls_def-name iv_vtype = ls_def-vtype is_val = is_val ) ).
  ENDMETHOD.

  METHOD get_all.
    load( ).
    LOOP AT mt_defs INTO DATA(ls_def).
      APPEND VALUE #( name = ls_def-name value = VALUE #( mt_value[ name = ls_def-name ]-value OPTIONAL ) ) TO rt.
    ENDLOOP.
  ENDMETHOD.

  METHOD to_stored.
    DATA lv_n TYPE decfloat34.
    DATA lv_d TYPE d.
    DATA(lv_text) = condense( zcl_dh_wf_expr=>to_text( is_val ) ).
    IF iv_vtype = 'S' OR iv_vtype IS INITIAL.
      rv_text = zcl_dh_wf_expr=>to_text( is_val ).
      RETURN.
    ENDIF.
    IF lv_text IS INITIAL.
      " NULL her tipe yazılabilir.
      RETURN.
    ENDIF.
    CASE iv_vtype.
      WHEN 'N'.
        IF is_val-kind = 'N'.
          rv_text = lv_text.
        ELSEIF is_val-kind = 'S'.
          TRY.
              lv_n = CONV decfloat34( lv_text ).
              rv_text = zcl_dh_wf_expr=>to_text( VALUE #( kind = 'N' n = lv_n ) ).
            CATCH cx_sy_conversion_error.
              CLEAR rv_text.
          ENDTRY.
        ENDIF.
      WHEN 'B'.
        IF is_val-kind = 'B' OR ( is_val-kind = 'S' AND ( to_upper( lv_text ) = `TRUE` OR to_upper( lv_text ) = `FALSE` ) ).
          rv_text = to_upper( lv_text ).
        ENDIF.
      WHEN 'D'.
        IF ( is_val-kind = 'D' OR is_val-kind = 'S' ) AND strlen( lv_text ) = 8 AND lv_text CO '0123456789'.
          lv_d = lv_text.
          " Geçersiz tarih (20261332 gibi) gün sayısına 0 olarak dönüşür.
          IF CONV i( lv_d ) > 0.
            rv_text = lv_text.
          ENDIF.
        ENDIF.
    ENDCASE.
    IF rv_text IS INITIAL.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '192' iv_v1 = CONV string( iv_name ) iv_v2 = lv_text ).
    ENDIF.
  ENDMETHOD.

  METHOD safe_text.
    CASE ix_error->if_t100_message~t100key-msgno.
      WHEN '192'.
        IF iv_system = abap_true.
          rv = zcx_dh=>create( iv_msgno = '189' iv_v1 = ix_error->if_t100_dyn_msg~msgv1 )->get_text( ).
        ELSE.
          rv = zcx_dh=>create( iv_msgno = '192' iv_v1 = ix_error->if_t100_dyn_msg~msgv1 )->get_text( ).
        ENDIF.
      WHEN '178'.
        IF iv_system = abap_true.
          rv = zcx_dh=>create( iv_msgno = '189' iv_v1 = iv_class )->get_text( ).
        ELSE.
          rv = ix_error->get_text( ).
        ENDIF.
      WHEN OTHERS.
        rv = ix_error->get_text( ).
    ENDCASE.
  ENDMETHOD.

  METHOD def.
    DATA(lv_name) = to_upper( condense( CONV string( iv_name ) ) ).
    READ TABLE mt_defs INTO rs WITH KEY name = lv_name.
    IF sy-subrc <> 0.
      RAISE EXCEPTION zcx_dh=>create( iv_msgno = '179' iv_v1 = lv_name ).
    ENDIF.
  ENDMETHOD.

  METHOD store.
    load( ).
    IF mv_inst IS NOT INITIAL.
      DATA(ls_row) = VALUE zdh_wf_var( inst_id = mv_inst name = iv_name value = iv_value ).
      MODIFY zdh_wf_var FROM @ls_row.
    ENDIF.
    INSERT VALUE #( name = iv_name value = iv_value ) INTO TABLE mt_value.
    IF sy-subrc <> 0.
      mt_value[ name = iv_name ]-value = iv_value.
    ENDIF.
  ENDMETHOD.

  METHOD zif_dh_wf_expr_env~get_var.
    DATA(ls_def) = def( iv_name ).
    load( ).
    DATA(lv_text) = VALUE #( mt_value[ name = ls_def-name ]-value OPTIONAL ).
    rs = VALUE #( kind = 'S' s = lv_text ).
    IF lv_text IS INITIAL.
      RETURN.
    ENDIF.
    CASE ls_def-vtype.
      WHEN 'N'.
        TRY.
            rs = VALUE #( kind = 'N' n = CONV decfloat34( lv_text ) ).
          CATCH cx_sy_conversion_error.
            " Bozuk saklı değer: metin olarak kalır.
            rs = VALUE #( kind = 'S' s = lv_text ).
        ENDTRY.
      WHEN 'D'.
        rs = VALUE #( kind = 'D' s = lv_text ).
      WHEN 'B'.
        rs = VALUE #( kind = 'B' b = xsdbool( to_upper( lv_text ) = `TRUE` ) ).
    ENDCASE.
  ENDMETHOD.

  METHOD zif_dh_wf_expr_env~doc.
    DATA lv_text TYPE string.
    CASE to_upper( iv_field ).
      WHEN 'DOCTYPE'.
        lv_text = ms_ctx-doctype.
      WHEN 'SECTOR'.
        IF ms_ctx-sector_id IS NOT INITIAL.
          lv_text = zcl_dh_wf_cond=>norm_guid( CONV string( ms_ctx-sector_id ) ).
        ENDIF.
      WHEN 'UNIT'.
        IF ms_ctx-org_id IS NOT INITIAL.
          lv_text = zcl_dh_wf_cond=>norm_guid( CONV string( ms_ctx-org_id ) ).
        ENDIF.
      WHEN 'DECISION'.
        lv_text = ms_ctx-last_decision.
      WHEN 'TITLE'.
        lv_text = ms_doc-title.
      WHEN 'BOTYPE' OR 'BOKEY'.
        IF ms_doc-doc_id IS NOT INITIAL.
          SELECT bo_type, bo_key FROM zdh_doc_obj WHERE doc_id = @ms_doc-doc_id
            ORDER BY bo_type, bo_key INTO @DATA(ls_obj) UP TO 1 ROWS.
          ENDSELECT.
          IF sy-subrc = 0.
            lv_text = COND string( WHEN to_upper( iv_field ) = 'BOTYPE' THEN ls_obj-bo_type ELSE ls_obj-bo_key ).
          ENDIF.
        ENDIF.
    ENDCASE.
    rs = VALUE #( kind = 'S' s = condense( lv_text ) ).
  ENDMETHOD.

  METHOD zif_dh_wf_expr_env~idx.
    READ TABLE ms_ctx-index WITH TABLE KEY fieldname = CONV zcl_dh_wf_cond=>ty_index-fieldname( to_upper( iv_field ) )
      INTO DATA(ls_index).
    rs = VALUE #( kind = 'S' s = COND #( WHEN sy-subrc = 0 THEN condense( ls_index-value ) ) ).
  ENDMETHOD.
ENDCLASS.
