*"* Üretildi: tools/rap/gen.py (spec: tools/spec/t16_admin.py, t18_wf.py, t19_collab.py)

CLASS lhc_userrole DEFINITION INHERITING FROM cl_abap_behavior_handler.
  PRIVATE SECTION.
    METHODS get_global_authorizations FOR GLOBAL AUTHORIZATION
      IMPORTING REQUEST requested_authorizations FOR UserRole RESULT result.
    METHODS validate_scope FOR VALIDATE ON SAVE
      IMPORTING keys FOR UserRole~validateScope.
ENDCLASS.

CLASS lhc_userrole IMPLEMENTATION.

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
                      %global = if_abap_behv=>mk-on ) TO reported-userrole.
    ENDIF.
    result-%create = lv_auth.
    result-%update = lv_auth.
    result-%delete = lv_auth.
    result-%action-Edit = lv_auth.
  ENDMETHOD.

  METHOD validate_scope.
    " Belirli birimler (B ya da boş) kapsamında birim zorunlu (154); O, S, A birimi kişinin ana biriminden alır.
    READ ENTITIES OF zr_dh_userrole IN LOCAL MODE
      ENTITY UserRole FIELDS ( Scope OrgId ) WITH CORRESPONDING #( keys )
      RESULT DATA(lt_rows).
    LOOP AT lt_rows INTO DATA(ls_row) WHERE OrgId IS INITIAL AND ( Scope IS INITIAL OR Scope = 'B' ).
      APPEND VALUE #( %tky = ls_row-%tky ) TO failed-userrole.
      APPEND VALUE #( %tky           = ls_row-%tky
                      %msg           = zcx_dh=>create( iv_msgno = '154' )
                      %element-OrgId = if_abap_behv=>mk-on ) TO reported-userrole.
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.

CLASS lsc_userrole DEFINITION INHERITING FROM cl_abap_behavior_saver.
  PROTECTED SECTION.
    METHODS save_modified REDEFINITION.
  PRIVATE SECTION.
    METHODS audit_userrole
      IMPORTING create TYPE REQUEST FOR CHANGE ZR_DH_UserRole
                update TYPE REQUEST FOR CHANGE ZR_DH_UserRole
                delete TYPE REQUEST FOR DELETE ZR_DH_UserRole.
ENDCLASS.

CLASS lsc_userrole IMPLEMENTATION.

  METHOD save_modified.
    " Yönetim değişiklikleri denetim günlüğüne (spec: değişiklik izi).
    audit_userrole( create = create update = update delete = delete ).
  ENDMETHOD.

  METHOD audit_userrole.
    DATA lv_fields TYPE string.
    LOOP AT create-userrole INTO DATA(ls_new).
      zcl_dh_audit=>log( iv_obj_type = 'USERROLE' iv_obj_id = VALUE #( )
                         iv_action   = 'CREATE' iv_detail = |UserRole { ls_new-Uname }/{ ls_new-RoleId }/{ ls_new-OrgId }| ).
    ENDLOOP.
    LOOP AT update-userrole INTO DATA(ls_upd).
      CLEAR lv_fields.
      IF ls_upd-%control-InclSub = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` InclSub`.
      ENDIF.
      IF ls_upd-%control-ConfLevel = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ConfLevel`.
      ENDIF.
      IF ls_upd-%control-Scope = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` Scope`.
      ENDIF.
      IF ls_upd-%control-ValidFrom = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ValidFrom`.
      ENDIF.
      IF ls_upd-%control-ValidTo = if_abap_behv=>mk-on.
        lv_fields = lv_fields && ` ValidTo`.
      ENDIF.
      zcl_dh_audit=>log( iv_obj_type = 'USERROLE' iv_obj_id = VALUE #( )
                         iv_action   = 'UPDATE' iv_detail = |UserRole { ls_upd-Uname }/{ ls_upd-RoleId }/{ ls_upd-OrgId }:{ lv_fields }| ).
    ENDLOOP.
    LOOP AT delete-userrole INTO DATA(ls_del).
      zcl_dh_audit=>log( iv_obj_type = 'USERROLE' iv_obj_id = VALUE #( )
                         iv_action   = 'DELETE' iv_detail = |UserRole { ls_del-Uname }/{ ls_del-RoleId }/{ ls_del-OrgId }| ).
    ENDLOOP.
  ENDMETHOD.

ENDCLASS.
