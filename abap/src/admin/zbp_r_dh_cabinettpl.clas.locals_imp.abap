*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py)

CLASS lhc_cabinettpl DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR CabinetTpl RESULT result.

ENDCLASS.

CLASS lhc_cabinettpl IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Yönetim nesneleri: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin).
    DATA lv_auth TYPE abp_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-cabinettpl.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.


ENDCLASS.
