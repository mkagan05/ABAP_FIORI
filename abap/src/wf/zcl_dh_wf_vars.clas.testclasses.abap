CLASS ltcl_vars DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS: c_inst TYPE zdh_uuid VALUE '000000000000000000000000000000F1',
               c_doc  TYPE zdh_uuid VALUE '000000000000000000000000000000D1',
               c_sect TYPE zdh_uuid VALUE '005056A01B2C1ED0A1B2C3D4E5F60718'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    "! TUTAR N 100, AD S, ONAY B TRUE, TARIH D 20261231.
    METHODS defs RETURNING VALUE(rt) TYPE zcl_dh_wf_graph=>tt_var.
    METHODS vars RETURNING VALUE(ro) TYPE REF TO zcl_dh_wf_vars.
    METHODS init_once FOR TESTING RAISING zcx_dh.
    METHODS set_type_check FOR TESTING RAISING zcx_dh.
    METHODS typed_values FOR TESTING RAISING zcx_dh.
    METHODS doc_and_idx FOR TESTING RAISING zcx_dh.
    METHODS get_all_in_def_order FOR TESTING RAISING zcx_dh.
    METHODS safe_text_hides_value FOR TESTING.
ENDCLASS.

CLASS ltcl_vars IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_WF_VAR' ) ( 'ZDH_DOC_OBJ' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_obj TYPE STANDARD TABLE OF zdh_doc_obj WITH EMPTY KEY.
    go_env->clear_doubles( ).
    lt_obj = VALUE #( ( doc_id = c_doc bo_type = 'BKPF' bo_key = '735051000012342026' ) ).
    go_env->insert_test_data( lt_obj ).
  ENDMETHOD.

  METHOD defs.
    rt = VALUE #( ( name = 'TUTAR' vtype = 'N' init = `100` )
                  ( name = 'AD' vtype = 'S' )
                  ( name = 'ONAY' vtype = 'B' init = `true` )
                  ( name = 'TARIH' vtype = 'D' init = `20261231` ) ).
  ENDMETHOD.

  METHOD vars.
    ro = NEW zcl_dh_wf_vars( iv_inst = c_inst
                             it_defs = defs( )
                             is_ctx  = VALUE #( doctype   = 'ZFI_INV'
                                                sector_id = c_sect
                                                index     = VALUE #( ( fieldname = 'BUKRS' value = ` 7350 ` ) ) )
                             is_doc  = VALUE #( doc_id = c_doc title = 'Fatura 12' ) ).
  ENDMETHOD.

  METHOD init_once.
    DATA(lo_vars) = vars( ).
    lo_vars->init( ).
    lo_vars->set( iv_name = 'TUTAR' is_val = VALUE #( kind = 'N' n = 5 ) ).
    " İkinci init (yeni nesne, aynı örnek) mevcut değeri ezmez.
    DATA(lo_again) = vars( ).
    lo_again->init( ).
    cl_abap_unit_assert=>assert_equals( act = lo_again->zif_dh_wf_expr_env~get_var( 'TUTAR' )-n exp = 5 ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @c_inst AND name = 'TUTAR' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = `5` ).
    SELECT COUNT(*) FROM zdh_wf_var WHERE inst_id = @c_inst INTO @DATA(lv_rows).
    cl_abap_unit_assert=>assert_equals( act = lv_rows exp = 4 ).
  ENDMETHOD.

  METHOD set_type_check.
    DATA(lo_vars) = vars( ).
    lo_vars->init( ).
    TRY.
        lo_vars->set( iv_name = 'TUTAR' is_val = VALUE #( kind = 'S' s = `abc` ) ).
        cl_abap_unit_assert=>fail( msg = `192 bekleniyordu` ).
      CATCH zcx_dh INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( act = lx_error->if_t100_message~t100key-msgno exp = '192' ).
    ENDTRY.
    TRY.
        lo_vars->set( iv_name = 'YOK' is_val = VALUE #( kind = 'S' s = `x` ) ).
        cl_abap_unit_assert=>fail( msg = `179 bekleniyordu` ).
      CATCH zcx_dh INTO lx_error.
        cl_abap_unit_assert=>assert_equals( act = lx_error->if_t100_message~t100key-msgno exp = '179' ).
    ENDTRY.
    TRY.
        lo_vars->set( iv_name = 'TARIH' is_val = VALUE #( kind = 'S' s = `20261332` ) ).
        cl_abap_unit_assert=>fail( msg = `192 bekleniyordu (geçersiz tarih)` ).
      CATCH zcx_dh INTO lx_error.
        cl_abap_unit_assert=>assert_equals( act = lx_error->if_t100_message~t100key-msgno exp = '192' ).
    ENDTRY.
    " Sayıya dönüşen metin N'ye yazılabilir; değer değişmeden kalır.
    lo_vars->set( iv_name = 'TUTAR' is_val = VALUE #( kind = 'S' s = ` 12.50 ` ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~get_var( 'tutar' )-n exp = '12.5' ).
  ENDMETHOD.

  METHOD typed_values.
    DATA(lo_vars) = vars( ).
    lo_vars->init( ).
    DATA(ls_b) = lo_vars->zif_dh_wf_expr_env~get_var( 'ONAY' ).
    cl_abap_unit_assert=>assert_equals( act = ls_b-kind exp = 'B' ).
    cl_abap_unit_assert=>assert_true( ls_b-b ).
    DATA(ls_d) = lo_vars->zif_dh_wf_expr_env~get_var( 'TARIH' ).
    cl_abap_unit_assert=>assert_equals( act = ls_d-kind exp = 'D' ).
    cl_abap_unit_assert=>assert_equals( act = ls_d-s exp = `20261231` ).
    " Boş değer NULL (boş metin) olarak okunur.
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~get_var( 'AD' ) exp = VALUE zcl_dh_wf_expr=>ty_val( kind = 'S' ) ).
    lo_vars->set( iv_name = 'ONAY' is_val = VALUE #( kind = 'B' b = abap_false ) ).
    SELECT SINGLE value FROM zdh_wf_var WHERE inst_id = @c_inst AND name = 'ONAY' INTO @DATA(lv_value).
    cl_abap_unit_assert=>assert_equals( act = lv_value exp = `FALSE` ).
  ENDMETHOD.

  METHOD doc_and_idx.
    DATA(lo_vars) = vars( ).
    lo_vars->init( ).
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~doc( 'SECTOR' )-s exp = `005056A01B2C1ED0A1B2C3D4E5F60718` ).
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~doc( 'BOTYPE' )-s exp = `BKPF` ).
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~doc( 'UNIT' )-s exp = `` ).
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~idx( 'BUKRS' )-s exp = `7350` ).
    cl_abap_unit_assert=>assert_true( zcl_dh_wf_expr=>eval_bool(
      iv_expr = `DOC.TITLE = 'Fatura 12' AND DOC.DOCTYPE = 'zfi_inv' AND TUTAR > 50 AND IDX.BUKRS = 7350`
      io_env  = lo_vars ) ).
  ENDMETHOD.

  METHOD get_all_in_def_order.
    DATA(lo_vars) = vars( ).
    lo_vars->init( ).
    lo_vars->set( iv_name = 'AD' is_val = VALUE #( kind = 'S' s = `Ali` ) ).
    DATA(lt_all) = lo_vars->get_all( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_all ) exp = 4 ).
    cl_abap_unit_assert=>assert_equals( act = lt_all[ 1 ]-name exp = 'TUTAR' ).
    cl_abap_unit_assert=>assert_equals( act = lt_all[ 1 ]-value exp = `100` ).
    cl_abap_unit_assert=>assert_equals( act = lt_all[ 2 ]-value exp = `Ali` ).
    cl_abap_unit_assert=>assert_equals( act = lt_all[ 3 ]-value exp = `TRUE` ).
  ENDMETHOD.

  METHOD safe_text_hides_value.
    " 192 değeri &2'de taşır: günlük metninde yalnız değişken adı.
    DATA(lx_error) = zcx_dh=>create( iv_msgno = '192' iv_v1 = 'ONAY' iv_v2 = 'GIZLI123' ).
    DATA(lv_text) = zcl_dh_wf_vars=>safe_text( lx_error ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text exp = '*ONAY*' ).
    cl_abap_unit_assert=>assert_false( xsdbool( lv_text CS 'GIZLI123' ) ).
    " Sistem adımı: 189 ile (koşucunun eski davranışı).
    lv_text = zcl_dh_wf_vars=>safe_text( ix_error = lx_error iv_system = abap_true iv_class = 'ZCL_X' ).
    cl_abap_unit_assert=>assert_equals( act = lv_text
                                        exp = zcx_dh=>create( iv_msgno = '189' iv_v1 = 'ONAY' )->get_text( ) ).
    " Diğer iletiler olduğu gibi.
    lv_text = zcl_dh_wf_vars=>safe_text( zcx_dh=>create( iv_msgno = '179' iv_v1 = 'YOK' ) ).
    cl_abap_unit_assert=>assert_equals( act = lv_text exp = zcx_dh=>create( iv_msgno = '179' iv_v1 = 'YOK' )->get_text( ) ).
  ENDMETHOD.
ENDCLASS.
