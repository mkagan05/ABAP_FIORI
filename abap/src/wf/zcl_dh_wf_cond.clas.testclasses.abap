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
ENDCLASS.
