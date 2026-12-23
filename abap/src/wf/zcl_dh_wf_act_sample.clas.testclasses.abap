CLASS ltcl_sample DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS adds_two_numbers FOR TESTING RAISING zcx_dh.
    METHODS params_declared FOR TESTING.
ENDCLASS.

CLASS ltcl_sample IMPLEMENTATION.
  METHOD adds_two_numbers.
    DATA(lo_vars) = NEW zcl_dh_wf_vars( iv_inst = VALUE #( )
                                        it_defs = VALUE #( ( name = 'TOPLAM' vtype = 'N' ) )
                                        is_ctx  = VALUE #( ) ).
    DATA(lo_ctx) = NEW zcl_dh_wf_ctx( io_vars = lo_vars
                                      it_in   = VALUE #( ( param = 'A' expr = `2` ) ( param = 'B' expr = `3` ) )
                                      it_out  = VALUE #( ( param = 'SUM' var = 'TOPLAM' ) ) ).
    DATA(lo_act) = CAST zif_dh_wf_action( NEW zcl_dh_wf_act_sample( ) ).
    lo_act->execute( lo_ctx ).
    cl_abap_unit_assert=>assert_equals( act = lo_ctx->zif_dh_wf_ctx~get( 'SUM' )-n exp = 5 ).
    lo_ctx->apply_out( ).
    cl_abap_unit_assert=>assert_equals( act = lo_vars->zif_dh_wf_expr_env~get_var( 'TOPLAM' )-n exp = 5 ).
  ENDMETHOD.

  METHOD params_declared.
    DATA(lt_par) = CAST zif_dh_wf_action( NEW zcl_dh_wf_act_sample( ) )->params( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_par ) exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = lt_par[ name = 'SUM' ]-direction exp = 'O' ).
    cl_abap_unit_assert=>assert_equals( act = lt_par[ name = 'A' ]-mandatory exp = abap_true ).
  ENDMETHOD.
ENDCLASS.
