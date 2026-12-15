*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_intcfg DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR IntCfg RESULT result.
    METHODS test FOR MODIFY
      IMPORTING keys FOR ACTION IntCfg~test RESULT result.
ENDCLASS.

CLASS lhc_intcfg IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-intcfg.
    ENDIF.
    result-%update = lv_auth.
    result-%action-test = lv_auth.
  ENDMETHOD.

  METHOD test.
    " Bağlantı testi (ZCL_DH_INT_TEST); sonuç ve süre çağrı günlüğüne de yazılır.
    LOOP AT keys INTO DATA(ls_key).
      DATA(ls_res) = zcl_dh_int_test=>run( ls_key-Code ).
      APPEND VALUE #( %tky   = ls_key-%tky
                      %param = VALUE #( Outcome = ls_res-result Ms = ls_res-ms Message = ls_res-message ) ) TO result.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_intcfg DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_intcfg
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_IntCfg
                update TYPE REQUEST FOR CHANGE ZR_DH_IntCfg
                delete TYPE REQUEST FOR DELETE ZR_DH_IntCfg.
ENDCLASS.

CLASS lsc_intcfg IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_intcfg( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_intcfg.
    DATA lv_fields TYPE string.
    LOOP AT create-intcfg INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |IntCfg { ls_new-Code }| ).
    ENDLOOP.
    LOOP AT update-intcfg INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Status = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Status`.
      ENDIF.
      IF ls_upd-%control-Dest = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Dest`.
      ENDIF.
      IF ls_upd-%control-Settings = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Settings`.
      ENDIF.
      IF ls_upd-%control-Sort = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Sort`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |IntCfg { ls_upd-Code }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-intcfg INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |IntCfg { ls_del-Code }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
