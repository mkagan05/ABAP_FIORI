"! Bozuk ortam: değişken okuması beklenmeyen çalışma hatası verir (CX_SY_ITAB_LINE_NOT_FOUND).
CLASS ltd_broken_env DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_expr_env.
ENDCLASS.

CLASS ltd_broken_env IMPLEMENTATION.
  METHOD zif_dh_wf_expr_env~get_var.
    DATA lt_empty TYPE string_table.
    rs = VALUE #( kind = 'S' s = lt_empty[ 1 ] ).
  ENDMETHOD.

  METHOD zif_dh_wf_expr_env~doc.
    rs = VALUE #( kind = 'S' ).
  ENDMETHOD.

  METHOD zif_dh_wf_expr_env~idx.
    rs = VALUE #( kind = 'S' ).
  ENDMETHOD.
ENDCLASS.

CLASS ltcl_cond DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS ctx RETURNING VALUE(rs) TYPE zcl_dh_wf_cond=>ty_ctx.
    METHODS edge
      IMPORTING iv_field  TYPE csequence
                iv_op     TYPE csequence
                iv_low    TYPE csequence
                iv_high   TYPE csequence OPTIONAL
      RETURNING VALUE(rs) TYPE zdh_wf_edge.
    METHODS amount_greater_than FOR TESTING.
    METHODS numeric_not_text_compare FOR TESTING.
    METHODS contains_ignores_case FOR TESTING.
    METHODS between_inclusive FOR TESTING.
    METHODS doctype_and_decision FOR TESTING.
    METHODS sector_guid_with_hyphens FOR TESTING.
    METHODS missing_value_is_false FOR TESTING.
    METHODS no_condition_is_true FOR TESTING.
    METHODS expr_overrides_field FOR TESTING.
    METHODS expr_error_is_false FOR TESTING.
    METHODS expr_without_env FOR TESTING.
    METHODS expr_runtime_error_is_false FOR TESTING.
ENDCLASS.

CLASS ltcl_cond IMPLEMENTATION.
  METHOD ctx.
    rs = VALUE #( doctype       = 'ZFI_INV'
                  sector_id     = '005056A01B2C1ED0A1B2C3D4E5F60718'
                  last_decision = 'A'
                  index         = VALUE #( ( fieldname = 'WRBTR' value = `120000000` )
                                           ( fieldname = 'NUM' value = `9` )
                                           ( fieldname = 'VENDOR' value = `Artel Elektronik` ) ) ).
  ENDMETHOD.

  METHOD edge.
    rs = VALUE #( c_field = iv_field c_op = iv_op c_low = iv_low c_high = iv_high ).
  ENDMETHOD.

  METHOD amount_greater_than.
    " WF01: Tutar (WRBTR) > 50.000.000 UZS.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'WRBTR' iv_op = 'GT' iv_low = '50000000' )
                                                            is_ctx  = ctx( ) ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'WRBTR' iv_op = 'LT' iv_low = '50000000' )
                                                             is_ctx  = ctx( ) ) ).
  ENDMETHOD.

  METHOD numeric_not_text_compare.
    " Metin olarak "9" > "10"; sayı olarak 9 < 10.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'NUM' iv_op = 'LT' iv_low = '10' )
                                                            is_ctx  = ctx( ) ) ).
  ENDMETHOD.

  METHOD contains_ignores_case.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'VENDOR' iv_op = 'CP' iv_low = 'artel' )
                                                            is_ctx  = ctx( ) ) ).
  ENDMETHOD.

  METHOD between_inclusive.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval(
      is_edge = edge( iv_field = 'WRBTR' iv_op = 'BT' iv_low = '120000000' iv_high = '130000000' )
      is_ctx  = ctx( ) ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval(
      is_edge = edge( iv_field = 'WRBTR' iv_op = 'BT' iv_low = '1' iv_high = '119999999' )
      is_ctx  = ctx( ) ) ).
  ENDMETHOD.

  METHOD doctype_and_decision.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'DOCTYPE' iv_op = 'EQ' iv_low = 'zfi_inv' )
                                                            is_ctx  = ctx( ) ) ).
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'DECISION' iv_op = 'NE' iv_low = 'R' )
                                                            is_ctx  = ctx( ) ) ).
  ENDMETHOD.

  METHOD sector_guid_with_hyphens.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval(
      is_edge = edge( iv_field = 'SECTOR' iv_op = 'EQ' iv_low = '005056a0-1b2c-1ed0-a1b2-c3d4e5f60718' )
      is_ctx  = ctx( ) ) ).
  ENDMETHOD.

  METHOD missing_value_is_false.
    " Belgede olmayan alan: hiçbir işleçle doğru sayılmaz; sayı olmayan değer sayı ile karşılaştırılırsa metin kuralı.
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'MISSING' iv_op = 'NE' iv_low = 'X' )
                                                             is_ctx  = ctx( ) ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( is_edge = edge( iv_field = 'VENDOR' iv_op = 'GT' iv_low = '5' )
                                                             is_ctx  = VALUE #( ) ) ).
  ENDMETHOD.

  METHOD no_condition_is_true.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval( is_edge = VALUE #( ) is_ctx = ctx( ) ) ).
  ENDMETHOD.

  METHOD expr_overrides_field.
    " C_EXPR doluysa C_FIELD/C_OP/C_LOW yok sayılır.
    DATA(ls_edge) = edge( iv_field = 'DOCTYPE' iv_op = 'EQ' iv_low = 'X' ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( is_edge = ls_edge is_ctx = ctx( ) ) ).
    ls_edge-c_expr = `TRUE`.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval( is_edge = ls_edge is_ctx = ctx( ) ) ).
  ENDMETHOD.

  METHOD expr_error_is_false.
    DATA lv_error TYPE string.
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( EXPORTING is_edge  = VALUE #( c_expr = `1/0` )
                                                                       is_ctx   = ctx( )
                                                             IMPORTING ev_error = lv_error ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_error ).
    " Mantıksal olmayan sonuç da hatadır.
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( is_edge = VALUE #( c_expr = `1 + 1` ) is_ctx = ctx( ) ) ).
  ENDMETHOD.

  METHOD expr_without_env.
    " Ortam verilmezse belge/indeks alanları bağlamdan okunur; değişken bilinmez (179) → yanlış.
    DATA lv_error TYPE string.
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_cond=>eval(
      is_edge = VALUE #( c_expr = `DOC.DOCTYPE = 'ZFI_INV' AND IDX.WRBTR > 50000000 AND DOC.DECISION = 'A'` )
      is_ctx  = ctx( ) ) ).
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( EXPORTING is_edge  = VALUE #( c_expr = `TUTAR > 1` )
                                                                       is_ctx   = ctx( )
                                                             IMPORTING ev_error = lv_error ) ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_error exp = '*TUTAR*' ).
  ENDMETHOD.

  METHOD expr_runtime_error_is_false.
    " ZCX_DH dışındaki çalışma hatası da döküm değil, yanlış + hata metni.
    DATA lv_error TYPE string.
    cl_abap_unit_assert=>assert_false( zcl_dh_wf_cond=>eval( EXPORTING is_edge  = VALUE #( c_expr = `X = 1` )
                                                                       is_ctx   = ctx( )
                                                                       io_env   = NEW ltd_broken_env( )
                                                             IMPORTING ev_error = lv_error ) ).
    cl_abap_unit_assert=>assert_not_initial( lv_error ).
  ENDMETHOD.
ENDCLASS.
