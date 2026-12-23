"! <p class="shorttext synchronized">DocHub flow sample code step</p>
"! Örnek kod adımı: SUM = A + B. ZDH_WF_ACTION izin listesine eklenerek denenir.
CLASS zcl_dh_wf_act_sample DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES zif_dh_wf_action.
ENDCLASS.

CLASS zcl_dh_wf_act_sample IMPLEMENTATION.
  METHOD zif_dh_wf_action~params.
    rt = VALUE #( ( name = 'A'   direction = 'I' vtype = 'N' mandatory = abap_true descr = `Birinci sayı` )
                  ( name = 'B'   direction = 'I' vtype = 'N' mandatory = abap_true descr = `İkinci sayı` )
                  ( name = 'SUM' direction = 'O' vtype = 'N' mandatory = abap_false descr = `Toplam A + B` ) ).
  ENDMETHOD.

  METHOD zif_dh_wf_action~execute.
    DATA(ls_a) = io_ctx->get( 'A' ).
    DATA(ls_b) = io_ctx->get( 'B' ).
    io_ctx->set( iv_name = 'SUM' is_val = VALUE #( kind = 'N' n = ls_a-n + ls_b-n ) ).
  ENDMETHOD.
ENDCLASS.
