CLASS ltcl_ctx DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_inst TYPE zdh_uuid VALUE '000000000000000000000000000000F6'.
    CLASS-DATA go_env TYPE REF TO if_osql_test_environment.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS vars RETURNING VALUE(ro) TYPE REF TO zcl_dh_wf_vars.
    METHODS in_mapped_from_expr FOR TESTING RAISING zcx_dh.
    METHODS set_input_param_rejected FOR TESTING RAISING zcx_dh.
    METHODS out_applied_to_var FOR TESTING RAISING zcx_dh.
    METHODS doc_and_index FOR TESTING RAISING zcx_dh.
    METHODS log_truncated FOR TESTING RAISING zcx_dh.
ENDCLASS.

CLASS ltcl_ctx IMPLEMENTATION.
  METHOD class_setup.
    go_env = cl_osql_test_environment=>create( i_dependency_list = VALUE #( ( 'ZDH_WF_LOG' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_env->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_env->clear_doubles( ).
  ENDMETHOD.

  METHOD vars.
    " Örnek kimliği boş: DB'ye dokunulmaz.
    ro = NEW zcl_dh_wf_vars( iv_inst = VALUE #( )
                             it_defs = VALUE #( ( name = 'TUTAR' vtype = 'N' init = `10` )
                                                ( name = 'SONUC' vtype = 'N' ) )
                             is_ctx  = VALUE #( ) ).
    ro->init( ).
  ENDMETHOD.

  METHOD in_mapped_from_expr.
    DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars = vars( )
                                      it_in   = VALUE #( ( param = 'A' expr = `TUTAR * 2` ) )
                                      it_out  = VALUE #( ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_ctx->zif_dh_wf_ctx~get( 'A' )-n exp = 20 ).
    " Ad büyük/küçük harf ve boşluktan bağımsız.
    cl_abap_unit_assert=>assert_equals( act = lo_ctx->zif_dh_wf_ctx~get( ' a ' )-n exp = 20 ).
  ENDMETHOD.

  METHOD set_input_param_rejected.
    DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars = vars( )
                                      it_in   = VALUE #( ( param = 'A' expr = `1` ) )
                                      it_out  = VALUE #( ( param = 'SUM' var = 'SONUC' ) ) ).
    TRY.
        lo_ctx->zif_dh_wf_ctx~set( iv_name = 'A' is_val = VALUE #( kind = 'N' n = 9 ) ).
        cl_abap_unit_assert=>fail( 'Girdi parametresi yazılamaz' ).
      CATCH zcx_dh INTO DATA(lx).
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '179' ).
    ENDTRY.
    " Bilinmeyen ad okunamaz.
    TRY.
        lo_ctx->zif_dh_wf_ctx~get( 'YOK' ).
        cl_abap_unit_assert=>fail( 'Bilinmeyen parametre okunamaz' ).
      CATCH zcx_dh INTO lx.
        cl_abap_unit_assert=>assert_equals( act = lx->if_t100_message~t100key-msgno exp = '179' ).
    ENDTRY.
  ENDMETHOD.

  METHOD out_applied_to_var.
    DATA(lo_vars) = vars( ).
    DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars = lo_vars
                                      it_in   = VALUE #( )
                                      it_out  = VALUE #( ( param = 'SUM' var = 'SONUC' ) ( param = 'X' ) ) ).
    lo_ctx->zif_dh_wf_ctx~set( iv_name = 'SUM' is_val = VALUE #( kind = 'N' n = 7 ) ).
    lo_ctx->zif_dh_wf_ctx~set( iv_name = 'X' is_val = VALUE #( kind = 'S' s = `x` ) ).
    DATA(lt_out) = lo_ctx->out_values( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_out ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_out[ 1 ]-param exp = 'SUM' ).
    " Yazılmış çıktı okunabilir.
    cl_abap_unit_assert=>assert_equals( act = lo_ctx->zif_dh_wf_ctx~get( 'SUM' )-n exp = 7 ).
    lo_ctx->apply_out( ).
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~get_var( 'SONUC' )-n exp = 7 ).
  ENDMETHOD.

  METHOD doc_and_index.
    DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars  = vars( )
                                      it_in    = VALUE #( )
                                      it_out   = VALUE #( )
                                      is_doc   = VALUE #( title = 'Fatura 12' )
                                      it_index = VALUE #( ( fieldname = 'BUKRS' value = `7350` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lo_ctx->zif_dh_wf_ctx~doc( )-title exp = 'Fatura 12' ).
    DATA(lt_idx) = lo_ctx->zif_dh_wf_ctx~index( ).
    cl_abap_unit_assert=>assert_equals( act = lt_idx[ 1 ]-value exp = `7350` ).
  ENDMETHOD.

  METHOD log_truncated.
    DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars = vars( )
                                      it_in   = VALUE #( )
                                      it_out  = VALUE #( )
                                      iv_inst = c_inst
                                      iv_step = 'S1' ).
    lo_ctx->zif_dh_wf_ctx~log( repeat( val = `x` occ = 300 ) ).
    lo_ctx->zif_dh_wf_ctx~log( `kısa` ).
    SELECT log_no, event, detail FROM zdh_wf_log WHERE inst_id = @c_inst ORDER BY log_no INTO TABLE @DATA(lt_log).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_log ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_log[ 1 ]-event exp = 'DETAIL' ).
    cl_abap_unit_assert=>assert_equals( act = strlen( lt_log[ 1 ]-detail ) exp = 220 ).
    cl_abap_unit_assert=>assert_equals( act = lt_log[ 2 ]-log_no exp = 2 ).
  ENDMETHOD.
ENDCLASS.
