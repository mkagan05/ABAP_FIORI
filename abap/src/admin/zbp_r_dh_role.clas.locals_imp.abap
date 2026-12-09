*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_role DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR Role RESULT result.

ENDCLASS.

CLASS lhc_role IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-role.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.


ENDCLASS.

CLASS lsc_role DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_role
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
    METHODS audit_roleperm
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
    METHODS audit_roletx
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_Role
                update TYPE REQUEST FOR CHANGE ZR_DH_Role
                delete TYPE REQUEST FOR DELETE ZR_DH_Role.
ENDCLASS.

CLASS lsc_role IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_role( create = create update = update delete = delete ).
    audit_roleperm( create = create update = update delete = delete ).
    audit_roletx( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_role.
    DATA lv_fields TYPE string.
    LOOP AT create-role INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |Role { ls_new-RoleId }| ).
    ENDLOOP.
    LOOP AT update-role INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Code = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Code`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |Role { ls_upd-RoleId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-role INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |Role { ls_del-RoleId }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_roleperm.
    DATA lv_fields TYPE string.
    LOOP AT create-roleperm INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |RolePerm { ls_new-RoleId }/{ ls_new-Doctype }/{ ls_new-Action }| ).
    ENDLOOP.
    LOOP AT update-roleperm INTO DATA(ls_upd).
      CLEAR lv_fields.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |RolePerm { ls_upd-RoleId }/{ ls_upd-Doctype }/{ ls_upd-Action }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-roleperm INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |RolePerm { ls_del-RoleId }/{ ls_del-Doctype }/{ ls_del-Action }| ).
    ENDLOOP.
  ENDMETHOD.

  METHOD audit_roletx.
    DATA lv_fields TYPE string.
    LOOP AT create-roletx INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_new-RoleId
                         iv_action   = 'CREATE' iv_detail = |RoleTx { ls_new-RoleId }/{ ls_new-Lang }| ).
    ENDLOOP.
    LOOP AT update-roletx INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-Text = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Text`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_upd-RoleId
                         iv_action   = 'UPDATE' iv_detail = |RoleTx { ls_upd-RoleId }/{ ls_upd-Lang }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-roletx INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'CFG' iv_obj_id = ls_del-RoleId
                         iv_action   = 'DELETE' iv_detail = |RoleTx { ls_del-RoleId }/{ ls_del-Lang }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
