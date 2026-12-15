*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_config DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Config RESULT result.

ENDCLASS.

CLASS lhc_config IMPLEMENTATION.

  METHOD get_global_authorizations.
    " Yönetim nesneleri: ZDH_APP ACTVT 02 (ZCL_DH_AUTH=>is_admin).
    DATA lv_auth TYPE zif_dh_types=>ty_behv_auth.
    IF requested_authorizations IS INITIAL.
      RETURN.
    ENDIF.
    IF zcl_dh_auth=>get( )->is_admin( ) = abap_true.
      lv_auth = if_abap_behv=>auth-allowed.
    ELSE.
      lv_auth = if_abap_behv=>auth-unauthorized.
      APPEND VALUE #( %msg    = zcx_dh=>create( iv_msgno = '040' )
                      %global = if_abap_behv=>mk-on ) TO reported-config.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.


ENDCLASS.

CLASS lsc_config DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
ENDCLASS.

CLASS lsc_config IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    DATA lv_fields TYPE string.
    LOOP AT create-config INTO DATA(ls_new_config).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |Config { ls_new_config-ConfKey }| ).
    ENDLOOP.
    LOOP AT update-config INTO DATA(ls_upd_config).
      CLEAR lv_fields.
      IF ls_upd_config-%control-ConfValue = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ConfValue`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |Config { ls_upd_config-ConfKey }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-config INTO DATA(ls_del_config).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |Config { ls_del_config-ConfKey }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
